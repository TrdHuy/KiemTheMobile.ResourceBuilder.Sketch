"""Đăng và cập nhật một comment cho mỗi PR từ đúng ZIP của lần chạy hiện tại."""
import hashlib
import http.client
import io
import json
import os
from pathlib import Path
import re
import subprocess
from urllib.parse import urlencode
from zipfile import ZipFile

MARKER = "<!-- sketch-sprite-build:v1 -->"
LAYERS = ("HEAD", "HAIR", "BODY", "LEFTHAND", "RIGHTHAND", "WEPLEFT", "WEPRIGHT")


def api(path, *args, body=None):
    command = ["gh", "api", path, *args]
    if body is not None:
        command += ["--input", "-"]
    return json.loads(subprocess.check_output(command, input=json.dumps(body) if body is not None else None, text=True))


def attachment(name, data):
    # Cùng endpoint đính file như gh pr comment --attach. Trả URL để cập nhật đúng comment theo ID.
    query = urlencode({"name": Path(name).name, "content_type": "image/gif" if name.endswith(".gif") else "image/png",
                       "repository_id": os.environ["REPOSITORY_ID"]})
    conn = http.client.HTTPSConnection("uploads.github.com", timeout=90)
    try:
        conn.request("POST", "/user-attachments/assets?" + query, data, {
            "Authorization": "Bearer " + os.environ["ATTACH_TOKEN"], "User-Agent": "sketch-sprite-build",
            "Content-Type": "application/octet-stream", "Accept": "application/vnd.github+json"})
        response = conn.getresponse()
        if response.status not in (200, 201):
            raise RuntimeError(f"GitHub từ chối đính {name}: HTTP {response.status}")
        url = json.load(response)["url"]
        if not re.fullmatch(r"https://github\.com/user-attachments/assets/[a-zA-Z0-9-]+", url):
            raise ValueError("URL attachment GitHub không hợp lệ")
        return url
    finally:
        conn.close()


def previews(archive, meta):
    from PIL import Image
    paths = [f"preview/{meta['client_action']}.gif", *(f"sprites/{key}.png" for key in ("combined", *LAYERS))]
    from package import gif_delays
    delays = gif_delays(len(meta["frames"]), meta["cell_duration_ms"])
    size = tuple(max(c["rect"][axis] + c["rect"][axis+2] for c in meta["cells"]) for axis in (0,1))
    with ZipFile(archive) as package:
        for path in paths:
            entry = package.getinfo(path)
            if not 0 < entry.file_size <= 10 * 1024 * 1024:
                raise ValueError("Dung lượng preview không hợp lệ: " + path)
            data = package.read(entry)
            with Image.open(io.BytesIO(data)) as img:
                if path.endswith(".gif"):
                    if img.format != "GIF" or img.n_frames != len(delays):
                        raise ValueError("GIF sai số frame theo manifest")
                    for i in range(img.n_frames):
                        img.seek(i)
                        if img.info.get("duration") != delays[i]:
                            raise ValueError("GIF sai tốc độ")
                elif img.format != "PNG" or img.size != size:
                    raise ValueError("Sheet sai định dạng hoặc kích thước: " + path)
                img.load()
            yield path, data


