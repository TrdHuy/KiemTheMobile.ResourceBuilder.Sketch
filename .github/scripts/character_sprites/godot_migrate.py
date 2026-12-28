"""Chuyển gói nhân vật đang có trên nhánh godot của Client.Resources_001 sang atlas xếp chặt và ASTC 4x4, qua PR.

  groups  in JSON các nhóm khớp mẫu, ví dụ ["Male/Armor", "Rider"], để workflow chia việc
  run     chuyển một nhóm rồi tạo PR, hoặc cập nhật PR đang mở của nhóm đó

Nguồn là chính gói trên nhánh godot, không cần Blender hay dữ liệu của Sketch. Gói đã có đủ hai bản khớp nhau thì bỏ qua,
nên chạy lại không tạo thay đổi thừa. Chỉ cần một gói lỗi là dừng, không tạo PR.
"""
import argparse
import fnmatch
import json
import os
from pathlib import Path
import re
import subprocess
import sys

from godot_export import ATLAS, OUTFIT, VARIANTS, Target, deliver, gh, index_files, readme

PACK = re.compile(r"character/(Rider|[^/]+/[^/]+)/([^/]+)/([^/]+)_[0-7]\.zip")
ASTC = VARIANTS["astc4x4"][0]


def chosen(tree, group, sets="*", actions="*"):
    """Gói PNG thuộc nhóm, có bộ và action khớp một trong các mẫu cách nhau bằng khoảng trắng."""
    match = lambda name, rules: any(fnmatch.fnmatchcase(name, rule) for rule in rules.split())
    found = ((path, PACK.fullmatch(path)) for path in tree)
    return sorted(path for path, m in found if m and m[1] == group and match(m[2], sets) and match(m[3], actions))


def groups(tree, rules):
    names = {m[1] for m in map(PACK.fullmatch, tree) if m}
    return sorted(n for n in names if any(fnmatch.fnmatchcase(n, rule) for rule in rules.split()))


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


def migrate(target, args):
    """Trả (file cần ghi, manifest hoặc None khi không phải chuyển gì, số gói đã xong từ trước, gói cần chuyển)."""
    paths = sorted({*chosen(target.tree, args.group, args.sets, args.actions), *(target.redo & target.tree.keys())})
    if not paths:
        raise SystemExit(f"Không có gói nào khớp nhóm '{args.group}', bộ '{args.sets}', action '{args.actions}'")
    source, out, todo = args.out / "source", args.out / "result", []
    target.load([name for path in paths for name in (path, ASTC + path)])
    for path in paths:
        data = target.read(path)
        if finished(data, target.read(ASTC + path)) and not args.again:
            continue
        todo.append(path)
        (source / path).parent.mkdir(parents=True, exist_ok=True)
        (source / path).write_bytes(data)
    for path in paths:
        for name in (path, ASTC + path):
            target.known.pop(target.tree.get(name), None)  # một nhóm nặng vài trăm MB
    files, manifest = {}, None
    if todo:
        listing = args.out / "packs.txt"
        listing.write_text("\n".join(todo))
        done = subprocess.run([sys.executable, ATLAS / "convert_assets.py", f"@{listing}", "--root", source, "--out", out,
                               "--align", "source", "--jobs", str(args.jobs), *(["--dry-run"] if args.dry_run else [])])
        if done.returncode:
            raise SystemExit("Có gói không chuyển được, xem lý do ở trên và trong manifest.json. Không tạo PR.")
        if args.dry_run:
            return {}, None, len(paths) - len(todo), todo
        manifest = json.loads((out / "manifest.json").read_bytes())
        if not manifest["complete"] or list(manifest["packs"]) != todo or any(
                manifest["totals"][p]["files"] != len(todo) for p in VARIANTS):
            raise SystemExit("Kết quả thiếu gói so với danh sách cần chuyển. Không tạo PR.")
        for path in todo:
            for profile, (folder, _) in VARIANTS.items():
                files[folder + path] = (out / profile / path).read_bytes()
    if args.dry_run:
        return {}, None, len(paths), todo
    files.update(index_files(target, paths))
    return {**files, **readme(target)}, manifest, len(paths) - len(todo), todo


