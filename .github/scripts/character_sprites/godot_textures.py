"""Bật hoặc tắt ASTC cho client Godot: tạo PR chỉ đổi khóa "textures" trong index/layers.json của Client.Resources_001.

Trước khi bật, kiểm mọi gói PNG trong chỉ mục đều có gói ASTC và chỉ mục ASTC trỏ đúng tới nó. Thiếu một gói là dừng.
"""
import argparse
import json
from pathlib import Path

from godot_export import VARIANTS, Target, gh, table_bytes
from godot_migrate import push

NAME = "index/layers.json"
ON = {"astc4x4": 1}
PREFIX = "textures/astc-"


def missing(target):
    """Các gói PNG trong chỉ mục chưa có bản ASTC dùng được."""
    folder, suffix = VARIANTS["astc4x4"]
    names = [n for n in target.tree if n.startswith("index/layers-") and not n.endswith(suffix + ".json")]
    pair = {n: n.removesuffix(".json") + suffix + ".json" for n in names}
    target.load([*names, *pair.values()])
    count, bad = 0, []
    for name in names:
        astc = json.loads(target.read(pair[name]) or b"{}")
        for group, row in json.loads(target.read(name)).items():
            for direction, path in row.items():
                count += 1
                if folder + path not in target.tree or astc.get(group, {}).get(direction) != folder + path:
                    bad.append(path)
    return count, bad


def run(args):
    opened = [p for p in json.loads(gh(f"repos/{args.repo}/pulls?state=open&base={args.base}&per_page=100"))
              if p["head"]["ref"].startswith(PREFIX)]
    if opened:
        raise SystemExit(f"Đang có PR đổi khóa này: {opened[0]['html_url']}. Merge hoặc đóng PR đó rồi chạy lại.")
    target = Target(args.work, args.url or f"https://github.com/{args.repo}.git", args.base)
    target.fetch(args.base)
    target.load([NAME])
    table = json.loads(target.read(NAME))
    if table.get("textures") == (ON if args.state == "on" else None):
        print(f"ASTC đã {'bật' if args.state == 'on' else 'tắt'} trên nhánh {args.base}, không có gì để đổi.")
        return
    table.pop("textures", None)
    if args.state == "on":
        count, bad = missing(target)
        if bad or not count:
            raise SystemExit(f"{len(bad)} trên {count} gói chưa có bản ASTC, ví dụ {bad[:3]}. Chạy migrate-godot.yml trước.")
        table["textures"] = ON
        title = "[sketch] Bật ASTC cho nhân vật"
        text = (f"Thêm khóa `textures` vào `{NAME}`. Client hỗ trợ sẽ tải gói ASTC 4x4, máy không hỗ trợ và client cũ vẫn dùng PNG.\n\n"
                f"Đã kiểm {count} gói trong chỉ mục: gói nào cũng có bản ASTC. PR không đổi gói nào.\n\n"
                "Muốn tắt: chạy lại workflow với `off`, hoặc revert PR này rồi phát hành lại.")
    else:
        title = "[sketch] Tắt ASTC cho nhân vật"
        text = f"Bỏ khóa `textures` khỏi `{NAME}`. Client quay về gói PNG. PR không đổi gói nào."
    commit = target.commit({NAME: table_bytes(NAME, table)}, f"{title}\n\nNguồn: {args.origin}\n")
    branch = PREFIX + args.run
    push(target, f"{commit}:refs/heads/{branch}")
    pull = json.loads(gh(f"repos/{args.repo}/pulls", "-X", "POST", body={
        "title": title, "head": branch, "base": args.base,
        "body": f"{text}\n\nDo [CI của Sketch]({args.origin}) tạo.\n\nRefs TrdHuy/KiemTheMobile#361"}))
    print(f"{pull['html_url']}\n\n{text}")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("state", choices=("on", "off"))
    parser.add_argument("--repo", default="TrdHuy/KiemTheMobile.Client.Resources_001")
    parser.add_argument("--url")
    parser.add_argument("--base", default="godot")
    parser.add_argument("--work", type=Path, required=True, help="repo git tạm")
    parser.add_argument("--origin", default="", help="link lượt CI")
    parser.add_argument("--run", default="local")
    run(parser.parse_args(argv))


if __name__ == "__main__":
    main()
