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


def previews(archive):
    from PIL import Image
    paths = ["preview/FreeNormalStand.gif", *(f"sprites/{key}.png" for key in ("combined", *LAYERS))]
    with ZipFile(archive) as package:
        for path in paths:
            entry = package.getinfo(path)
            if not 0 < entry.file_size <= 10 * 1024 * 1024:
                raise ValueError("Dung lượng preview không hợp lệ: " + path)
            data = package.read(entry)
            with Image.open(io.BytesIO(data)) as img:
                if path.endswith(".gif"):
                    if img.format != "GIF" or img.n_frames != 10:
                        raise ValueError("GIF phải có 10 frame")
                    for i in range(img.n_frames):
                        img.seek(i)
                        if img.info.get("duration") != 100:
                            raise ValueError("GIF sai tốc độ")
                elif img.format != "PNG" or img.size != (3200, 1920):
                    raise ValueError("Sheet sai định dạng hoặc kích thước: " + path)
                img.load()
            yield path, data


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
    lines = [MARKER, "## [SPRITE-BUILD] Armor00 · FreeNormalStand", f"Commit `{sha}` · [Nhật ký CI]({run})"]
    error = None
    if env["BUILD_RESULT"] == "success":
        try:
            images = [(name, attachment(name, data)) for name, data in previews(Path(env["ZIP_PATH"]))]
            lines.append("**Render và QA thành công** · 10 frame × 8 hướng · 7 lớp · 560 sprite.")
            path = Path(env["ZIP_PATH"])
            lines.append(f"ZIP SHA-256 `{hashlib.sha256(path.read_bytes()).hexdigest()}`.")
            if env.get("ARTIFACT_URL"):
                lines.append(f"[Tải artifact ZIP]({env['ARTIFACT_URL']}).")
            else:
                lines.append("**GitHub Actions chưa lưu được ZIP.** Xem bước lưu artifact trong nhật ký CI.")
            for name, url in images:
                lines.extend([f"**{Path(name).name}**", f"![{Path(name).stem}]({url})"])
        except Exception as exc:
            error = exc
            lines.append(f"**Build thành công, đăng preview thất bại.** {exc}.")
    else:
        lines.append("**Build thất bại.** Bước lỗi: " + (env.get("FAILED_STEP") or "xem nhật ký CI"))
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
