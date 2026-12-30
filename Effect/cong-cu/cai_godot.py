"""Tải Godot đã ghim cho Linux, kiểm SHA-512 rồi in đường dẫn: python3 cai_godot.py <thư mục>"""
import hashlib
import io
from pathlib import Path
import sys
import urllib.request
from zipfile import ZipFile

BAN = "4.7.2-stable"
TEN = f"Godot_v{BAN}_linux.x86_64"
URL = f"https://github.com/godotengine/godot/releases/download/{BAN}/{TEN}.zip"
SHA512 = "9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65"

folder = Path(sys.argv[1])
dich = folder / TEN
if not dich.is_file():
    with urllib.request.urlopen(URL, timeout=300) as stream:
        data = stream.read()
    if hashlib.sha512(data).hexdigest() != SHA512:
        raise SystemExit(f"{URL} sai SHA-512")
    folder.mkdir(parents=True, exist_ok=True)
    with ZipFile(io.BytesIO(data)) as package:
        dich.write_bytes(package.read(TEN))
    dich.chmod(0o755)
print(dich.resolve())
