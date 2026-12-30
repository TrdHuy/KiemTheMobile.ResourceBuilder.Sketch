"""Ghép lại bộ áo mặc định base/actors.zip khi PR đổi lớp nhân vật mà nó dùng.

Client vẽ nhân vật mặc armor00 và helm00 bằng tấm ghép sẵn trong actors.zip. Đổi các gói lớp mà không ghép lại thì
content_tree.py publish của ktmcli từ chối cả nhánh. Cách ghép do ktmcli sở hữu, nên ở đây chỉ chạy đúng script của
ktmcli tại một commit đã ghim, không chép lại thuật toán. ktmcli là repo công khai, không cần thêm token.
"""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

URL = "https://github.com/TrdHuy/ktmcli.git"
# Đổi commit này khi ktmcli đổi scripts/bundled_outfit.py, content_tree.py hoặc bảng ACTIONS trong inputs.py.
COMMIT = "79c39cb085f713b36dd51de8b6f8ce34d46c2006"
ACTORS = "base/actors.zip"
BUILT = (ACTORS, "base/catalog.json")
# Bản ASTC của actors.zip, xem godot_base.py.
ASTC_TABLE = "index/base.astc4x4.json"
ASTC = ("astc4x4/base/actors.zip", ASTC_TABLE)


def scripts():
    """Thư mục scripts/ của ktmcli ở commit đã ghim, chỉ tải một lần mỗi máy."""
    if os.environ.get("KTMCLI_SCRIPTS"):
        return Path(os.environ["KTMCLI_SCRIPTS"])
    folder = Path(tempfile.gettempdir()) / f"ktmcli-{COMMIT}"
    # Đọc ẩn danh: token của CI chỉ dành cho repo Resources.
    plain = ["-c", "credential.helper=", "-c", "credential.https://github.com.helper="]
    git = lambda *a: subprocess.run(["git", "-C", folder, *plain, *a], check=True, stdout=subprocess.DEVNULL)
    if not (folder / ".git").exists():
        folder.mkdir(exist_ok=True)
        git("init", "-q")
        git("remote", "add", "origin", URL)
        git("config", "remote.origin.promisor", "true")
        git("sparse-checkout", "set", "--no-cone", "/scripts/*.py")
    git("fetch", "-q", "--depth=1", "--no-tags", "--filter=blob:none", "origin", COMMIT)
    git("checkout", "-q", "--force", COMMIT)
    return folder / "scripts"


def python(folder, *args):
    done = subprocess.run([sys.executable, *args], cwd=folder, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if done.returncode:
        raise SystemExit(f"ktmcli {COMMIT[:12]}, {' '.join(map(str, args[:2]))}: {done.stderr.strip()[-600:]}")
    return done.stdout


def used():
    """Các gói lớp nhân vật mà bộ áo ghép sẵn dùng."""
    return json.loads(python(scripts(), "-c", "import json, bundled_outfit; print(json.dumps(bundled_outfit.used()))"))


def rebuild(target, touched, files):
    """Các file cần ghi thêm. touched là những đường dẫn PR đổi, files là nội dung mới của lượt này."""
    built = png(target, touched, files)
    return {**built, **astc(target, built)}


def astc(target, built):
    """Bản ASTC khi actors.zip vừa đổi, hoặc khi bản đang có lệch với actors.zip (PR mở từ trước khi có bước này)."""
    if ASTC_TABLE not in target.tree or not (built or os.environ.get("ASTCENC")):
        return {}
    target.load([ASTC_TABLE, "base/catalog.json"])
    table = json.loads(target.read(ASTC_TABLE))
    if not built:
        if json.loads(target.read("base/catalog.json"))["packs"]["actors"]["sha256"] == table.get("actors", {}).get("source"):
            return {}
        target.load([ACTORS])
    import godot_base  # cần numpy, Pillow; bước chọn action của CI chạy khi chưa cài
    data, table["actors"] = godot_base.item(ASTC[0], built.get(ACTORS) or target.read(ACTORS), os.environ.get("ASTCENC"))
    return {ASTC[0]: data, ASTC_TABLE: (json.dumps(table, indent=1) + "\n").encode()}


def png(target, touched, files):
    """base/actors.zip và catalog.json ghép lại, rỗng khi PR không đổi gói nào của bộ áo."""
    if ACTORS not in target.tree or not any(path.startswith("character/") for path in touched):
        return {}
    tool, layers = scripts(), used()
    if not touched & set(layers):
        return {}
    lost = [path for path in layers if path not in target.tree and path not in files]
    if lost:
        raise SystemExit(f"Nhánh đích thiếu {len(lost)} gói để ghép {ACTORS}, ví dụ {lost[0]}")
    # content_tree.py outfit tính lại mã băm của mọi file trong catalog.json nên cần đủ base/.
    needed = ["index/layers.json", *layers, *(path for path in target.tree if path.startswith("base/"))]
    target.load([path for path in needed if path not in files])
    with tempfile.TemporaryDirectory() as folder:
        for path in needed:
            place = Path(folder, path)
            place.parent.mkdir(parents=True, exist_ok=True)
            place.write_bytes(files[path] if path in files else target.read(path))
        python(tool, "content_tree.py", "outfit", folder)
        return {path: Path(folder, path).read_bytes() for path in BUILT}


def check(target):
    """Chạy content_tree.py publish của ktmcli trên cả cây của target, trả dòng kết quả.

    publish chỉ đọc nội dung của index/, base/ và gói bộ áo. Các gói khác nó chỉ băm, nên ở đây là file rỗng cùng tên,
    khỏi tải vài GB bản đồ, quái và âm thanh mà PR không đụng tới.
    """
    if ACTORS not in target.tree:
        return None
    real = {path for path in target.tree if path.startswith(("index/", "base/"))} | {*used()} & target.tree.keys()
    target.load(real)
    with tempfile.TemporaryDirectory() as folder:
        tree = Path(folder, "tree")
        for path in target.tree:
            place = tree / path
            place.parent.mkdir(parents=True, exist_ok=True)
            place.write_bytes(target.read(path) if path in real else b"")
        return python(scripts(), "content_tree.py", "publish", tree, Path(folder, "cdn")).strip()
