"""Đăng hoặc cập nhật một comment của CI thú cưỡi trên PR.

python comment.py concept <thư mục kết quả>
python comment.py sprite <thư mục kết quả> --designer <checkout repo tổng> --person <ZIP các dáng người A3>
"""
import argparse
import json
import os
import sys
from pathlib import Path
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "character_sprites")]
from publish import api, attachment  # noqa: E402


def icon(ok):
    return "✅" if ok else "❌"


def table(rows):
    return ["| | Kiểm | Kết quả |", "|---|---|---|", *(f"| {icon(r['ok'])} | {r['check']} | {r['detail']} |" for r in rows)]


def concept(folder):
    lines, good = [], True
    for path in sorted(folder.glob("*/checks.json")):
        rows = json.loads(path.read_text())
        good &= all(r["ok"] for r in rows)
        lines += [f"### {path.parent.name}", *table(rows), ""]
        image = path.with_name("concept.png")
        if image.is_file():
            lines += [f"![Bốn góc]({attachment(path.parent.name + '-concept.png', image.read_bytes())})", ""]
    return lines, good


def sprite(folder, designer, person, expected, run):
    import compare

    lines, good = [], True
    for job in expected:
        horse, action = job["horse"], job["action"]
        home = folder / f"{horse}-{action}"
        rows = json.loads((home / "checks.json").read_text()) if (home / "checks.json").is_file() else []
        archive = home / f"{horse}-{action}-8dir.zip"
        ok = bool(rows) and all(r["ok"] for r in rows) and archive.is_file()
        good &= ok
        lines.append(f"### {icon(ok)} {horse} · {action}")
        if not rows:
            lines += [f"Chưa dựng xong. [Xem nhật ký]({run}).", ""]
            continue
        if archive.is_file():
            gif = home / "so.gif"
            with ZipFile(person) as bundle:
                rider = home / "nguoi.zip"
                rider.write_bytes(bundle.read(action + ".zip"))
            meta, frames = compare.save(archive, rider, designer, gif)
            lines.append(f"![{horse} {action}]({attachment(f'{horse}-{action}.gif', gif.read_bytes())})")
            poses = sorted({int(f.split("/")[1]) for r in rows for f in r.get("frames", [])})
            for pose in poses[:2]:
                still = home / f"loi-{pose}.png"
                frames[pose].save(still)
                lines.append(f"Khung {pose} bị lỗi:\n\n![Khung {pose}]({attachment(still.name, still.read_bytes())})")
        bad = [r for r in rows if not r["ok"]]
        lines += ["", *table(bad)] if bad else []
        lines += ["", f"<details><summary>{len(rows)} phép kiểm</summary>", "", *table(rows), "", "</details>", ""]
    return lines, good


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("kind", choices=["concept", "sprite"])
    p.add_argument("folder", type=Path)
    p.add_argument("--designer", type=Path)
    p.add_argument("--person", type=Path)
    args = p.parse_args()
    env = os.environ
    root, number, sha = f"repos/{env['GITHUB_REPOSITORY']}", env["PR_NUMBER"], env["PR_SHA"]
    run = f"https://github.com/{env['GITHUB_REPOSITORY']}/actions/runs/{env['GITHUB_RUN_ID']}"
    if args.kind == "concept":
        title, (lines, good) = "CI1 · Bốn góc concept", concept(args.folder)
    else:
        expected = json.loads(env["EXPECTED"])
        title = "CI2 · Sprite thú cưỡi"
        lines, good = sprite(args.folder, args.designer, args.person, expected, run)
        lines = ["Cột: hình gốc, A3, A3 có người Legacy, A3 có người A3 đã căn theo Legacy. "
                 f"[Tải ZIP sprite]({run}#artifacts).", "", *lines]
    marker = f"<!-- rider-ci:{args.kind} -->"
    text = "\n".join([marker, f"## [SPRITE-BUILD] {title}", f"Commit `{sha}` · [Nhật ký CI]({run})", "", *lines])
    # Đọc kho tài nguyên cần token dự án, còn comment phải do github-actions[bot] đứng tên.
    env["GH_TOKEN"] = env.get("COMMENT_TOKEN") or env["GH_TOKEN"]
    if api(f"{root}/pulls/{number}")["head"]["sha"] != sha:
        print("PR đã có commit mới, không đăng kết quả cũ")
        return 0
    pages = api(f"{root}/issues/{number}/comments?per_page=100", "--paginate", "--slurp")
    old = next((c for page in pages for c in page if c["user"]["login"] == "github-actions[bot]"
                and c["body"].startswith(marker)), None)
    path = f"{root}/issues/comments/{old['id']}" if old else f"{root}/issues/{number}/comments"
    print(api(path, "-X", "PATCH" if old else "POST", body={"body": text})["html_url"])
    return 0 if good else 1


if __name__ == "__main__":
    sys.exit(main())
