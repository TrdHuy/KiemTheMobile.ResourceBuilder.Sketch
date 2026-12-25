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
    # HAIR vắng khi tóc của model nằm trong HEAD. Thiếu lớp khác là lỗi.
    if set(LAYERS) - set(meta["roles"]) - {"HAIR"}:
        raise ValueError("ZIP thiếu lớp của Client")
    layers = [key for key in LAYERS if key in meta["roles"]]
    paths = [f"preview/{meta['client_action']}.gif", *(f"sprites/{key}.png" for key in ("combined", *layers))]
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


def main():
    env = os.environ
    repo = env["GITHUB_REPOSITORY"]
    root = f"repos/{repo}"
    pr = env["PR_NUMBER"]
    sha = env["PR_SHA"]
    run = f"https://github.com/{repo}/actions/runs/{env['GITHUB_RUN_ID']}"
    def current():
        p = api(f"{root}/pulls/{pr}")
        return (p["state"] == "open" and p["head"]["sha"] == sha
                and any(tag in p["title"].lower() for tag in ("[sprite-build]", "[sprite-ci]")))

    if not current():
        return
    kind = env.get("SPRITE_FORMAT", "bang")
    marker = MARKER if kind == "bang" else "<!-- sketch-sprite-build:yaml -->"
    lines = [marker, f"## [SPRITE-BUILD] Sprite · {kind.upper()}", f"Commit `{sha}` · [Nhật ký CI]({run})"]
    error = None
    folder = Path(env["SPRITES_DIR"])
    expected = json.loads(env.get("EXPECTED_ACTIONS", "[]"))
    multi = len(expected) > 1
    if multi:
        lines.append("Build nhiều action: mỗi action có GIF đối chiếu; tải ZIP riêng để xem đủ tám sheet.")
    found = set()
    if env.get("ARTIFACT_URL"):
        lines.append(f"[Tải artifact ZIP]({env['ARTIFACT_URL']}).")
    else:
        lines.append("GitHub Actions chưa lưu được artifact ZIP.")
    if env["BUILD_RESULT"] != "success":
        lines.append("**Build thất bại.** Bước lỗi: " + (env.get("FAILED_STEP") or "xem nhật ký CI"))
    if env.get("BUILD_MODE") == "benchmark":
        lines.append("Preview và GIF Legacy bên dưới dùng artifact **2 worker** (`bench-2`) làm mẫu cố định. "
                     "Mở liên kết artifact của lượt CI để tải ZIP riêng của từng cấu hình đã hoàn thành.")
        if env.get("BENCHMARK_REPORT"):
            from matrix_plan import benchmark_summary
            lines.append(benchmark_summary(json.loads(env["BENCHMARK_REPORT"])))
        else:
            lines.append(f"**Chưa tạo được báo cáo benchmark đầy đủ.** [Xem nhật ký CI]({run}).")
    for path in sorted(folder.glob("*/*.zip")):
        try:
            with ZipFile(path) as bundle:
                meta = json.loads(bundle.read("manifest.json"))
            action = meta["client_action"]
            asset = meta.get("asset_id", "armor00")
            key = action if asset == "armor00" else f"{asset}.{action}"
            if key != path.parent.name:
                raise ValueError("ZIP khác action đã chọn")
            found.add(key)
            lines.append(f"### {asset} · {action}")
            lines.append(f"A3 · {len(meta['frames'])} frame × {len(meta['directions'])} hướng · "
                         f"{len(meta['roles'])} lớp · ZIP SHA-256 `{hashlib.sha256(path.read_bytes()).hexdigest()}`.")
            if kind == "yaml":
                source = meta["provenance"]
                lines.append(f"Blend R1/R2 duyệt `{source['approved_blend_sha256']}`\n\n"
                             f"Rig tái dựng `{source['rigged_glb_sha256']}` · "
                             f"Blend CI render `{source['rebuilt_blend_sha256']}`.")
            adapted = folder / "legacy" / path.relative_to(folder)
            if adapted.is_file():
                checksum = hashlib.sha256(adapted.read_bytes()).hexdigest()
                lines.append(f"Legacy Adapter · ZIP SHA-256 `{checksum}`. "
                             f"[Hai artifact trong lượt chạy]({run}#artifacts).")
            report = path.parent / "legacy.json"
            legacy = json.loads(report.read_text()) if report.exists() else {}
            paired = legacy.get("status") == "ok"
            if paired:
                url = attachment(key + "-Legacy-A3.gif", (path.parent/"compare.gif").read_bytes())
                groups = legacy.get("equipment") or sorted({p["path"].split("/")[-2] for p in legacy["bundles"]})
                labels = ("Legacy gốc · A3 thuần · A3 đã áp adapter · Áo adapter ghép trang bị Legacy"
                          if legacy.get("adapter") else "Legacy bên trái · A3 bên phải")
                lines.append(f"**{labels}** · {legacy['frames']} frame Legacy, "
                             f"{len(meta['frames'])} frame A3 · {', '.join(groups)} · resource `{legacy['commit']}`."
                             f"\n\n![Legacy và A3 · {action}]({url})")
            else:
                ref = json.loads(Path(__file__).with_name("legacy.json").read_text())["resource_commit"]
                title = "Không tìm thấy Legacy đầy đủ" if legacy.get("status") == "missing" else "Lỗi đọc Legacy"
                detail = legacy.get("detail", f"[Xem bước Legacy trong nhật ký CI]({run}).")
                lines.append(f"**{title}** cho `{action}` tại `{ref}`. {detail}")
            for name, data in previews(path, meta):
                if (paired and name.endswith(".gif")) or (multi and not name.endswith(".gif")):
                    continue
                url = attachment(name, data)
                lines.append(f"**A3 · {Path(name).name}**\n\n![{Path(name).stem}]({url})")
        except Exception as exc:
            error = exc
            lines.append(f"**Đăng preview thất bại.** {exc}.")
    missing = sorted(set(expected) - found)
    if missing:
        lines.append("**Thiếu ZIP:** " + ", ".join(missing))
    if not current():
        return
    pages = api(f"{root}/issues/{pr}/comments?per_page=100", "--paginate", "--slurp")
    existing = next((c for page in pages for c in page if c["user"]["login"] == "github-actions[bot]" and
                     c["body"].startswith(marker)), None)
    endpoint = f"{root}/issues/comments/{existing['id']}" if existing else f"{root}/issues/{pr}/comments"
    comment = api(endpoint, "-X", "PATCH" if existing else "POST", body={"body": "\n\n".join(lines)})
    print(comment["html_url"])
    if error:
        raise error


if __name__ == "__main__":
    main()

