"""Chuyển gói nhân vật đang có trên nhánh godot của Client.Resources_001 sang atlas xếp chặt và ASTC 4x4, qua một PR.

Nguồn là chính gói trên nhánh godot, không cần Blender hay dữ liệu của Sketch. Gói đã có đủ hai bản khớp nhau thì bỏ qua,
nên chạy lại không tạo thay đổi thừa. Chỉ cần một gói lỗi là dừng, không tạo PR.

GitHub từ chối lần đẩy trên 2 GB, nên các gói được chia đợt và mỗi đợt là một commit đẩy lên nhánh tạm WORK. Nhánh của PR
chỉ nhận kết quả khi WORK đã đủ và qua verify(). Lượt chạy bị ngắt thì lượt sau cùng phạm vi đi tiếp từ WORK.
"""
import argparse
import fnmatch
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

import godot_outfit
from godot_export import ATLAS, OUTFIT, VARIANTS, Target, gh, index_files, readme

# Vài vũ khí của Unity có gói hướng 8 tới 15.
PACK = re.compile(r"character/(Rider|[^/]+/[^/]+)/([^/]+)/([^/]+)_\d+\.zip")
ASTC = VARIANTS["astc4x4"][0]
PREFIX = "migrate/atlas-"
WORK = "migrate-dang-chay/atlas"
BATCH = 4000  # gói mỗi đợt, cả hai bản nặng khoảng 250 MB và nhiều nhất 600 MB
NOTE = "Số liệu: "  # dòng JSON trong commit của mỗi đợt, để lượt chạy tiếp vẫn cộng đủ số cho mô tả PR


def chosen(tree, group="*", sets="*", actions="*"):
    """Gói PNG có nhóm, bộ và action khớp một trong các mẫu cách nhau bằng khoảng trắng."""
    match = lambda name, rules: any(fnmatch.fnmatchcase(name, rule) for rule in rules.split())
    found = ((path, PACK.fullmatch(path)) for path in tree)
    return sorted(path for path, m in found if m and match(m[1], group) and match(m[2], sets) and match(m[3], actions))


def finished(png, astc):
    """Cả hai bản đều đúng định dạng và nén từ cùng một atlas."""
    import bundle

    try:
        packs = [bundle.read(data) for data in (png, astc) if data]
    except bundle.NewerVersion as error:
        raise SystemExit(str(error)) from None
    except ValueError:
        return False  # gói hỏng: để convert_assets đọc lại và báo tên gói
    return len(packs) == 2 and packs[0].rows == packs[1].rows and (
        packs[0].meta.get("pixels") == packs[1].meta.get("pixels") is not None)


def migrate(target, args, paths, number, before):
    """Chuyển một đợt. Trả (file cần ghi, số gói cần chuyển, manifest hoặc None khi không phải chuyển gì).

    before là cây lúc chưa chuyển gì. --again nén lại mọi gói, trừ gói mà lượt bị ngắt đã nén lại rồi.
    """
    target.load([name for path in paths for name in (path, ASTC + path)])
    with tempfile.TemporaryDirectory(dir=args.out) as folder:
        source, out, todo = Path(folder, "source"), Path(folder, "result"), []
        for path in paths:
            data, astc = target.read(path), ASTC + path
            if finished(data, target.read(astc)) and not (args.again and target.tree[astc] == before.get(astc)):
                continue
            todo.append(path)
            (source / path).parent.mkdir(parents=True, exist_ok=True)
            (source / path).write_bytes(data)
        for path in paths:
            for name in (path, ASTC + path):
                target.known.pop(target.tree.get(name), None)  # một đợt nặng vài trăm MB
        files, manifest = {}, None
        if todo:
            listing = Path(folder, "packs.txt")
            listing.write_text("\n".join(todo))
            done = subprocess.run([sys.executable, ATLAS / "convert_assets.py", f"@{listing}", "--root", source, "--out", out,
                                   "--align", "source", "--jobs", str(args.jobs), *(["--dry-run"] if args.dry_run else [])],
                                  stdout=sys.stderr)
            if (out / "manifest.json").exists():
                shutil.copyfile(out / "manifest.json", args.out / f"manifest-{number:02}.json")
            if done.returncode:
                raise SystemExit("Có gói không chuyển được, xem lý do ở trên và trong manifest. Không tạo PR.")
            if args.dry_run:
                return {}, len(todo), None
            manifest = json.loads((out / "manifest.json").read_bytes())
            if not manifest["complete"] or list(manifest["packs"]) != sorted(todo) or any(
                    manifest["totals"][p]["files"] != len(todo) for p in VARIANTS):
                raise SystemExit("Kết quả thiếu gói so với danh sách cần chuyển. Không tạo PR.")
            for path in todo:
                for profile, (prefix, _) in VARIANTS.items():
                    files[prefix + path] = (out / profile / path).read_bytes()
    if args.dry_run:
        return {}, 0, None
    files.update(index_files(target, paths))
    return {**files, **readme(target)}, len(todo), manifest


