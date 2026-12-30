"""Đưa sprite đã render vào nhánh godot của Client.Resources_001 qua một PR.

  names    chọn action theo yêu cầu chạy tay hoặc theo file của PR vừa merge
  collect  tải ZIP mới nhất còn khớp YAML trên checkout hiện tại, in action còn thiếu
  export   đổi ZIP sang gói Godot rồi tạo hoặc cập nhật PR

Chỉ đưa các layer thuộc thư mục chứa model.yml và các thư mục có asset.yml trỏ về nó.
Các layer khác trong ZIP không được ghi sang.

Khi PR đổi lớp của bộ áo mặc định thì base/actors.zip và bản ASTC của nó được làm lại trong cùng commit, xem
godot_outfit.py và godot_base.py.

Mỗi gói có hai bản do tools/godot_atlas tạo: PNG ở character/ và ASTC 4x4 ở astc4x4/character/, mỗi bản một chỉ mục
theo action. Khóa "textures" trong index/layers.json quyết định client có dùng ASTC hay không. Script không đụng tới khóa đó.
"""
import argparse
from concurrent.futures import ProcessPoolExecutor
import fnmatch
import hashlib
import io
import json
import os
import subprocess
from pathlib import Path
import re
import sys
from zipfile import ZIP_STORED, ZipFile, ZipInfo

import godot_outfit
import godot_report
from legacy_profile import character
from select_actions import select, pilot
from variants import ADAPTER_REVISION, variant, adapter_files, config_key

# Mã layer của client, trùng PART trong scripts/layer_packs.py của ktmcli.
PART = {"HEAD": 0, "HAIR": 1, "BODY": 5, "LEFTHAND": 6, "RIGHTHAND": 7, "WEPLEFT": 8, "WEPRIGHT": 9,
        "HORSEFONT": 12, "HORSEMID": 13, "HORSEBACK": 14, "MANTLE": 16}
# Không import ở đầu file: lệnh names và collect chạy bằng Python không có Pillow và numpy.
ATLAS = Path(__file__).resolve().parents[3] / "tools/godot_atlas"
sys.path.insert(0, str(ATLAS))
VARIANTS = {"png": ("", ""), "astc4x4": ("astc4x4/", ".astc4x4")}  # tiền tố của gói, hậu tố của chỉ mục
JOINTS = ((6, 8), (7, 9))  # cẳng tay và bàn tay cùng bên
GAP = 3
PUSH_LIMIT = 1_800_000_000
README_ROW = "| `astc4x4/character/` | Bản ASTC 4x4 của các gói trong `character/`, CI của repo Sketch tạo | |\n"


def actions(model):
    return sorted(p.name.removesuffix(".action.yml") for p in (model.parent / "actions").glob("*.action.yml"))


def linked_group(link):
    """(model.yml, đường dẫn nhóm trong bundle-groups.json) mà một asset.yml dùng lại."""
    lines = [line for line in link.read_text().splitlines() if line and not line.startswith("#")]
    matched = re.fullmatch(r"source: (CharacterActionSet(?:/[A-Za-z0-9_-]+){3})(?:\nlayers: ([A-Z ]+))?", "\n".join(lines))
    if not matched:
        raise SystemExit(f"{link} cần dòng 'source: CharacterActionSet/<giới>/<loại>/<bộ>' và có thể thêm 'layers: ...'")
    root = link.parents[4]
    model = root / matched[1] / "model.yml"
    own = link.parent.relative_to(root).as_posix()
    if not model.is_file():
        raise SystemExit(f"{matched[1]} không có model.yml")
    groups = {g["path"]: set(g["layers"]) for g in json.loads((model.parent / "bundle-groups.json").read_text())}
    # Không ghi layers thì lấy nhóm mang đúng đường dẫn của thư mục này.
    found = [path for path, layers in groups.items()
             if (layers == set(matched[2].split()) if matched[2] else path == own)]
    if len(found) != 1:
        raise SystemExit(f"bundle-groups.json của {matched[1]} không có nhóm cho {own}. Cần đúng layers của một nhóm")
    return model, found[0]


def folders(model):
    """Thư mục chứa model và mọi thư mục dùng lại nó."""
    root = model.parents[4]
    linked = [p for p in root.glob("CharacterActionSet/*/*/*/asset.yml") if linked_group(p)[0] == model]
    return {p.parent.relative_to(root).as_posix() for p in (model, *linked)}


