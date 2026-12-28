"""Đọc, ghi và kiểm gói nhân vật của client Godot.

Một gói là ZIP gồm hình, parts.json và từ version 1 có thêm texture.json. Mỗi hàng của parts.json là
[frame, part, x, y, rộng, cao, dx, dy], giống hệt định dạng client đang đọc (asset_loader.gd, hàm component).
"""
import hashlib
import io
import json
import struct
from typing import NamedTuple
from zipfile import ZIP_DEFLATED, ZIP_STORED, BadZipFile, ZipFile, ZipInfo

import numpy as np
from PIL import Image

from atlas_pack import Sprite

VERSION = 1
PNG, WEBP, ASTC = "clip.png", "clip.webp", "clip.astc"
PARTS = {0, 1, 5, 6, 7, 8, 9, 12, 13, 14, 16}  # mã layer client chấp nhận
MAX_ROWS = 2048  # giới hạn của client
ASTC_MAGIC = bytes.fromhex("13ABA15C")


class NewerVersion(ValueError):
    """Gói do công cụ mới hơn ghi, không được thay bằng định dạng cũ hơn."""


class Bundle(NamedTuple):
    texture: str  # tên file hình trong ZIP
    data: bytes  # byte của file hình
    size: tuple  # (rộng, cao)
    rows: list
    meta: dict  # texture.json, rỗng với gói cũ


def astc_size(data):
    """Kiểm header .astc chuẩn 16 byte và độ dài phần nén. Trả (rộng, cao)."""
    if len(data) < 16 or data[:4] != ASTC_MAGIC:
        raise ValueError("clip.astc không có header .astc chuẩn 16 byte")
    if data[4:7] != b"\4\4\1":
        raise ValueError(f"clip.astc dùng block {data[4]}x{data[5]}x{data[6]}, cần 4x4x1")
    width, height, depth = (int.from_bytes(data[i:i + 3], "little") for i in (7, 10, 13))
    if depth != 1 or not width or not height or width % 4 or height % 4:
        raise ValueError(f"clip.astc có kích thước {width}x{height}x{depth}, cạnh phải chia hết cho 4")
    if len(data) != 16 + width * height:
        raise ValueError(f"clip.astc dài {len(data)} byte, cần {16 + width * height}")
    return width, height


def check_rows(rows, size):
    if not isinstance(rows, list) or not 0 < len(rows) <= MAX_ROWS:
        raise ValueError(f"parts.json phải có từ 1 đến {MAX_ROWS} hàng")
    seen = set()
    for row in rows:
        if not isinstance(row, list) or len(row) != 8 or any(type(n) is not int for n in row):
            raise ValueError(f"Hàng không phải 8 số nguyên: {row}")
        frame, part, x, y, w, h, _, _ = row
        if frame < 0 or part not in PARTS:
            raise ValueError(f"Frame hoặc part không hợp lệ: {row}")
        if x < 0 or y < 0 or w <= 0 or h <= 0 or x + w > size[0] or y + h > size[1]:
            raise ValueError(f"Vùng ảnh nằm ngoài atlas {size[0]}x{size[1]}: {row}")
        if (frame, part) in seen:
            raise ValueError(f"Trùng frame {frame} part {part}")
        seen.add((frame, part))


def read(data):
    try:
        with ZipFile(io.BytesIO(data)) as package:
            files = {name: package.read(name) for name in package.namelist()}
    except BadZipFile as error:
        raise ValueError(f"ZIP hỏng: {error}") from None
    textures = files.keys() & {PNG, WEBP, ASTC}
    if len(textures) != 1 or "parts.json" not in files:
        raise ValueError(f"Gói cần đúng một hình clip và parts.json, đang có {sorted(files)}")
    texture = textures.pop()
    if texture == ASTC:
        size = astc_size(files[ASTC])
    else:
        with Image.open(io.BytesIO(files[texture])) as image:
            size = image.size
    rows = json.loads(files["parts.json"])
    check_rows(rows, size)
    meta = json.loads(files["texture.json"]) if "texture.json" in files else {}
    if isinstance(meta.get("version"), int) and meta["version"] > VERSION:
        raise NewerVersion(f"Gói có version {meta['version']}, công cụ này chỉ biết tới {VERSION}. Cập nhật công cụ rồi chạy lại")
    if meta or texture == ASTC:
        expected = {"version": VERSION, "width": size[0], "height": size[1], "mipmaps": 1}
        wrong = {k: meta.get(k) for k, v in expected.items() if meta.get(k) != v}
        if wrong:
            raise ValueError(f"texture.json lệch với hình: {wrong}, cần {expected}")
    return Bundle(texture, files[texture], size, rows, meta)


def decode(bundle):
    """Điểm ảnh RGBA của hình không mất dữ liệu."""
    if bundle.texture == ASTC:
        raise ValueError("Không lấy ASTC làm nguồn vì hình đã mất chi tiết")
    with Image.open(io.BytesIO(bundle.data)) as image:
        return np.asarray(image.convert("RGBA"))


def sprites(bundle):
    pixels = decode(bundle)
    return [Sprite(f, p, pixels[y:y + h, x:x + w], dx, dy) for f, p, x, y, w, h, dx, dy in bundle.rows]


def identity(pixels):
    """Mã băm của atlas trước khi nén, giống nhau ở mọi profile của cùng một gói."""
    return hashlib.sha256(struct.pack("<II", *pixels.shape[1::-1]) + pixels.tobytes()).hexdigest()


def write(texture, data, pixels, rows, profile):
    """Đóng gói với giờ và hệ điều hành cố định, nên cùng nội dung luôn ra cùng byte."""
    meta = {"version": VERSION, "profile": profile, "width": pixels.shape[1], "height": pixels.shape[0],
            "mipmaps": 1, "pixels": identity(pixels)}
    block = io.BytesIO()
    with ZipFile(block, "w") as package:
        for name, body in ((texture, data), ("parts.json", json.dumps(rows).encode()),
                           ("texture.json", json.dumps(meta).encode())):
            info = ZipInfo(name)
            info.create_system = 3
            # PNG đã nén sẵn. ASTC chưa nén nên deflate giảm được byte tải về.
            package.writestr(info, body, ZIP_STORED if texture != ASTC else ZIP_DEFLATED, 9)
    return block.getvalue()