def silhouette_lines(directory, action):
    from PIL import Image, ImageDraw
    result = json.loads((directory / "silhouette-gate.json").read_text())
    lines = [f"**QA silhouette · {result['status']}**"]
    if "detail" in result:
        return lines + [result["detail"]]
    flags = result["flagged"]
    lines.append(f"{result['total']} ô đã đo. {len(flags)} ô dưới ngưỡng, {result['pending']} ô chờ duyệt."
                 if result["thresholds"] else f"{result['total']} ô đã đo. Action chưa có ngưỡng hiệu chuẩn.")
    if not flags:
        return lines
    lines.append("Coverage ≥ 75%, IoU ≥ 55%. So trước khi làm tròn. Trắng là phần giao, cam chỉ có trên Legacy, xanh chỉ có trên A3.")
    # Gộp các ô theo trang để comment vẫn đọc được khi nhiều hướng cần kiểm.
    for start in range(0, len(flags), 12):
        rows = flags[start:start + 12]
        cols = min(3, len(rows))
        with Image.open(directory / "silhouette" / rows[0]["overlay"]) as sample:
            w, h = sample.size
        board = Image.new("RGB", (cols * w, ((len(rows) + cols - 1) // cols) * (h + 22)), "#202732")
        draw = ImageDraw.Draw(board)
        for i, row in enumerate(rows):
            x, y = i % cols * w, i // cols * (h + 22)
            draw.text((x+4, y+3), f"{row['key']}   coverage {row['coverage']:.3%}   IoU {row['iou']:.3%}", fill="white")
            with Image.open(directory / "silhouette" / row["overlay"]) as overlay:
                board.paste(overlay, (x, y+22))
        buf = io.BytesIO()
        board.save(buf, "PNG")
        url = attachment(f"{action}-overlay-{start//12 + 1}.png", buf.getvalue())
        lines.append(f"![Silhouette {action} · trang {start//12 + 1}]({url})")
    for row in flags:
        approval = row["approval"]
        if approval:
            lines.append(f"{row['key']} · [Đã duyệt]({approval['url']}) · {approval['reason']}")
    pending = " ".join(row["key"] for row in flags if not row["approval"])
    if pending:
        lines.append("Nếu chấp nhận khác biệt, người có quyền ghi gửi review **Approve** trên đúng commit, "
                     "liệt kê các ô chấp nhận và lý do thực tế theo mẫu bên dưới. Có thể chia theo lý do, "
                     "mỗi nhóm một dòng. Sau đó chạy lại job để cập nhật kết quả.")
        lines.append(f"```text\n[silhouette-ok] {action} {pending} | <lý do>\n```")
    return lines


def main():
    env = os.environ
    repo = env["GITHUB_REPOSITORY"]
    root = f"repos/{repo}"
    pr = env["PR_NUMBER"]
    sha = env["PR_SHA"]
    run = f"https://github.com/{repo}/actions/runs/{env['GITHUB_RUN_ID']}"
    def current():
        p = api(f"{root}/pulls/{pr}")
        return p["state"] == "open" and p["head"]["sha"] == sha and "[sprite-build]" in p["title"].lower()

    if not current():
        return
    lines = [MARKER, "## [SPRITE-BUILD] Armor00", f"Commit `{sha}` · [Nhật ký CI]({run})"]
    error = None
    folder = Path(env["SPRITES_DIR"])
    if env.get("ARTIFACT_URL"):
        lines.append(f"[Tải artifact ZIP]({env['ARTIFACT_URL']}).")
    else:
        lines.append("GitHub Actions chưa lưu được artifact ZIP.")
    if env["BUILD_RESULT"] != "success":
        lines.append("**Build thất bại.** Bước lỗi: " + (env.get("FAILED_STEP") or "xem nhật ký CI"))
    for path in sorted(folder.glob("*/*.zip")):
        try:
            with ZipFile(path) as bundle:
                meta = json.loads(bundle.read("manifest.json"))
            action = meta["client_action"]
            if action != path.parent.name:
                raise ValueError("ZIP khác action đã chọn")
            lines.append(f"### {action}")
            lines.append(f"A3 · {len(meta['frames'])} frame × {len(meta['directions'])} hướng · "
                         f"{len(meta['roles'])} lớp · ZIP SHA-256 `{hashlib.sha256(path.read_bytes()).hexdigest()}`.")
            if (path.parent / "silhouette-gate.json").exists():
                lines.extend(silhouette_lines(path.parent, action))
            else:
                lines.append("**QA silhouette chưa hoàn tất.** Xem bước kiểm tra trong nhật ký CI.")
            report = path.parent / "legacy.json"
            legacy = json.loads(report.read_text()) if report.exists() else {}
            paired = legacy.get("status") == "ok"
            if paired:
                url = attachment(action + "-Legacy-A3.gif", (path.parent/"compare.gif").read_bytes())
                groups = sorted({p["path"].split("/")[-2] for p in legacy["bundles"]})
                lines.append(f"**Legacy bên trái · A3 bên phải** · {legacy['frames']} frame Legacy, "
                             f"{len(meta['frames'])} frame A3 · {', '.join(groups)} · resource `{legacy['commit']}`."
                             f"\n\n![Legacy và A3 · {action}]({url})")
            else:
                ref = json.loads(Path(__file__).with_name("legacy.json").read_text())["resource_commit"]
                title = "Không tìm thấy Legacy đầy đủ" if legacy.get("status") == "missing" else "Lỗi đọc Legacy"
                detail = legacy.get("detail", f"[Xem bước Legacy trong nhật ký CI]({run}).")
                lines.append(f"**{title}** cho `{action}` tại `{ref}`. {detail}")
            for name, data in previews(path, meta):
                if paired and name.endswith(".gif"):
                    continue
                url = attachment(name, data)
                lines.append(f"**A3 · {Path(name).name}**\n\n![{Path(name).stem}]({url})")
        except Exception as exc:
            error = exc
            lines.append(f"**Đăng preview thất bại.** {exc}.")
    if not current():
        return
    pages = api(f"{root}/issues/{pr}/comments?per_page=100", "--paginate", "--slurp")
    existing = next((c for page in pages for c in page if c["user"]["login"] == "github-actions[bot]" and
                     c["body"].startswith(MARKER)), None)
    endpoint = f"{root}/issues/comments/{existing['id']}" if existing else f"{root}/issues/{pr}/comments"
    comment = api(endpoint, "-X", "PATCH" if existing else "POST", body={"body": "\n\n".join(lines)})
    print(comment["html_url"])
    if error:
        raise error


if __name__ == "__main__":
    main()