def summary(args, manifest, kept, todo, outfit=False):
    lines = [f"Chuyển `character/{args.group}` sang atlas xếp chặt và ASTC 4x4. Nguồn là gói đang có trên nhánh `{args.base}`, "
             f"do [CI của Sketch]({args.origin}) chạy.", "",
             f"- Phạm vi: bộ `{args.sets}`, action `{args.actions}`",
             f"- Chuyển {len(todo)} gói, {kept} gói đã đủ hai bản từ trước"]
    if not todo:
        lines += ["- Lượt này chỉ gộp chỉ mục với nhánh gốc"]
    if manifest:
        png, astc = (manifest["totals"][p] for p in VARIANTS)
        size = lambda value: f"{value / 2 ** 20:,.1f} MiB".replace(",", " ").replace(".", ",")
        worst = min(((r["astc4x4"]["psnr"] or 99, n) for n, r in manifest["packs"].items()))
        decibel = str(worst[0]).replace(".", ",")
        lines += ["", "| | Gói cũ | PNG xếp chặt | ASTC 4x4 |", "|---|--:|--:|--:|",
                  f"| Dung lượng tải | {size(png['source_zip_bytes'])} | {size(png['output_zip_bytes'])} | {size(astc['output_zip_bytes'])} |",
                  f"| Texture sau khi nạp | {size(png['source_texture_bytes'])} | {size(png['output_texture_bytes'])} | "
                  f"{size(astc['output_texture_bytes'])} |", "",
                  f"PNG giống gói cũ từng điểm ảnh. ASTC lệch nhiều nhất ở `{worst[1]}`, PSNR {decibel} dB."]
    if outfit:
        lines += ["", OUTFIT]
    return "\n".join([*lines, "", "PNG giữ đường dẫn cũ nên client nào cũng đọc được. ASTC chỉ được dùng khi `index/layers.json` có "
                      "khóa `textures`, PR này không đổi khóa đó. Biên nhận từng gói nằm trong artifact của lượt CI.", "",
                      "Refs TrdHuy/KiemTheMobile#361"])


def run(args):
    from texture_compress import verify

    if not args.dry_run:
        verify(os.environ.get("ASTCENC"))
    args.out.mkdir(parents=True, exist_ok=True)
    target = Target(args.work, args.url or f"https://github.com/{args.repo}.git", args.base)
    if args.dry_run:
        target.fetch(args.base)
        _, _, kept, todo = migrate(target, args)
        print(f"Sẽ chuyển {len(todo)} gói, {kept} gói đã xong từ trước. Chưa ghi gì.")
        return
    opened, branch, commit, (manifest, kept, todo) = deliver(
        target, args.repo, f"migrate/{args.group.lower().replace('/', '-')}-", args.run, lambda _: migrate(target, args),
        f"Chuyển {args.group} sang atlas xếp chặt và ASTC 4x4\n\nNguồn: {args.origin}\n", newer_art=False)
    if not commit:
        print("Không có gì mới so với", branch if opened else args.base)
        return
    text = summary(args, manifest, kept, todo, target.outfit)
    if opened:
        pull = opened[0]
        gh(f"repos/{args.repo}/issues/{pull['number']}/comments", "-X", "POST", body={"body": text})
    else:
        pull = json.loads(gh(f"repos/{args.repo}/pulls", "-X", "POST", body={
            "title": f"[sketch] Chuyển {args.group} sang atlas xếp chặt và ASTC", "head": branch, "base": args.base, "body": text}))
    print(f"{pull['html_url']}\n\n{text}")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    for name in ("groups", "run"):
        command = commands.add_parser(name)
        command.add_argument("group", help="nhóm, ví dụ Male/Armor. Lệnh groups nhận nhiều mẫu, ví dụ 'Male/* Rider'")
        command.add_argument("--repo", default="TrdHuy/KiemTheMobile.Client.Resources_001")
        command.add_argument("--url")
        command.add_argument("--base", default="godot")
        command.add_argument("--work", type=Path, required=True)
    command.add_argument("--sets", default="*", help="mẫu tên bộ, ví dụ 'armor0* armor12'")
    command.add_argument("--actions", default="*", help="mẫu tên action, ví dụ 'Ride*'")
    command.add_argument("--out", type=Path, required=True, help="thư mục trống cho gói, biên nhận và manifest")
    command.add_argument("--jobs", type=int, default=4)
    command.add_argument("--again", action="store_true", help="nén lại ASTC cả gói đã xong, dùng sau khi đổi profiles.json")
    command.add_argument("--dry-run", action="store_true", help="chỉ đọc, kiểm nguồn và đếm gói")
    command.add_argument("--origin", default="", help="link lượt CI")
    command.add_argument("--run", default="local")
    args = parser.parse_args(argv)
    if args.command == "run":
        return run(args)
    target = Target(args.work, args.url or f"https://github.com/{args.repo}.git", args.base)
    target.fetch(args.base)
    found = groups(target.tree, args.group)
    if not found:
        raise SystemExit(f"Không có nhóm nào khớp '{args.group}'. Đang có: {', '.join(groups(target.tree, '*'))}")
    print(json.dumps(found))


if __name__ == "__main__":
    main()