def push(target, *refs):
    for attempt in range(3):
        # Gói ZIP không nén thêm được: bỏ tìm delta để không tốn giờ.
        if subprocess.run(["git", "--git-dir", target.folder, "-c", "pack.window=0", "push", "-q", "origin", *refs]).returncode == 0:
            return
    raise SystemExit("Không push được lên repo đích. Kiểm quyền Contents của token. Chạy lại thì đi tiếp từ đợt đã đẩy.")


def notes(target, since):
    """Số liệu các đợt đã đẩy sau commit since, cũ trước mới sau."""
    lines = target.git("log", "--reverse", "--first-parent", "--format=%B", target.parent, "^" + since).decode().splitlines()
    return [json.loads(line.removeprefix(NOTE)) for line in lines if line.startswith(NOTE)]


def begin(target, repo, scope):
    """Đứng ở chỗ phải làm tiếp. Trả (PR đang mở hoặc None, commit lúc chưa chuyển gì, có đang làm dở không)."""
    opened = next((p for p in json.loads(gh(f"repos/{repo}/pulls?state=open&base={target.base}&per_page=100"))
                   if p["head"]["ref"].startswith(PREFIX) and p["head"]["repo"]["full_name"] == repo), None)
    main = opened["head"]["ref"] if opened else target.base
    target.fetch(main)
    since, resumed = target.parent, False
    if target.git("ls-remote", "origin", "refs/heads/" + WORK):
        target.fetch(WORK)
        resumed = target.git("merge-base", target.parent, since).decode().strip() != target.parent
        if resumed:
            old = next((note["scope"] for note in reversed(notes(target, since))), scope)
            if old != scope:
                raise SystemExit(f"Nhánh {WORK} đang dở phạm vi {json.dumps(old, ensure_ascii=False)}. Chạy lại đúng phạm vi đó "
                                 "để làm nốt, hoặc xóa nhánh này để bỏ phần dở.")
        else:
            target.fetch(main)  # phần của lượt trước đã vào PR hoặc nhánh gốc
    return opened, since, resumed


def verify(target, paths):
    """Kiểm cả nhánh trên server trước khi đưa vào PR: đủ hai bản, chỉ mục trỏ đúng, phát hành được."""
    if target.git("ls-remote", "origin", "refs/heads/" + WORK).decode().split("\t")[0] != target.parent:
        raise SystemExit(f"Nhánh {WORK} trên server khác bản vừa đẩy. Không tạo PR.")
    tables = {}
    target.load([name for name in target.tree if name.startswith("index/layers-")])
    for path in paths:
        group, action, direction = re.fullmatch(r"character/(.+)/([^/]+)_(\d+)\.zip", path).groups()
        for folder, suffix in VARIANTS.values():
            name = f"index/layers-{action}{suffix}.json"
            if name not in tables:
                tables[name] = json.loads(target.read(name) or b"{}")
            if folder + path not in target.tree or tables[name].get(group, {}).get(direction) != folder + path:
                raise SystemExit(f"Nhánh {WORK} thiếu {folder + path} hoặc {name} không trỏ tới gói đó. Không tạo PR.")
    return godot_outfit.check(target)


