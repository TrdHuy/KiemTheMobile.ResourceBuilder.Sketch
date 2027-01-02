"""Đưa các map trong Terrain/ vào nhánh godot của Client.Resources_001 qua một PR.

Mỗi thư mục có map.json khai `map_id` và `goi` thành bốn gói trong map/<goi>/:
  images.zip   t<n>.webp 2048x2048, đánh số từ góc dưới bên trái, đủ cho client chưa có hiệu ứng
  layers.zip   ô nền đã bỏ cây (cùng số ô), vật lay nền trong suốt, mặt nạ nước, hướng chảy, khói, đèn, cánh hoa
  grid-<id>.zip, preview.zip  cùng định dạng với các map đang có
index/terrain.json trỏ tới các gói. Map trong game chỉ đổi khi map.json có khóa "thay" hoặc sua-diem.json có khai, xem map_swap.py.
doi-ten.json đổi tên nhân vật trong câu chữ của game, cũng ở map_swap.py.
doi-gia.json đổi giá gốc của vật phẩm, cũng ở map_swap.py.
"""
import argparse
from collections import Counter
import io
import json
import os
from pathlib import Path
import xml.etree.ElementTree as ET
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

from PIL import Image, ImageOps

from godot_export import Target, deliver, gh
from map_swap import swap
from publish import attachment

SKETCH = "TrdHuy/KiemTheMobile.ResourceBuilder.Sketch"
LIMIT = 64 * 1024 * 1024  # client từ chối gói lớn hơn
PART = 2048
CELL = 20
README_ROW = ("| `map/<tên map>/layers.zip`, `index/terrain.json` | Lớp cây lay và hiệu ứng của map mới, "
              "CI của repo Sketch tạo từ `Terrain/` | |\n")
ANCHOR = "\n| `sound/` |"
Image.MAX_IMAGE_PIXELS = None


def fail(name, text):
    raise SystemExit(f"{name}: {text}")


def webp(image, **options):
    stream = io.BytesIO()
    image.save(stream, "WEBP", method=4, **options)
    return stream.getvalue()


def pack(files):
    """Giờ cố định nên cùng nội dung luôn ra cùng byte. Lưới .bin nén được vài chục lần, ảnh thì không."""
    stream = io.BytesIO()
    with ZipFile(stream, "w") as package:
        for name, data in files:
            package.writestr(ZipInfo(name), data, compress_type=ZIP_DEFLATED if name.endswith(".bin") else ZIP_STORED)
    return stream.getvalue()


def painting(folder, size, scale=None):
    """Ghép tranh gốc từ các ô <cột>-<hàng>.webp rồi thu một lần về cỡ trong game.

    Có `ty_le` thì thu đúng tỉ lệ đó, phần lẻ dưới một ô va chạm ở mép phải và mép dưới bị cắt.
    """
    tiles = {tuple(map(int, p.stem.split("-"))): Image.open(io.BytesIO(p.read_bytes())) for p in (folder / "nguon/tranh").glob("*.webp")}
    right, bottom = max(tiles, default=(0, 0)), max((y for _, y in tiles), default=0)
    if set(tiles) != {(x, y) for x in range(right[0] + 1) for y in range(bottom + 1)}:
        fail(folder.name, "nguon/tranh thiếu ô")
    whole = Image.new("RGB", (right[0] * PART + tiles[right[0], 0].width, bottom * PART + tiles[0, bottom].height))
    for (x, y), tile in tiles.items():
        whole.paste(tile, (x * PART, y * PART))
    if not scale:
        if abs(whole.width / whole.height - size[0] / size[1]) > 0.001:
            fail(folder.name, f"tranh gốc {whole.size} khác tỉ lệ với cỡ xuất {size}")
        return whole.resize(size, Image.LANCZOS)
    if not all(0 <= full * scale - n < CELL for full, n in zip(whole.size, size)):
        fail(folder.name, f"tranh gốc {whole.size} thu {scale} lần không ra cỡ xuất {size}")
    return whole.resize(size, Image.LANCZOS, box=(0, 0, size[0] / scale, size[1] / scale))


