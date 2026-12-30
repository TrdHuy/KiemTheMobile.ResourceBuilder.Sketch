"""Đưa UI Thủy Mặc (UI/ThuyMac) vào nhánh godot của Client.Resources_001 qua một PR.

Mỗi nhóm có mon/ và ui.json, trừ icon ứng dụng, thành ui/<nhóm>.zip, các font thành ui/font.zip, index/ui.json trỏ tới các gói.
Tệp khác nằm cạnh ui.json (atlas, lưới, shader, bảng thông số) vào gói nguyên từng byte.
Style có cau-hinh/khoi.json thì món được thêm khối nổi ngay trước khi đóng gói, theo mức ghi trong đó. asset/ giữ bản phẳng.
Âm giao diện ở asset/am/ thành ui/am.zip: am.json và các file nó khai, không có ui.json.
Mọi phép kiểm chạy trên hình giải nén từ chính gói vừa tạo. Sai thì dừng trước khi ghi repo đích.
"""
import argparse
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZipFile

from PIL import Image, ImageChops, ImageStat

from godot_export import Target, deliver, gh, stored
from publish import attachment

SKETCH = "TrdHuy/KiemTheMobile.ResourceBuilder.Sketch"
TOOLS = Path(__file__).resolve().parents[3] / "UI/cong-cu"
LIMIT = 64 * 1024 * 1024  # client từ chối gói lớn hơn
# Tranh tĩnh chỉ là nguồn. Client phát bản chuyển động ở asset/nhan-vat-dong/.
SKIP = {"nhan_vat_nam", "nhan_vat_nu"}
README_ROW = "| `ui/<nhóm>.zip`, `ui/font.zip` | Hình và font giao diện Thủy Mặc, CI của repo Sketch tạo từ `UI/ThuyMac` | |\n"


def encode(path):
    """Món có alpha giữ nguyên từng điểm ảnh, kể cả màu dưới vùng trong suốt để viền không bị đen khi lọc.

    Đo trên bộ đầu tiên: bảy ảnh nền không mất dữ liệu nặng 14,3 MB, chất lượng 95 còn 4,3 MB và lệch trung bình 1,7/255.
    """
    stream = io.BytesIO()
    with Image.open(path) as image:
        lossy = image.mode == "RGB"
        image.save(stream, "WEBP", method=6, **({"quality": 95} if lossy else {"lossless": True, "exact": True}))
    return stream.getvalue()


def extras(folder):
    """Tệp đi kèm của nhóm. Hình .webp phải nằm trong mon/ để không lẫn với món."""
    files = sorted(p for p in folder.iterdir() if p.is_file() and p.name != "ui.json")
    if bad := [p.name for p in files if p.suffix == ".webp"]:
        raise SystemExit(f"{folder.name}: tệp đi kèm không được là .webp: {', '.join(bad)}")
    return files


def build(style):
    packs, source = {}, style / "asset"
    for folder in sorted(p.parent for p in source.glob("*/mon") if (p.parent / "ui.json").is_file()):
        if folder.name == "icon":  # icon ứng dụng nằm trong bản cài, client không tải
            continue
        info = json.loads((folder / "ui.json").read_bytes())
        items = {name: {k: row[k] for k in ("rong", "cao", "lat", "quang") if k in row} for name, row in info["mon"].items()
                 if name not in SKIP}
        table = json.dumps({"schema": info["schema"], "mon": items}, ensure_ascii=False, separators=(",", ":"))
        packs[folder.name] = stored([("ui.json", table.encode()),
                                     *((f"{name}.webp", encode(folder / "mon" / f"{name}.png")) for name in items),
                                     *((p.name, p.read_bytes()) for p in extras(folder))])
    packs["font"] = stored((p.name, p.read_bytes()) for p in sorted((source / "font").glob("*.ttf")))
    if (table := source / "am/am.json").is_file():
        names = [name for row in json.loads(table.read_bytes())["am"].values() for name in row["tep"]]
        packs["am"] = stored((name, (table.parent / name).read_bytes()) for name in ("am.json", *names))
    return packs


def raised(style, work):
    """Bản sao của style ở work, các món trong khoi.json đã thêm khối nổi. Không có mức nào thì trả chính style."""
    if not (style / "cau-hinh/khoi.json").is_file():
        return style
    sys.path.insert(0, str(TOOLS))
    from bo import Bo
    from khoi import ap
    copy = work / style.name
    (copy / "asset").mkdir(parents=True)
    if not ap(Bo(style), copy / "asset"):
        return style
    for link, source in ((work / "quy-uoc", style.parent / "quy-uoc"), (copy / "cau-hinh", style / "cau-hinh"),
                         *((copy / "asset" / p.name, p) for p in (style / "asset").iterdir())):
        if not link.exists():
            link.symlink_to(source.resolve())
    return copy


def run(script, *args):
    if subprocess.run([sys.executable, TOOLS / script, *args]).returncode:
        raise SystemExit(f"{script} báo lỗi, không tạo PR.")