def summary(args, rows, total, outfit, published):
    count = sum(row["packs"] for row in rows)
    scopes = {json.dumps(row["scope"]): row["scope"] for row in rows}.values()
    lines = [f"Chuyển gói nhân vật sang atlas xếp chặt và ASTC 4x4. Nguồn là gói đang có trên nhánh `{args.base}`, "
             f"do [CI của Sketch]({args.origin}) chạy.", "",
             *(f"- Phạm vi: nhóm `{s['group']}`, bộ `{s['sets']}`, action `{s['actions']}`" for s in scopes),
             # Gói phải dựng lại vì nhánh gốc có hình mới được đếm hai lần.
             f"- Chuyển {count} gói, {max(0, total - count)} gói đã đủ hai bản từ trước"]
    rows = [row for row in rows if row["packs"]]
    if rows:
        add = lambda profile, key: f"{sum(r['totals'][profile][key] for r in rows) / 2 ** 20:,.1f} MiB".replace(",", " ").replace(".", ",")
        worst = min(row["worst"] for row in rows)
        lines += ["", "| | Gói cũ | PNG xếp chặt | ASTC 4x4 |", "|---|--:|--:|--:|",
                  *(f"| {title} | {add('png', 'source_' + key)} | {add('png', 'output_' + key)} | {add('astc4x4', 'output_' + key)} |"
                    for title, key in (("Dung lượng tải", "zip_bytes"), ("Texture sau khi nạp", "texture_bytes"))), "",
                  f"PNG giống gói cũ từng điểm ảnh. ASTC lệch nhiều nhất ở `{worst[1]}`, PSNR {str(worst[0]).replace('.', ',')} dB."]
    if outfit:
        lines += ["", OUTFIT]
    if published:
        lines += ["", f"Đã kiểm cả nhánh bằng `content_tree.py publish` của ktmcli: `{published.splitlines()[-1]}`."]
    return "\n".join([*lines, "", "PNG giữ đường dẫn cũ nên client nào cũng đọc được. ASTC chỉ được dùng khi `index/layers.json` có "
                      "khóa `textures`, PR này không đổi khóa đó. Manifest từng gói nằm trong artifact của lượt CI.", "",
                      "Refs TrdHuy/KiemTheMobile#361"])