def requested(text, root=Path(".")):
    """Đổi đường dẫn bộ hoặc action thành (model.yml, danh sách action, thư mục cần đưa sang)."""
    text, models, names, places = text.strip(), set(), set(), set()
    if text.lower() == "all":
        text = " ".join(p.parent.relative_to(root).as_posix() for p in root.glob("CharacterActionSet/*/*/*/model.yml"))
    for item in filter(None, re.split(r"[\s,]+", text)):
        matched = re.fullmatch(r"(CharacterActionSet(?:/[A-Za-z0-9_-]+){3})(?:/actions(?:/([A-Za-z0-9_*?]+)(?:\.action\.yml)?)?)?",
                               item.strip("/"))
        if not matched:
            raise SystemExit(f"Đường dẫn không hợp lệ: '{item}'. Ví dụ: CharacterActionSet/Male/Armor/armor00 "
                             "hoặc CharacterActionSet/Male/Armor/armor00/actions/DartThrow")
        model = root / matched[1] / "model.yml"
        link = model.with_name("asset.yml")
        if link.is_file():
            model = linked_group(link)[0]
            places.add(matched[1])
        elif model.is_file():
            places |= folders(model)
        else:
            raise SystemExit(f"{matched[1]} chưa có model.yml hoặc asset.yml")
        existing = actions(model)
        found = fnmatch.filter(existing, matched[2] or "*")
        if not found:
            raise SystemExit(f"Không có action nào khớp '{item}'. Các action hiện có: {', '.join(existing)}")
        models.add(model)
        names.update(found)
    if len(models) != 1:
        raise SystemExit("Mỗi lượt chạy cần đúng một bộ, ví dụ CharacterActionSet/Male/Armor/armor00")
    return models.pop(), sorted(names), sorted(places)


def gh(*args, body=None):
    data = json.dumps(body).encode() if body is not None else None
    return subprocess.run(["gh", "api", *args, *(["--input", "-"] if body is not None else [])],
                          input=data, check=True, stdout=subprocess.PIPE).stdout


def matches(meta, model, mode="auto"):
    """ZIP chỉ dùng lại được khi mọi YAML đầu vào giống hệt checkout hiện tại."""
    used = meta["provenance"]["config_sha256"]
    action = meta["client_action"]
    needed = {"model.yml", "rig.yml", "parts.json", "bundle-groups.json",
              f"actions/{action}.action.yml", f"actions/{action}.render.json"}
    chosen = variant(model, action, mode)
    source = meta["provenance"]
    if source.get("variant", "a3") != chosen or meta.get("asset_id", model.parent.name) != model.parent.name:
        return False
    if chosen == "legacy":
        if source.get("adapter_revision") != ADAPTER_REVISION:
            return False
        needed.update(config_key(p, model) for p in adapter_files(model, action))
    for name, digest in source.get("animation_inputs", {}).items():
        path = (model.parent.parent / name).resolve()
        if (not path.is_relative_to(model.parent.parent.resolve()) or not path.is_file()
                or hashlib.sha256(path.read_bytes()).hexdigest() != digest):
            return False
    files = {name: model.parent / name for name in needed}
    return needed == used.keys() and all(
        p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest() == used[n] for n, p in files.items())


def collect(repo, model, names, out, mode="auto", run_id=None):
    asset = model.parent.name
    missing = []
    for action in names:
        chosen = variant(model, action, mode)
        kind = "legacy" if chosen == "legacy" else "yaml"
        key = action if asset == "armor00" else f"{asset}.{action}"
        name = f"{asset}-sprites-{kind}-{key}"
        listing = json.loads(gh(f"repos/{repo}/actions/artifacts?per_page=30&name={name}"))
        rows = [r for r in listing["artifacts"] if not r["expired"] and r["name"] == name
                and (not run_id or str(r["workflow_run"]["id"]) == str(run_id))
                and r["workflow_run"]["head_repository_id"] == r["workflow_run"]["repository_id"]]
        target = out / f"{asset}-{action}-8dir.zip"
        for row in sorted(rows, key=lambda r: r["created_at"], reverse=True):
            with ZipFile(io.BytesIO(gh(f"repos/{repo}/actions/artifacts/{row['id']}/zip"))) as outer:
                inner = [n for n in outer.namelist() if n.endswith(target.name)]
                if len(inner) != 1:
                    continue
                data = outer.read(inner[0])
            with ZipFile(io.BytesIO(data)) as package:
                meta = json.loads(package.read("manifest.json"))
            if meta["client_action"] == action and matches(meta, model, chosen):
                target.write_bytes(data)
                print(f"{action}: dùng ZIP {chosen} của lượt {row['workflow_run']['id']}", file=sys.stderr)
                break
        else:
            missing.append(action)
            print(f"{action}: không có ZIP khớp", file=sys.stderr)
    return missing