def check(style, packs, copy):
    """Dựng lại bộ UI ở copy từ gói rồi kiểm như bản gốc. Trả {nhóm: {món: (sai khác lớn nhất, trung bình)}}."""
    shutil.copytree(style.parent / "quy-uoc", copy.parent / "quy-uoc")
    shutil.copytree(style / "cau-hinh", copy / "cau-hinh")
    source, work = style / "asset", copy / "asset"
    errors = {}
    for group, data in packs.items():
        if len(data) >= LIMIT:
            raise SystemExit(f"{group}: gói {len(data)} byte, vượt 64 MB")
        with ZipFile(io.BytesIO(data)) as package:
            if group == "font":
                package.extractall(work / "font")
                continue
            if group == "am":
                package.extractall(work / "am")
                shutil.copy(source / "am/manifest.json", work / "am")  # client không cần, chỉ để kiểm mã băm
                continue
            (work / group / "mon").mkdir(parents=True)
            package.extract("ui.json", work / group)
            errors[group] = {}
            for name in package.namelist()[1:]:
                if not name.endswith(".webp"):
                    if package.read(name) != (source / group / name).read_bytes():
                        raise SystemExit(f"{group}/{name}: tệp đi kèm bị đổi khi đóng gói")
                    package.extract(name, work / group)
                    continue
                before = Image.open(source / group / "mon" / name.replace(".webp", ".png"))
                after = Image.open(io.BytesIO(package.read(name))).convert(before.mode)
                after.save(work / group / "mon" / name.replace(".webp", ".png"), compress_level=1)
                if before.size != after.size:
                    raise SystemExit(f"{group}/{name}: sai cỡ sau khi nén")
                stat = ImageStat.Stat(ImageChops.difference(before, after))
                high = max(top for _, top in stat.extrema)
                if before.mode != "RGB" and high:
                    raise SystemExit(f"{group}/{name}: hình có alpha bị đổi khi nén")
                errors[group][Path(name).stem] = high, sum(stat.mean) / len(stat.mean)
        table = json.loads((work / group / "ui.json").read_bytes())
        for path in (p for p in (source / group / "mon").glob("*.png") if p.stem in SKIP):  # kiem.py cần đủ món
            shutil.copy(path, work / group / "mon")
            table["mon"][path.stem] = json.loads((source / group / "ui.json").read_bytes())["mon"][path.stem]
        (work / group / "ui.json").write_text(json.dumps(table))
    run("kiem.py", copy, "--nhom", ",".join(errors))
    run("font/kiem_font.py", copy)
    run("am/kiem_am.py", copy, "--nhanh")
    return errors


def contents(data):
    """{tên món hoặc tên tệp đi kèm: (byte, thông số)} của một gói."""
    with ZipFile(io.BytesIO(data)) as package:
        names = set(package.namelist())
        table = json.loads(package.read("ui.json"))["mon"] if "ui.json" in names else {}
        keys = {n: Path(n).stem if n.endswith((".webp", ".ttf")) else n for n in names - {"ui.json"}}
        return {key: (package.read(n), table.get(key)) for n, key in keys.items()}


def changes(old, new):
    """Trả câu mô tả và tên các món thêm hoặc đổi."""
    if old is None:
        return "Nhóm mới", set(contents(new))
    old, new = contents(old), contents(new)
    rows = (("Thêm", new.keys() - old.keys()), ("Đổi", {n for n in new.keys() & old.keys() if new[n] != old[n]}),
            ("Bỏ", old.keys() - new.keys()))
    text = " · ".join(f"{label}: " + ", ".join(f"`{n}`" for n in sorted(names)) for label, names in rows if names)
    return text or "Chỉ đổi `ui.json`", rows[0][1] | rows[1][1]


def sheet(copy, group, names):
    """Vẽ ảnh xem chỉ gồm các món đã cho."""
    path = copy / "asset" / group / "ui.json"
    info = json.loads(path.read_bytes())
    path.write_text(json.dumps({**info, "mon": {n: row for n, row in info["mon"].items() if n in names}}))
    run("xem.py", copy, group)
    return (copy / "xem" / f"{group}.png").read_bytes()


def output(target, packs):
    """Mọi file cần ghi so với cây đang đọc. None là gói của nhóm đã bỏ."""
    target.load(["README.md"])
    readme = target.read("README.md").decode()
    if "| `ui/" not in readme:
        if readme.count("\n| `base/` |") != 1:
            raise SystemExit("README nhánh đích không còn dòng base/ trong bảng cấu trúc")
        readme = readme.replace("\n| `base/` |", "\n" + README_ROW + "| `base/` |")
    index = {"schema": 1, "packs": {g: f"ui/{g}.zip" for g in packs if g != "font"}, "font": "ui/font.zip"}
    return {**{p: None for p in target.tree if p.startswith("ui/")}, **{f"ui/{g}.zip": d for g, d in packs.items()},
            "index/ui.json": (json.dumps(index, ensure_ascii=False, indent=1) + "\n").encode(), "README.md": readme.encode()}