def run(args):
    from texture_compress import verify as verify_astcenc

    if not args.dry_run:
        verify_astcenc(os.environ.get("ASTCENC"))
    args.out.mkdir(parents=True, exist_ok=True)
    target = Target(args.work, args.url or f"https://github.com/{args.repo}.git", args.base)
    scope = {"group": args.group, "sets": args.sets, "actions": args.actions, "again": args.again}
    if args.dry_run:
        target.fetch(args.base)
        opened, since, resumed = None, target.parent, False
    else:
        opened, since, resumed = begin(target, args.repo, scope)
        if opened or resumed:
            target.catch_up(newer_art=False)
    base, before = target.listing("FETCH_HEAD"), target.listing(since)
    strange = [path for path in target.tree if path.startswith("character/") and path.endswith(".zip") and not PACK.fullmatch(path)]
    if strange:
        raise SystemExit(f"{len(strange)} gói nhân vật có tên không nhận ra nên sẽ bị bỏ sót, ví dụ {strange[0]}")
    paths = chosen(target.tree, args.group, args.sets, args.actions)
    if not paths:
        raise SystemExit(f"Không có gói nào khớp nhóm '{args.group}', bộ '{args.sets}', action '{args.actions}'")
    # Gói phải dựng lại sau khi gộp nhánh gốc đi trước, để nằm chung commit với phần gộp.
    paths = [*sorted(target.redo & target.tree.keys()), *(path for path in paths if path not in target.redo)]
    batches = [paths[i:i + BATCH] for i in range(0, len(paths), BATCH)]

    def send(files, title, note):
        commit = target.commit(files, f"{title}\n\nNguồn: {args.origin}\n{NOTE}{json.dumps({'scope': scope, **note}, ensure_ascii=False)}\n")
        if commit:
            push(target, f"{commit}:refs/heads/{WORK}")
            target.advance(commit)
        return bool(commit)

    count, new = 0, resumed
    for number, part in enumerate(batches, 1):
        files, todo, manifest = migrate(target, args, part, number, before)
        count += todo
        note = {"packs": todo}
        if manifest:
            note |= {"totals": manifest["totals"], "worst": min([r["astc4x4"]["psnr"] or 99, n] for n, r in manifest["packs"].items())}
        if not args.dry_run:
            new |= send(files, f"Chuyển gói nhân vật sang atlas xếp chặt và ASTC 4x4, đợt {number}/{len(batches)}", note)
        free = shutil.disk_usage(args.out).free / 1e9
        print(f"Đợt {number}/{len(batches)}: chuyển {todo} trên {len(part)} gói, đĩa còn trống {free:.1f} GB", file=sys.stderr, flush=True)
    if args.dry_run:
        print(f"Sẽ chuyển {count} gói trong {len(batches)} đợt, {len(paths) - count} gói đã xong từ trước. Chưa ghi gì.")
        return
    # Ghép bộ áo một lần, từ kết quả cuối.
    outfit = godot_outfit.rebuild(target, {p for p in base.keys() | target.tree.keys() if base.get(p) != target.tree.get(p)}, {})
    target.clash |= resumed and len(target.parents) > 1  # làm dở mà nhánh gốc đã đi tiếp: phần gộp cũng phải lên server
    new |= send(outfit, "Ghép lại bộ áo mặc định" if outfit else "Gộp nhánh gốc", {"packs": 0})
    if not new:
        print("Không có gì mới so với", opened["head"]["ref"] if opened else args.base)
        return
    published = verify(target, paths)
    text = summary(args, notes(target, since), len(paths), outfit, published)
    branch = opened["head"]["ref"] if opened else PREFIX + args.run
    push(target, f"{target.parent}:refs/heads/{branch}")
    if opened:
        gh(f"repos/{args.repo}/issues/{opened['number']}/comments", "-X", "POST", body={"body": text})
    else:
        opened = json.loads(gh(f"repos/{args.repo}/pulls", "-X", "POST", body={
            "title": "[sketch] Chuyển gói nhân vật sang atlas xếp chặt và ASTC", "head": branch, "base": args.base, "body": text}))
    push(target, f":refs/heads/{WORK}")
    print(f"{opened['html_url']}\n\n{text}")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("group", help="mẫu nhóm cách nhau bằng khoảng trắng, ví dụ 'Male/Armor', 'Male/* Rider' hoặc '*'")
    parser.add_argument("--sets", default="*", help="mẫu tên bộ, ví dụ 'armor0* armor12'")
    parser.add_argument("--actions", default="*", help="mẫu tên action, ví dụ 'Ride*'")
    parser.add_argument("--repo", default="TrdHuy/KiemTheMobile.Client.Resources_001")
    parser.add_argument("--url")
    parser.add_argument("--base", default="godot")
    parser.add_argument("--work", type=Path, required=True, help="repo git tạm")
    parser.add_argument("--out", type=Path, required=True, help="thư mục trống cho manifest và file tạm")
    parser.add_argument("--jobs", type=int, default=4)
    parser.add_argument("--again", action="store_true", help="nén lại ASTC cả gói đã xong, dùng sau khi đổi profiles.json")
    parser.add_argument("--dry-run", action="store_true", help="chỉ đọc, kiểm nguồn và đếm gói")
    parser.add_argument("--origin", default="", help="link lượt CI")
    parser.add_argument("--run", default="local")
    run(parser.parse_args(argv))


if __name__ == "__main__":
    main()
