"""Bản ASTC 4x4 của gói dựng sẵn base/actors.zip và base/outfit.zip.

Gói PNG giữ nguyên. Gói ASTC xếp chặt lại từng tấm: index.json chỉ đổi x, y của mỗi mảnh, <tên>.astc là hình,
texture.json ghi thông tin tấm. index/base.astc4x4.json ghi mã băm của gói PNG gốc; client thấy mã lệch thì dùng PNG.
"""
from concurrent.futures import ProcessPoolExecutor
import hashlib
import io
import json
from pathlib import Path
import sys
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

import numpy as np
from PIL import Image

TOOLS = Path(__file__).parents[3] / "tools/godot_atlas"
sys.path.insert(0, str(TOOLS))
import atlas_pack  # noqa: E402
import bundle  # noqa: E402
import convert_assets  # noqa: E402
import texture_compress  # noqa: E402


def cut(pixels, rect):
    x, y, width, height = rect
    return pixels[y:y + height, x:x + width]


def sheet(job):
    """(hình, clip, cấu hình, astcenc) của một tấm -> (clip mới, dữ liệu .astc, thông tin tấm)."""
    old, clip, config, astcenc = job
    rects = list(dict.fromkeys(tuple(row[:4]) for pose in clip["poses"] for row in pose))
    source = [atlas_pack.Sprite(i, 0, cut(old, rect), 0, 0) for i, rect in enumerate(rects)]
    atlas = {**config["atlas"], "align": "source"}
    pixels, rows = atlas_pack.pack(source, **atlas)
    convert_assets.check_pack(source, pixels, rows, atlas)
    place = {rect: row[2:4] for rect, row in zip(rects, rows)}
    poses = [[[*place[tuple(row[:4])], *row[2:]] for row in pose] for pose in clip["poses"]]
    for before, after in zip(clip["poses"], poses):
        for a, b in zip(before, after):
            if a[2:] != b[2:] or not np.array_equal(cut(old, a[:4]), cut(pixels, b[:4])):
                raise SystemExit("Gói dựng sẵn: mảnh hình sau khi xếp chặt khác bản gốc")
    data = texture_compress.compress(pixels, astcenc, config["astc4x4"])
    convert_assets.check_visible(source, texture_compress.decompress(data, astcenc), rows)
    info = {"version": bundle.VERSION, "profile": "astc4x4", "width": pixels.shape[1], "height": pixels.shape[0],
            "mipmaps": 1, "pixels": bundle.identity(pixels)}
    return {**clip, "poses": poses}, data, info


def convert(raw, astcenc):
    """Byte của gói PNG dựng sẵn -> byte của gói ASTC."""
    config = json.loads((TOOLS / "profiles.json").read_bytes())
    with ZipFile(io.BytesIO(raw)) as package:
        clips = json.loads(package.read("index.json"))
        images = {name: np.asarray(Image.open(io.BytesIO(package.read(name + ".png"))).convert("RGBA")) for name in clips}
    with ProcessPoolExecutor(4) as pool:
        done = dict(zip(clips, pool.map(sheet, [(images[name], clips[name], config, astcenc) for name in clips])))
    out = io.BytesIO()
    with ZipFile(out, "w") as package:
        def add(name, data):
            info = ZipInfo(name)  # giờ cố định để cùng đầu vào cho cùng byte
            info.create_system = 3
            package.writestr(info, data, ZIP_DEFLATED, 9)
        add("index.json", json.dumps({name: clip for name, (clip, _, _) in done.items()}, separators=(",", ":")))
        add("texture.json", json.dumps({name: info for name, (_, _, info) in done.items()}))
        for name, (_, data, _) in done.items():
            add(name + ".astc", data)
    return out.getvalue()


def item(path, raw, astcenc):
    """(byte gói ASTC, mục của gói đó trong index/base.astc4x4.json) cho gói PNG raw."""
    data = convert(raw, texture_compress.verify(astcenc))
    return data, {"source": hashlib.sha256(raw).hexdigest(), "item": path}