def rows_of(package, bundle, sheets):
    """Đổi sprite của một hướng thành [frame, layer, ảnh đã cắt viền, x, y] theo điểm neo của client."""
    from PIL import Image

    result = []
    for sprite in bundle["sprites"]:
        if sprite["sheet"] not in sheets:
            sheets[sprite["sheet"]] = Image.open(io.BytesIO(package.read(sprite["sheet"]))).convert("RGBA")
        role, frame = sprite["name"].rsplit("_", 1)
        x, y, w, h = sprite["source_rect"]
        image = sheets[sprite["sheet"]].crop((x, y, x + w, y + h))
        # Client cần đủ layer ở mọi frame, nên layer trống vẫn giữ một điểm trong suốt.
        box = image.getchannel("A").getbbox() or (w // 2, h // 2, w // 2 + 1, h // 2 + 1)
        result.append([int(frame), PART[role], image.crop(box), box[0] - 160, box[1] + 140 - h])
    return sorted(result, key=lambda row: row[:2])


def stored(files):
    """Đóng ZIP không nén, giờ cố định, nên cùng nội dung luôn ra cùng byte."""
    block = io.BytesIO()
    with ZipFile(block, "w") as package:
        for name, data in files:
            package.writestr(ZipInfo(name), data, compress_type=ZIP_STORED)
    return block.getvalue()


def encode(job):
    """(các hàng của một hướng, {bản: gói đang có}, astcenc) -> {bản: gói mới}. Gói còn đúng hình thì giữ nguyên byte."""
    import numpy
    from atlas_pack import Sprite
    from convert_assets import build

    rows, have, astcenc = job
    config = json.loads((ATLAS / "profiles.json").read_bytes())
    source = [Sprite(frame, part, numpy.asarray(image), dx, dy) for frame, part, image, dx, dy in rows]
    return {profile: data for profile, (data, _) in build(source, list(VARIANTS), config, astcenc, have).items()}


def index_files(target, packs):
    """Chỉ mục PNG và ASTC cần ghi để trỏ tới các gói character/<nhóm>/<action>_<hướng>.zip."""
    tables = {}
    for path in packs:
        group, action, direction = re.fullmatch(r"character/(.+)/([^/]+)_(\d+)\.zip", path).groups()
        for folder, suffix in VARIANTS.values():
            tables.setdefault(f"index/layers-{action}{suffix}.json", {}).setdefault(group, {})[direction] = folder + path
    target.load(tables)
    files = {}
    for name, groups in tables.items():
        old = json.loads(target.read(name) or b"{}")
        new = {**old, **{group: {**old.get(group, {}), **row} for group, row in groups.items()}}
        if new != old:
            files[name] = table_bytes(name, new)
    return files


def readme(target):
    """Thêm dòng astc4x4/ vào bảng cấu trúc của nhánh đích nếu chưa có."""
    target.load(["README.md"])
    text = (target.read("README.md") or b"").decode()
    if "\n| `base/` |" not in text or "| `astc4x4/" in text:
        return {}
    return {"README.md": text.replace("\n| `base/` |", "\n" + README_ROW + "| `base/` |", 1).encode()}


def table_bytes(name, table):
    if name.endswith(VARIANTS["astc4x4"][1] + ".json"):
        table = dict(sorted(table.items()))  # để thứ tự chạy các bộ không làm đổi file
    return (json.dumps(table, ensure_ascii=False, indent=1) + "\n").encode()


def decode(data):
    from PIL import Image

    with ZipFile(io.BytesIO(data)) as package:
        sheet = Image.open(io.BytesIO(package.read("clip.png"))).convert("RGBA")
        return [[f, p, sheet.crop((x, y, x + w, y + h)), dx, dy]
                for f, p, x, y, w, h, dx, dy in json.loads(package.read("parts.json"))]


def distance(arm, hand):
    """Số pixel phải nở bàn tay để chạm cẳng tay, None khi một bên bị che hết."""
    from PIL import Image, ImageChops, ImageFilter

    def solid(row):
        return row[2].getchannel("A").point(lambda a: 255 if a > 40 else 0)

    a, b = solid(arm), solid(hand)
    if not a.getbbox() or not b.getbbox():
        return None
    limit = 12
    left, top = min(arm[3], hand[3]) - limit, min(arm[4], hand[4]) - limit
    size = (max(arm[3] + a.width, hand[3] + b.width) + limit - left,
            max(arm[4] + a.height, hand[4] + b.height) + limit - top)
    first, second = Image.new("L", size), Image.new("L", size)
    first.paste(a, (arm[3] - left, arm[4] - top))
    second.paste(b, (hand[3] - left, hand[4] - top))
    for step in range(limit):
        if ImageChops.darker(first, second).getbbox():
            return step
        second = second.filter(ImageFilter.MaxFilter(3))
    return limit


def detached(old, new):
    """Các frame mà bàn tay rời cẳng tay ở bản mới nhưng vẫn khớp ở bản cũ."""
    index = lambda rows: {(r[0], r[1]): r for r in rows}
    old, new = index(old), index(new)
    worst, count = 0, 0
    for frame in {key[0] for key in new}:
        for arm, hand in JOINTS:
            if (frame, arm) not in new or (frame, hand) not in new:
                continue
            gap = distance(new[frame, arm], new[frame, hand])
            base = distance(old[frame, arm], old[frame, hand]) if {(frame, arm), (frame, hand)} <= old.keys() else 0
            if gap is not None and gap >= GAP and gap > (base or 0) + 1:
                worst, count = max(worst, gap), count + 1
    return count, worst


def preview(meta, old, new):
    """Hàng trên là bản đang dùng, hàng dưới là layer mới ghép với các layer còn lại trong game."""
    from PIL import Image, ImageDraw
    from package import gif_delays

    directions = meta["directions"]
    w, h = 170, 190
    images = []
    for local in range(len(meta["frames"])):
        board = Image.new("RGB", (w * len(directions), h * 2), "#4a4f5c")
        draw = ImageDraw.Draw(board)
        for i, name in enumerate(directions):
            cell = next(c for c in meta["cells"] if c["direction"] == name and c["local_frame"] == local)
            order = [PART[role] for role in cell["order"]]
            for line, rows in enumerate((old[i], new[i])):
                canvas = Image.new("RGBA", (w, h))
                rows = [r for r in rows if r[0] == cell["client_frame"] and r[1] in order]
                for row in sorted(rows, key=lambda r: order.index(r[1])):
                    layer = Image.new("RGBA", (w, h))
                    layer.paste(row[2], (row[3] + w // 2, row[4] + 125))
                    canvas.alpha_composite(layer)
                board.paste(canvas, (i * w, line * h), canvas)
                draw.text((i * w + 4, line * h + 4), f"{name} {'cu' if line == 0 else 'moi'}", fill="white")
        images.append(board)
    stream = io.BytesIO()
    images[0].save(stream, "GIF", save_all=True, append_images=images[1:], loop=0, disposal=2,
                   duration=gif_delays(len(images), meta["cell_duration_ms"]))
    return stream.getvalue()


class Target:
    """Đọc và ghi repo đích mà không tải cả nhánh: chỉ lấy danh sách file và những file cần."""

    def __init__(self, folder, url, base):
        self.folder, self.base = folder, base
        if not folder.exists():
            subprocess.run(["git", "init", "-q", "--bare", folder], check=True)
            self.git("remote", "add", "origin", url)
            self.git("config", "remote.origin.promisor", "true")
            self.git("config", "remote.origin.partialclonefilter", "blob:none")
            self.git("config", "gc.auto", "0")  # repo tạm, dọn giữa chừng chỉ tốn giờ và đĩa
        self.known = {}

    def git(self, *args, data=None, env=None):
        return subprocess.run(["git", "--git-dir", self.folder, *args], input=data, check=True,
                              stdout=subprocess.PIPE, env={**os.environ, **(env or {})}).stdout

    def fetch(self, ref):
        # Lấy cả lịch sử (không kèm nội dung file) để catch_up tìm được commit gốc chung.
        self.git("fetch", "-q", "--no-tags", "--filter=blob:none", "origin", "refs/heads/" + ref)
        self.parent = self.git("rev-parse", "FETCH_HEAD").decode().strip()
        self.parents, self.tree, self.carry, self.clash = [self.parent], self.listing(self.parent), {}, False
        self.redo, self.outfit = set(), False

    def listing(self, commit):
        lines = self.git("ls-tree", "-r", "-z", commit).decode().split("\0")
        return {line.split("\t", 1)[1]: line.split()[2] for line in lines if line}

    def catch_up(self, newer_art=True):
        """Nhánh PR đang mở mà nhánh gốc đã đi tiếp: đứng trên nhánh gốc rồi chồng phần PR đã đổi lên.

        Hai PR cùng thêm mục vào một chỉ mục nên hay đụng nhau, vì vậy chỉ mục được gộp theo từng mục. Gói mà cả hai bên
        cùng đổi thì theo PR khi PR mang hình mới (newer_art), ngược lại theo nhánh gốc và ghi vào redo để dựng lại.
        """
        tip, ours = self.parent, self.tree
        self.fetch(self.base)
        root = self.git("merge-base", tip, self.parent).decode().strip()
        if root == self.parent:
            self.parent, self.parents, self.tree = tip, [tip], ours
            return
        before = self.listing(root)
        self.carry = {p: ours.get(p) for p in sorted(before.keys() | ours.keys()) if ours.get(p) != before.get(p)}
        if godot_outfit.ACTORS in self.carry:  # deliver ghép lại từ nhánh gốc mới, không gộp hai bản
            for path in (*godot_outfit.BUILT, *godot_outfit.ASTC):
                self.carry.pop(path, None)
        self.parents = [tip, self.parent]
        both = [p for p in self.carry if self.tree.get(p) not in (before.get(p), self.carry[p])]
        self.clash = bool(both)
        tables = [p for p in both if p.startswith("index/") and self.carry[p]]
        for path in both:
            if path in tables or path.endswith(".zip") and newer_art:
                continue
            # README và gói theo nhánh gốc: bước dựng tự thêm lại phần của nó.
            pair = path.removeprefix("astc4x4/")
            for name in (pair, "astc4x4/" + pair):
                self.carry.pop(name, None)
            if path.endswith(".zip"):
                self.redo.add(pair)
        for tree in (before, ours, self.tree):
            self.load(tables, tree)
        for path in tables:
            old, mine, theirs = (json.loads(self.known[tree[path]]) if path in tree else {} for tree in (before, ours, self.tree))
            data = table_bytes(path, merge(old, mine, theirs))
            self.carry[path] = self.store(data)
            self.known[self.carry[path]] = data  # chỉ có ở máy này, load không hỏi server được
        for path, oid in self.carry.items():
            if oid:
                self.tree[path] = oid
            else:
                self.tree.pop(path, None)

    def store(self, data):
        return self.git("hash-object", "-w", "--stdin", data=data).decode().strip()

    def load(self, paths, tree=None):
        tree = self.tree if tree is None else tree
        oids = sorted({tree[p] for p in paths if p in tree} - self.known.keys())
        if oids:
            self.git("-c", "fetch.negotiationAlgorithm=noop", "fetch", "-q", "--no-tags", "--no-write-fetch-head",
                     "--filter=blob:none", "--stdin", "origin", data="\n".join(oids).encode() + b"\n")
            stream = io.BytesIO(self.git("cat-file", "--batch", data="\n".join(oids).encode() + b"\n"))
            for oid in oids:
                self.known[oid] = stream.read(int(stream.readline().split()[2]))
                stream.read(1)

    def read(self, path):
        return self.known[self.tree[path]] if path in self.tree else None

    def commit(self, files, message):
        """Tạo commit từ các file đổi nội dung, None là xóa file. Trả None khi không có gì đổi."""
        env = {"GIT_INDEX_FILE": str(self.folder.resolve() / "export.index"),
               "GIT_AUTHOR_NAME": "github-actions[bot]", "GIT_COMMITTER_NAME": "github-actions[bot]",
               "GIT_AUTHOR_EMAIL": "41898282+github-actions[bot]@users.noreply.github.com",
               "GIT_COMMITTER_EMAIL": "41898282+github-actions[bot]@users.noreply.github.com"}
        changed, size = {}, 0
        for path, data in files.items():
            oid = None if data is None else self.store(data)
            if self.tree.get(path) != oid:
                changed[path] = oid
                size += len(data or b"")
        if size > PUSH_LIMIT:
            raise SystemExit(f"Phần thay đổi nặng {size / 1e9:.1f} GB, GitHub từ chối lần đẩy trên 2 GB. Hãy chia nhỏ phạm vi.")
        if not changed and not self.clash:
            return None
        changed = {**self.carry, **changed}
        # PR mở từ trước khi có ASTC: PNG của nó mới hơn bản ASTC trên nhánh gốc, merge vào là hai bản khác hình.
        alone = [p for p in self.carry if p.startswith("character/") and changed[p]
                 and "astc4x4/" + p in self.tree and "astc4x4/" + p not in changed]
        if alone:
            raise SystemExit(f"PR đang mở còn {len(alone)} gói PNG chưa có bản ASTC đi kèm, ví dụ {alone[0]}. "
                             "Chạy lại cho đủ các action của PR đó, hoặc đóng PR rồi chạy lại.")
        self.git("read-tree", self.parent, env=env)
        self.git("update-index", "-z", "--add", "--index-info", env=env,
                 data=b"".join((f"100644 {oid}" if oid else "0 " + "0" * 40).encode() + f"\t{path}\0".encode()
                               for path, oid in sorted(changed.items())))
        tree = self.git("write-tree", "--missing-ok", env=env).decode().strip()
        parents = [a for commit in self.parents for a in ("-p", commit)]
        return self.git("commit-tree", tree, *parents, data=message.encode(), env=env).decode().strip()

    def advance(self, commit):
        """Đứng trên commit vừa tạo để tạo tiếp commit sau."""
        self.parent, self.parents, self.tree, self.carry, self.clash = commit, [commit], self.listing(commit), {}, False


def merge(old, mine, theirs):
    """Gộp hai bản JSON cùng sửa từ old. Khóa mà mine đã đổi thì theo mine, còn lại theo theirs."""
    result = dict(theirs)
    for key in dict.fromkeys([*mine, *old]):
        if mine.get(key) == old.get(key):
            continue
        if key not in mine:
            result.pop(key, None)
        elif isinstance(mine[key], dict) and isinstance(theirs.get(key), dict):
            result[key] = merge(old.get(key) or {}, mine[key], theirs[key])
        else:
            result[key] = mine[key]
    return result


def convert(target, model, sources, archives, astcenc, jobs=4):
    """Trả file cần ghi, cảnh báo rời tay và GIF so sánh của từng action."""
    groups = {g["path"]: g["layers"] for g in json.loads((model.parent / "bundle-groups.json").read_bytes())}
    place = lambda path: "character/" + path.removeprefix("CharacterActionSet/")
    links = {path: model.parents[4] / path / "asset.yml" for path in sources}
    group = {path: linked_group(link)[1] if link.is_file() else path for path, link in links.items()}
    if not set(group.values()) <= groups.keys():
        raise SystemExit("bundle-groups.json thiếu nhóm của " + ", ".join(set(group.values()) - groups.keys()))
    present = {path.rsplit("/", 1)[0] for path in target.tree}
    everything = sources
    files, warnings, images = {}, {}, {}
    for archive in archives:
        with ZipFile(archive) as package:
            meta = json.loads(package.read("manifest.json"))
            action, count, sheets = meta["client_action"], len(meta["frames"]), {}
            # Mỗi vũ khí chỉ có động tác hợp với nó: tay không không có MeleeW, RangeW, DoubleW.
            sources = [path for path in everything if path.split("/")[2] != "Weapon" or place(path) not in present
                       or f"{place(path)}/{action}_0.zip" in target.tree]
            if not sources:
                continue
            new = {}
            for source in sources:
                own = sorted((b for b in meta["bundles"] if b["path"].rsplit("/", 1)[0] == group[source]),
                             key=lambda b: b["direction_id"])
                if [b["direction_id"] for b in own] != list(range(8)):
                    raise SystemExit(f"{action}: thiếu hướng của {source}")
                new[source] = [rows_of(package, b, sheets) for b in own]
        for source, directions in new.items():
            for i, rows in enumerate(directions):
                if {(r[0], r[1]) for r in rows} != {
                        (i * count + f, PART[n]) for f in range(count) for n in groups[group[source]]}:
                    raise SystemExit(f"{source}/{action}_{i}: thiếu frame hoặc layer")
        # Phần còn lại của nhân vật theo legacy.json: nhóm cầm vũ khí không có sprite tay không.
        kinds = {source.split("/")[2] for source in sources}
        kit = [g["path"] for g in character(action, model.parts[-4])["groups"]
               if g["path"].split("/")[-2] in {"Armor", "Helm", "Weapon"} - kinds]
        paths = {path: [f"{place(path)}/{action}_{i}.zip" for i in range(8)] for path in [*sources, *kit]}
        own = [p for source in sources for p in paths[source]]
        target.load([*(p for row in paths.values() for p in row), *(VARIANTS["astc4x4"][0] + p for p in own)])
        lost = [p for path in kit for p in paths[path] if target.read(p) is None]
        if lost:
            raise SystemExit(f"Nhánh đích thiếu trang bị mẫu để kiểm {action}: {lost[0]}")
        game = {path: [decode(target.read(p)) if target.read(p) else [] for p in row] for path, row in paths.items()}
        work = [(rows, {name: target.read(folder + path) for name, (folder, _) in VARIANTS.items()}, astcenc)
                for path, rows in zip(own, (rows for source in sources for rows in new[source]))]
        with ProcessPoolExecutor(jobs) as pool:
            results = pool.map(encode, work)
            for path in own:
                try:
                    packs = next(results)
                except ValueError as error:
                    raise SystemExit(f"{path}: {error}") from None
                files.update((VARIANTS[name][0] + path, data) for name, data in packs.items())
        files.update(index_files(target, own))
        # Các thư mục cùng loại là lựa chọn thay nhau, hình ghép chỉ mặc một món mỗi loại.
        worn = {path.split("/")[2]: path for path in reversed([*sources, *kit])}.values()
        before = [[r for path in worn for r in game[path][i]] for i in range(8)]
        after = [[r for path in worn for r in (new.get(path) or game[path])[i]] for i in range(8)]
        gaps = [detached(*rows) for rows in zip(before, after)]
        if sum(g[0] for g in gaps):
            warnings[action] = sum(g[0] for g in gaps), max(g[1] for g in gaps), count * 8
        if any(target.tree.get(p) != blob_id(files[p]) for p in own):
            images[action] = preview(meta, before, after)
    return {**files, **readme(target)}, warnings, images


def blob_id(data):
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


OUTFIT = ("Bộ áo mặc định trong `base/actors.zip` dùng các gói vừa đổi nên đã được ghép lại trong PR này, "
          f"bằng `content_tree.py outfit` của ktmcli `{godot_outfit.COMMIT[:12]}`. Bản ASTC của gói này được làm lại cùng lúc.")


def body(places, names, warnings, origin, skipped, outfit=False):
    lines = [f"Cập nhật {places} từ [Sketch]({origin['url']}), commit nguồn `{origin['sha'][:12]}`.", "",
             "PR này chỉ thay layer của các thư mục trên. Ảnh so sánh nằm ở comment bên dưới: hàng trên là bản đang "
             "dùng, hàng dưới là layer mới ghép với phần còn lại của nhân vật đang có trong game.", "",
             "Mỗi gói có bản PNG ở `character/` và bản ASTC 4x4 ở `astc4x4/character/`. Client chỉ dùng ASTC khi "
             "`index/layers.json` có khóa `textures`, PR này không đổi khóa đó.", "",
             "| Action | Bàn tay hoặc vũ khí rời cẳng tay |", "|---|---|"]
    for name in names:
        row = warnings.get(name)
        lines.append(f"| `{name}` | " + (f"⚠️ {row[0]} chỗ trong {row[2]} khung hình, xa nhất {row[1]} px |" if row else "Không |"))
    if skipped:
        lines += ["", "Chưa đưa vào vì YAML trên `master` đã đổi sau khi render: " + ", ".join(f"`{n}`" for n in skipped)]
    if outfit:
        lines += ["", OUTFIT]
    return "\n".join([*lines, "", "Sau khi merge, chạy `./qa sync` trên server QA để lấy asset mới."])


def deliver(target, repo, prefix, run, build, message, newer_art=True):
    """Đẩy file của build(PR đang mở) lên nhánh PR đó hoặc nhánh mới. commit là None khi không có gì đổi."""
    for attempt in range(3):
        opened = [p for p in json.loads(gh(f"repos/{repo}/pulls?state=open&base={target.base}&per_page=100"))
                  if p["head"]["ref"].startswith(prefix) and p["head"]["repo"]["full_name"] == repo]
        branch = opened[0]["head"]["ref"] if opened else prefix + run
        target.fetch(branch if opened else target.base)
        if opened:
            target.catch_up(newer_art)
        files, *extra = build(opened)
        touched = {p for p, data in files.items() if data is not None and target.tree.get(p) != blob_id(data)} | target.carry.keys()
        base = godot_outfit.rebuild(target, touched, files)
        target.outfit = bool(base)
        files.update(base)
        commit = target.commit(files, message)
        if not commit or subprocess.run(["git", "--git-dir", target.folder, "push", "-q", "origin",
                                         f"{commit}:refs/heads/{branch}"]).returncode == 0:
            return opened, branch, commit, extra
    raise SystemExit("Không push được lên repo đích. Kiểm quyền Contents của token.")


def export(args):
    from publish import attachment
    from texture_compress import verify

    astcenc = verify(args.astcenc)
    archives = sorted(args.sprites.glob("*-8dir.zip"))
    if not archives:
        raise SystemExit("Không có ZIP nào để chuyển.")
    sex, _, asset = args.model.parent.parts[-3:]
    prefix = f"sketch/{sex.lower()}-{asset}-"
    repo = args.repo
    short = ", ".join(path.removeprefix("CharacterActionSet/") for path in args.folders)
    target = Target(args.work, args.url or f"https://github.com/{repo}.git", args.base)
    opened, branch, commit, (warnings, images) = deliver(
        target, repo, prefix, args.run, lambda _: convert(target, args.model, args.folders, archives, astcenc),
        f"Cập nhật {short} từ Sketch {args.sha[:12]}\n\nNguồn: {args.origin}\n")
    if not commit:
        print("Không có gì mới so với", branch if opened else args.base)
        return
    names = sorted(images)
    places = ", ".join(f"`{path.replace('CharacterActionSet', 'character', 1)}`" for path in args.folders)
    text = body(places, names, warnings, {"url": args.origin, "sha": args.sha}, args.skipped, target.outfit)
    kinds = {}
    for archive in archives:
        with ZipFile(archive) as z:
            data = json.loads(z.read("manifest.json"))
            kinds.setdefault(data["provenance"].get("variant", "a3"), []).append(data["client_action"])
    text += "\n\n" + "\n".join(f"- ZIP `{kind}` · {', '.join(actions)}" for kind, actions in kinds.items())
    # Mô tả PR luôn nói về cả nhánh, còn text chỉ nói về lượt này.
    whole = godot_report.structure(target, commit, branch, repo) + "\n\n## Lượt xuất mới nhất\n\n" + text
    if opened:
        # Tiêu đề cũ chỉ nêu action của lượt đầu.
        pull = json.loads(gh(f"repos/{repo}/pulls/{opened[0]['number']}", "-X", "PATCH", body={
            "title": opened[0]["title"].split(": ")[0] + ": nhiều action", "body": whole}))
    else:
        pull = json.loads(gh(f"repos/{repo}/pulls", "-X", "POST", body={
            "title": f"[sketch] Cập nhật {short}: {', '.join(names) if len(names) < 4 else f'{len(names)} action'}",
            "head": branch, "base": args.base, "body": whole}))
    print(pull["html_url"])
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as stream:
            stream.write(f"## PR: {pull['html_url']}\n\n{whole}\n")
    # Mô tả bị lượt sau ghi đè nên mỗi lượt có comment riêng.
    parts = [text]
    if not args.no_preview:
        os.environ["REPOSITORY_ID"] = str(pull["base"]["repo"]["id"])
        parts += [f"**{name}**\n\n![{name}]({attachment(name + '.gif', images[name])})" for name in names]
    gh(f"repos/{repo}/issues/{pull['number']}/comments", "-X", "POST", body={"body": "\n\n".join(parts)})


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    command = commands.add_parser("names")
    command.add_argument("--request", help="đường dẫn bộ hoặc action, hoặc all")
    command.add_argument("--model", type=Path, help="bộ cần xét cùng --changed")
    command.add_argument("--title", default="")
    command.add_argument("--changed", type=Path, help="file chứa danh sách đường dẫn đã đổi")
    command = commands.add_parser("collect")
    command.add_argument("model", type=Path)
    command.add_argument("names", nargs="+")
    command.add_argument("--variant", choices=["auto", "a3", "legacy"], default="auto")
    command.add_argument("--run-id", help="Chỉ lấy artifact do lần buộc dựng lại vừa tạo")
    command.add_argument("--repo", required=True)
    command.add_argument("--out", type=Path, required=True)
    command = commands.add_parser("export")
    command.add_argument("model", type=Path)
    command.add_argument("--folders", nargs="+", required=True, help="thư mục cần đưa sang")
    command.add_argument("--sprites", type=Path, required=True)
    command.add_argument("--repo", default="TrdHuy/KiemTheMobile.Client.Resources_001")
    command.add_argument("--url")
    command.add_argument("--base", default="godot")
    command.add_argument("--work", type=Path, required=True)
    command.add_argument("--sha", required=True)
    command.add_argument("--origin", required=True, help="link PR hoặc lượt CI nguồn")
    command.add_argument("--run", required=True)
    command.add_argument("--skipped", nargs="*", default=[])
    command.add_argument("--no-preview", action="store_true")
    command.add_argument("--astcenc", default=os.environ.get("ASTCENC"))
    args = parser.parse_args()
    if args.command == "names":
        if args.request is not None:
            model, names, places = requested(args.request)
        else:
            model, places = args.model, sorted(folders(args.model))
            changed = {Path(line).resolve() for line in args.changed.read_text().splitlines() if line}
            data = args.model.resolve().parent
            # Sửa script dựng không đổi sprite đã duyệt, nên chỉ xét dữ liệu của bộ này.
            names = sorted(select(args.model, changed & {p for p in changed if p.is_relative_to(data)} or {data}))
            pick = pilot(args.title)
            if pick and names:
                names = [name for name in names if name in pick]
                if not names:
                    raise SystemExit("Action pilot nằm ngoài diff của model")
            # Thư mục vừa được khai báo dùng lại model cần nhận đủ mọi action.
            if any(Path(path, "asset.yml").resolve() in changed for path in places):
                names = actions(args.model)
        print(f"model={model.as_posix()}\nnames={' '.join(names)}\nfolders={' '.join(places)}")
    elif args.command == "collect":
        args.out.mkdir(parents=True, exist_ok=True)
        print(" ".join(collect(args.repo, args.model, args.names, args.out, args.variant, args.run_id)))
    else:
        export(args)


if __name__ == "__main__":
    main()