def sheets(image):
    """{số ô: ảnh}. Client đếm ô từ hàng dưới cùng, phần thừa ở trên và bên phải kéo dài màu mép để không lộ viền đen."""
    columns, rows = -(-image.width // PART), -(-image.height // PART)
    pad = columns * PART - image.width, rows * PART - image.height
    full = Image.new("RGB", (columns * PART, rows * PART))
    full.paste(image, (0, pad[1]))
    if pad[0]:
        full.paste(image.crop((image.width - 1, 0, image.width, image.height)).resize((pad[0], image.height)), (image.width, pad[1]))
    if pad[1]:
        full.paste(full.crop((0, pad[1], full.width, pad[1] + 1)).resize((full.width, pad[1])), (0, 0))
    return {row * columns + column + 1: full.crop((column * PART, full.height - (row + 1) * PART,
                                                   (column + 1) * PART, full.height - row * PART))
            for row in range(rows) for column in range(columns)}, columns, rows


def markers(folder):
    """Điểm trên bản đồ, cùng thứ tự trường với scripts/region_data.py của ktmcli."""
    rows = {"npc": [], "monster": [], "gather": [], "portal": []}
    for node in ET.parse(folder / "server/npcs.xml").iterfind(".//NPC"):
        a = node.attrib
        if a.get("VisibleOnMinimap") == "1":
            rows["npc"].append([int(a["Code"]), a.get("MinimapName") or a["Name"], int(a["X"]), int(a["Y"])])
    for node in ET.parse(folder / "server/teleports.xml").iterfind(".//Teleport"):
        a = node.attrib
        rows["portal"].append([int(a["Code"]), a["Tip"], *(int(a[k]) for k in ("X", "Y", "To", "Key", "ToX", "ToY", "Radius"))])
    monsters = folder / "server/Monsters.xml"
    if monsters.is_file():
        raise SystemExit(f"{folder.name}: map có quái, cần thêm tên quái vào points.json trước khi xuất")
    return rows


def grid(folder, size):
    land, zones = ((folder / "server" / name).read_bytes() for name in ("Obs.txt", "Blur.txt"))
    side = round(len(land) ** 0.5)
    a = ET.parse(folder / "server/Obs.xml").getroot().attrib
    bounds = [int(a[k]) for k in ("MapWidth", "MapHeight", "OriginGridSizeXNum", "OriginGridSizeYNum")]
    if side not in (128, 256, 512, 1024) or len(zones) != side * side or len(land) != side * side or set(land) - {0, 1}:
        fail(folder.name, "lưới va chạm sai cỡ hoặc có giá trị khác 0 và 1")
    if max(bounds[2:]) >= side or not all(0 < n <= side * CELL for n in bounds) or max(size) != bounds[0]:
        fail(folder.name, f"Obs.xml {bounds} không khớp map {size}")
    if any(bool(x) != bool(y) for x, y in zip(land, zones)):
        fail(folder.name, "Blur.txt phải khác 0 đúng ở những ô đi được")
    points = markers(folder)
    for kind in ("npc", "portal"):
        for row in points[kind]:
            x, y = row[2] // CELL, row[3] // CELL
            if not (0 <= x < side and 0 <= y < side and land[x * side + y]):
                fail(folder.name, f"{row[1]} đứng ở ô không đi được ({row[2]}, {row[3]})")
    return pack([("land.bin", land), ("zones.bin", zones), ("points.json", json.dumps(points, ensure_ascii=False).encode())]), bounds, side


def layers(folder, image, whole):
    """Nền chỉ đổi ở vùng nen-tach.webp có alpha. Ô không có cây thì dùng lại ô trong images.zip."""
    cover = Image.open(folder / "lay/nen-tach.webp")
    if cover.size != image.size or cover.mode != "RGBA":
        fail(folder.name, "lay/nen-tach.webp phải là RGBA, cùng cỡ map")
    bare = image.copy()
    bare.paste(cover, (0, 0), cover.getchannel("A").point(lambda v: 255 * (v > 0)))
    files = [(f"t{n}.webp", webp(tile, quality=92)) for n, tile in sheets(bare)[0].items() if tile.tobytes() != whole[n].tobytes()]
    rows = json.loads((folder / "lay/lay.json").read_bytes())
    names = {row["f"] for row in rows}
    if names != {p.stem for p in (folder / "lay").glob("*.webp")} - {"nen-tach"} or len(names) != len(rows):
        fail(folder.name, "lay.json không khớp các hình trong lay/")
    for row in rows:
        with Image.open(folder / "lay" / (row["f"] + ".webp")) as item:
            # Tán tre ở mép trên được phép ló ra ngoài, cột cờ dài hơn lá cờ, nên chỉ xét chỗ chân đứng.
            if item.mode != "RGBA" or not (0 <= row["cx"] < image.width and 0 <= row["cy"] < image.height):
                fail(folder.name, f"{row['f']} không có alpha hoặc có chân nằm ngoài map")
    files += [(row["f"] + ".webp", (folder / "lay" / (row["f"] + ".webp")).read_bytes()) for row in rows]
    effects = json.loads((folder / "hieu-ung/effects.json").read_bytes())
    with Image.open(folder / "hieu-ung/mask.webp") as mask:
        if mask.size != tuple(-(-n // effects["ti_le"]) for n in image.size):
            fail(folder.name, f"mask.webp {mask.size} không bằng 1/{effects['ti_le']} map")
    width, height, _ = effects["huong"]
    if (folder / "hieu-ung/huong.bin").stat().st_size != width * height * 4:
        fail(folder.name, "huong.bin sai cỡ so với effects.json")
    effects["lay"] = rows
    files += [(n, (folder / "hieu-ung" / n).read_bytes()) for n in ("mask.webp", "huong.bin")]
    return pack([("effects.json", json.dumps(effects, ensure_ascii=False, separators=(",", ":")).encode()), *files])


def build(root):
    """({đường dẫn trong repo đích: byte}, dòng chỉ mục, ảnh xem, khai báo của map.json và diem-vao.json theo mã map)."""
    packs, index, views, maps = {}, {}, {}, {}
    for path in sorted(root.glob("*/map.json")):
        info, folder = json.loads(path.read_bytes()), path.parent
        if "map_id" not in info:
            continue
        key, name, size = str(info["map_id"]), info["goi"], tuple(info["xuat"])
        if key in index or any(row["images"] == f"map/{name}/images.zip" for row in index.values()):
            fail(folder.name, "trùng map_id hoặc tên gói với map khác")
        image = painting(folder, size, info.get("ty_le"))
        whole, columns, rows = sheets(image)
        view = ImageOps.contain(image, (1800, 1800), Image.LANCZOS)
        png = io.BytesIO()
        view.save(png, "PNG", optimize=True)
        cells, bounds, side = grid(folder, size)
        made = {"grid": (f"grid-{key}", cells),
                "images": ("images", pack((f"t{n}.webp", webp(tile, quality=92)) for n, tile in whole.items())),
                "preview": ("preview", pack([("preview.png", png.getvalue())])),
                "layers": ("layers", layers(folder, image, whole))}
        for kind, (file, data) in made.items():
            if len(data) >= LIMIT:
                fail(folder.name, f"gói {kind} nặng {len(data)} byte, vượt 64 MB")
            packs[f"map/{name}/{file}.zip"] = data
        index[key] = {"name": info["ten"], "width": size[0], "height": size[1], "part": PART, "columns": columns, "rows": rows,
                      "side": side, "bounds": bounds, **{kind: f"map/{name}/{file}.zip" for kind, (file, _) in made.items()}}
        views[key] = png.getvalue()
        spots = folder / "server/diem-vao.json"
        maps[key] = info, json.loads(spots.read_bytes()) if spots.is_file() else {"tu_map": {}}
    if not index:
        raise SystemExit("Terrain/ chưa có map nào khai map_id")
    return packs, index, views, maps


def output(target, packs, index, maps, fixes, names, prices):
    """(File cần ghi, các chỗ đã đổi của map được bật). Luôn dựng từ nhánh gốc.

    PR đang mở có file nào khác nhánh gốc mà lượt này không dựng ra thì trả về như nhánh gốc.
    """
    base = target.listing("FETCH_HEAD")  # deliver và export đều tải nhánh gốc sau cùng
    load = lambda paths: target.load(paths, base)
    read = lambda path: target.known[base[path]] if path in base else None
    load(["README.md", "index/terrain.json"])
    readme = read("README.md").decode()
    if README_ROW not in readme:
        if readme.count(ANCHOR) != 1:
            raise SystemExit("README nhánh đích không còn dòng sound/ trong bảng cấu trúc")
        readme = readme.replace(ANCHOR, "\n" + README_ROW + ANCHOR[1:])
    changed, done = swap(base, load, read, maps, index, packs, fixes, names, prices)
    old = json.loads(read("index/terrain.json") or b'{"maps":{}}')
    gone = {row[k] for row in old["maps"].values() for k in ("grid", "images", "preview", "layers")} - packs.keys()
    table = json.dumps({"schema": 1, "maps": index}, ensure_ascii=False, indent=1) + "\n"
    files = {**dict.fromkeys(gone), **packs, **changed, "index/terrain.json": table.encode(), "README.md": readme.encode()}
    stray = [p for p in base.keys() | target.tree.keys() if target.tree.get(p) != base.get(p) and p not in files]
    load(stray)
    return {**{p: read(p) for p in stray}, **files}, done


def body(target, packs, index, views, done, args, image):
    target.load([p for p in packs if p in target.tree])
    lines = [f"Map nền A3 từ Sketch, commit nguồn [`{args.sha[:12]}`](https://github.com/{SKETCH}/commit/{args.sha}), do [CI]({args.origin}) tạo.", ""]
    if args.draft:
        lines += ["Đây là bản thử từ PR chưa merge. Merge xong CI sẽ cập nhật từ `master` và chuyển sang sẵn sàng duyệt.", ""]
    if "doi-ten" in done:
        lines += [f"**Đổi tên nhân vật và câu chữ** theo `Terrain/doi-ten.json`, {done['doi-ten'][0]} câu trong `base/world.zip`, {done['doi-ten'][1]} tên trong danh sách NPC của các map. "
                  "Đưa lên CDN cùng lúc với bản GameServer mang chữ mới.", ""]
    if "doi-gia" in done:
        lines += [f"**Đổi giá gốc {done['doi-gia']} vật phẩm** trong `base/world.zip` theo `Terrain/doi-gia.json`, cho khớp giá server.", ""]
    for key in sorted(done.keys() - index.keys() - {"doi-ten", "doi-gia"}):
        edits = done[key]
        lines += [f"**Sửa mã cổng ở map {key}** theo `Terrain/sua-diem.json`, {len(edits)} giá trị trong `{edits[0][0]}`. "
                  "Mã phải khớp `teleports.xml` trên GameServer. Bỏ khai báo thì CI trả lại mã cũ.", ""]
    for key in sorted(done.keys() & index.keys()):
        edits = done[key]
        row, places = index[key], Counter(f"{path} › {entry}" if entry else path for path, entry, *_ in edits)
        lines += [f"**Đưa bản này lên CDN là đổi map {key} trong game**: {row['replaces']['name']} thành {row['name']}. "
                  "Lưới tường và cổng phải lên cùng lúc với dữ liệu map mới trên GameServer, lệch nhau thì nhân vật bị giật lùi.", "",
                  f"Gói cũ vẫn ở `{row['replaces']['images'].rpartition('/')[0]}/`. Lùi: cho CDN dùng lại commit trước PR này, "
                  "hoặc bỏ khóa `thay` trong `map.json` ở Sketch để CI trả lại map cũ.", "",
                  "| Chỗ còn ghi map cũ | Số giá trị đã đổi |", "|---|--:|", *(f"| `{p}` | {n} |" for p, n in places.items()), "",
                  f"Từng giá trị cũ và mới nằm ở `{row['grid'].rpartition('/')[0]}/thay.json`.", ""]
    if index.keys() - done.keys():
        lines += [f"Map {', '.join(sorted(index.keys() - done.keys()))} **chưa đổi trong game**: gói nằm ở thư mục riêng, chỉ `index/terrain.json` trỏ tới.", ""]
    lines += ["| Gói | Trước | Sau |", "|---|--:|--:|"]
    for path, data in packs.items():
        old = target.read(path)
        lines.append(f"| `{path}` | {f'{len(old) / 1e6:.2f} MB' if old else 'chưa có'} | {'không đổi' if old == data else f'{len(data) / 1e6:.2f} MB'} |")
    for key, row in index.items():
        with ZipFile(io.BytesIO(packs[row["layers"]])) as package:
            moving = len(json.loads(package.read("effects.json"))["lay"])
        points = json.loads(ZipFile(io.BytesIO(packs[row["grid"]])).read("points.json"))
        lines += ["", f"### {row['name']} (map {key})", "",
                  f"{row['width']}×{row['height']} px, {row['columns']}×{row['rows']} ô nền, {len(points['npc'])} NPC, {len(points['portal'])} cổng, "
                  f"{moving} vật lay.", "",
                  f"![{row['name']}]({image(f'map-{key}.png', views[key])})"]
    return "\n".join([*lines, "", "Refs TrdHuy/KiemTheMobile#362, TrdHuy/KiemTheMobile#368", "", "🤖 Generated with [Claude Code](https://claude.com/claude-code)"])


def export(args, packs, index, views, maps):
    path = args.source / "sua-diem.json"
    fixes = json.loads(path.read_bytes())["cong"] if path.is_file() else []
    path = args.source / "doi-ten.json"
    names = json.loads(path.read_bytes()) if path.is_file() else None
    path = args.source / "doi-gia.json"
    prices = json.loads(path.read_bytes())["gia"] if path.is_file() else []
    repo = args.repo
    target = Target(args.work, args.url or f"https://github.com/{repo}.git", args.base)
    if args.out:
        target.fetch(args.base)
        changed, done = output(target, packs, index, maps, fixes, names, prices)
        files = {p: d for p, d in changed.items() if d is not None}
        text = body(target, packs, index, views, done, args, lambda name, data: files.update({name: data}) or name)
        for path, data in {**files, "mo-ta.md": text.encode()}.items():
            (args.out / path).parent.mkdir(parents=True, exist_ok=True)
            (args.out / path).write_bytes(data)
        return

    def files(opened):
        if args.draft and opened and not opened[0]["draft"]:
            print(f"::notice::{opened[0]['html_url']} lấy từ master và đang chờ duyệt, lượt thử không ghi đè.")
            raise SystemExit(0)
        return output(target, packs, index, maps, fixes, names, prices)

    opened, branch, commit, (done,) = deliver(target, repo, "sketch/map-", args.run, files,
                                        f"Cập nhật map nền từ Sketch {args.sha[:12]}\n\nNguồn: {args.origin}\n")
    print("Commit mới:", commit or "không có, nội dung không đổi")
    if not commit and not opened:
        return
    target.fetch(args.base)
    os.environ["REPOSITORY_ID"] = str(json.loads(gh(f"repos/{repo}"))["id"])
    text = body(target, packs, index, views, done, args, attachment)
    if opened:
        pull = json.loads(gh(f"repos/{repo}/pulls/{opened[0]['number']}", "-X", "PATCH", body={"body": text}))
        if pull["draft"] and not args.draft:
            gh("graphql", body={"query": "mutation($id: ID!) { markPullRequestReadyForReview(input: {pullRequestId: $id}) "
                                         "{ clientMutationId } }", "variables": {"id": pull["node_id"]}})
    else:
        pull = json.loads(gh(f"repos/{repo}/pulls", "-X", "POST", body={
            "title": "[sketch] Map nền A3 cho client Godot", "head": branch, "base": args.base, "body": text, "draft": args.draft}))
    print(pull["html_url"])


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--source", type=Path, default=Path("Terrain"))
    parser.add_argument("--repo", default="TrdHuy/KiemTheMobile.Client.Resources_001")
    parser.add_argument("--url")
    parser.add_argument("--base", default="godot")
    parser.add_argument("--work", type=Path, required=True, help="repo git tạm")
    parser.add_argument("--sha", required=True)
    parser.add_argument("--origin", required=True, help="link lượt CI")
    parser.add_argument("--run", required=True)
    parser.add_argument("--draft", action="store_true", help="bản thử từ PR chưa merge")
    parser.add_argument("--out", type=Path, help="chỉ ghi kết quả ra thư mục này, không gọi GitHub")
    args = parser.parse_args(argv)
    export(args, *build(args.source))


if __name__ == "__main__":
    main()