def body(target, packs, errors, args, copy, image):
    """Mô tả PR: chỉ ghi phần khác với nhánh đích đang đọc. image(nhóm, ảnh) trả link ảnh xem."""
    paths = {p for p in target.tree if p.startswith("ui/")}
    target.load(paths)
    lines = [f"Giao diện Thủy Mặc từ Sketch, commit nguồn [`{args.sha[:12]}`](https://github.com/{SKETCH}/commit/{args.sha}), "
             f"do [CI]({args.origin}) tạo.", ""]
    if args.draft:
        lines += ["Đây là bản thử từ PR chưa merge. Merge xong CI sẽ cập nhật từ `master` và chuyển sang sẵn sàng duyệt.", ""]
    lines += ["| Gói thay đổi | Món thêm, đổi, bỏ | Số món | Dung lượng | Sai khác khi nén của món thêm, đổi (lớn nhất / trung bình, thang 255) |",
              "|---|---|--:|--:|---|"]
    pictures, same = [], []
    for group, data in packs.items():
        old = target.read(f"ui/{group}.zip")
        if old == data:
            same.append(f"`{group}`")
            continue
        text, names = changes(old, data)
        lossy = [errors.get(group, {}).get(n, (0, 0)) for n in names]
        high, mean = (max(column) for column in zip((0, 0), *lossy))
        lines.append(f"| `{group}` | {text} | {len(contents(data))} | {len(data) / 1e6:.2f} MB | {f'{high} / {mean:.2f}' if high else 'Không'} |")
        if names := names & errors.get(group, {}).keys():
            pictures += ["", f"**{group}**", "", f"![{group}]({image(group, sheet(copy, group, names))})"]
    lines += [f"| `{Path(p).stem}` | Bỏ cả gói | 0 | 0 | |" for p in sorted(paths) if Path(p).stem not in packs]
    if same:
        lines += ["", "Gói không đổi: " + ", ".join(same) + "."]
    if pictures:
        lines += ["", "Ảnh dưới đây chỉ có món thêm hoặc đổi, vẽ từ hình giải nén trong chính các gói.", *pictures]
    return "\n".join([*lines, "", "Refs TrdHuy/KiemTheMobile#315"])


def export(args, packs, errors, copy):
    repo = args.repo
    target = Target(args.work, args.url or f"https://github.com/{repo}.git", args.base)
    if args.out:
        target.fetch(args.base)
        files, images = output(target, packs), {}
        text = body(target, packs, errors, args, copy, lambda g, png: images.update({f"xem-{g}.png": png}) or f"xem-{g}.png")
        files.update(images, **{"mo-ta.md": text.encode()})
        for path, data in files.items():
            if data is not None:
                (args.out / path).parent.mkdir(parents=True, exist_ok=True)
                (args.out / path).write_bytes(data)
        return

    def files(opened):
        if args.draft and opened and not opened[0]["draft"]:
            print(f"::notice::{opened[0]['html_url']} lấy từ master và đang chờ duyệt, lượt thử không ghi đè.")
            raise SystemExit(0)
        return [output(target, packs)]

    opened, branch, commit, _ = deliver(target, repo, "sketch/ui-", args.run, files,
                                        f"Cập nhật giao diện Thủy Mặc từ Sketch {args.sha[:12]}\n\nNguồn: {args.origin}\n")
    print("Commit mới:", commit or "không có, nội dung không đổi")
    if not commit and not opened:
        return
    target.fetch(args.base)
    os.environ["REPOSITORY_ID"] = str(json.loads(gh(f"repos/{repo}"))["id"])
    text = body(target, packs, errors, args, copy, lambda g, png: attachment(f"{g}.png", png))
    if opened:
        pull = json.loads(gh(f"repos/{repo}/pulls/{opened[0]['number']}", "-X", "PATCH", body={"body": text}))
        if pull["draft"] and not args.draft:
            gh("graphql", body={"query": "mutation($id: ID!) { markPullRequestReadyForReview(input: {pullRequestId: $id}) "
                                         "{ clientMutationId } }", "variables": {"id": pull["node_id"]}})
    else:
        pull = json.loads(gh(f"repos/{repo}/pulls", "-X", "POST", body={
            "title": "[sketch] Giao diện Thủy Mặc cho client Godot", "head": branch, "base": args.base,
            "body": text, "draft": args.draft}))
    print(pull["html_url"])


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--source", type=Path, default=Path("UI/ThuyMac"))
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
    run("kiem.py", args.source)
    with tempfile.TemporaryDirectory() as work:
        source = raised(args.source, Path(work) / "khoi")
        packs = build(source)
        copy = Path(work) / args.source.name
        export(args, packs, check(source, packs, copy), copy)


if __name__ == "__main__":
    main()
