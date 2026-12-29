"""Nén atlas sang ASTC 4x4 bằng astcenc đã ghim trong astcenc.json.

  python3 texture_compress.py install <thư mục>   tải astcenc, kiểm SHA-256 rồi in đường dẫn

Kết quả là file .astc chuẩn: header 16 byte, sau đó là các block 16 byte, một mức mip. Kênh màu lưu nguyên giá trị sRGB
và nén bằng profile LDR tuyến tính (-cl), vì renderer 2D của client đọc hình PNG và ASTC như nhau, không đổi hệ màu.
"""
import argparse
import hashlib
import io
import json
from pathlib import Path
import platform
import subprocess
import tempfile
import urllib.request
from zipfile import ZipFile

import numpy as np
from PIL import Image

from bundle import astc_size

PIN = json.loads(Path(__file__).with_name("astcenc.json").read_bytes())


def build():
    name = f"{platform.system()}-{platform.machine()}".lower()
    if name not in PIN["builds"]:
        raise SystemExit(f"astcenc.json chưa ghim bản cho {name}")
    return PIN["builds"][name]


def verify(path):
    """Dừng nếu file chạy không đúng bản đã ghim, vì bản khác có thể cho byte khác."""
    if not path or not Path(path).is_file():
        raise SystemExit("Chưa có astcenc. Chạy: python3 texture_compress.py install <thư mục>, rồi truyền --astcenc")
    if hashlib.sha256(Path(path).read_bytes()).hexdigest() != build()["binary_sha256"]:
        raise SystemExit(f"{path} không phải astcenc {PIN['version']} đã ghim")
    return str(Path(path).resolve())


def install(folder):
    pin = build()
    target = folder / pin["member"].rsplit("/", 1)[-1]
    if not target.is_file():
        with urllib.request.urlopen(pin["url"], timeout=120) as stream:
            data = stream.read()
        if hashlib.sha256(data).hexdigest() != pin["sha256"]:
            raise SystemExit(f"{pin['url']} sai SHA-256")
        folder.mkdir(parents=True, exist_ok=True)
        with ZipFile(io.BytesIO(data)) as package:
            target.write_bytes(package.read(pin["member"]))
        target.chmod(0o755)
    return verify(target)


def bleed(pixels, distance):
    """Lấy màu trung bình của các điểm cạnh bên cho vùng trong suốt, để viền không bị ngả đen khi lọc tuyến tính."""
    solid = pixels[..., 3] > 0
    color = np.where(solid[..., None], pixels[..., :3], 0).astype(np.uint32)
    for _ in range(distance):
        around, near = np.pad(color, ((1, 1), (1, 1), (0, 0))), np.pad(solid, 1)
        total, count = np.zeros_like(color), np.zeros(solid.shape, np.uint32)
        height, width = solid.shape
        for y, x in ((y, x) for y in range(3) for x in range(3) if (y, x) != (1, 1)):
            total += around[y:y + height, x:x + width]
            count += near[y:y + height, x:x + width]
        fresh = ~solid & (count > 0)
        color[fresh] = (total[fresh] + count[fresh, None] // 2) // count[fresh, None]
        solid = solid | fresh
    return np.dstack([color.astype(np.uint8), pixels[..., 3]])


def run(tool, *args):
    done = subprocess.run([tool, *map(str, args), "-silent"], capture_output=True, text=True)
    if done.returncode:
        raise ValueError(f"astcenc lỗi {done.returncode}: {(done.stderr or done.stdout).strip()}")


def compress(pixels, tool, settings):
    with tempfile.TemporaryDirectory() as folder:
        source, target = Path(folder, "in.png"), Path(folder, "out.astc")
        Image.fromarray(bleed(pixels, settings["bleed"])).save(source, compress_level=0)
        run(tool, "-cl", source, target, "4x4", *settings["astcenc"], "-j", 1)
        data = target.read_bytes()
    if astc_size(data) != pixels.shape[1::-1]:
        raise ValueError("astcenc trả sai kích thước hình")
    return data


def decompress(data, tool):
    with tempfile.TemporaryDirectory() as folder:
        source, target = Path(folder, "in.astc"), Path(folder, "out.png")
        source.write_bytes(data)
        run(tool, "-dl", source, target)
        with Image.open(target) as image:
            return np.asarray(image.convert("RGBA"))


def difference(before, after):
    """Sai số của hình nén. Màu được nhân alpha trước khi so, nên màu của điểm trong suốt không tính là lỗi."""
    a, b = before.astype(np.int64), after.astype(np.int64)
    shown = before[..., 3] > 0
    count = max(1, int(shown.sum()))
    # Trong suốt mà nén ra có alpha cũng là lỗi nhìn thấy, nên cộng lỗi trên cả hình.
    squared = float((((a[..., :3] * a[..., 3:] - b[..., :3] * b[..., 3:]) / 255) ** 2).sum()) / 3 / count
    solid, kept = a[..., 3] > 127, b[..., 3] > 127
    union = int((solid | kept).sum())
    return {"psnr": round(float(10 * np.log10(255 ** 2 / squared)), 2) if squared else None,
            "alpha_iou": round(int((solid & kept).sum()) / union, 5) if union else 1.0,
            "alpha_max": int(np.abs(a[..., 3] - b[..., 3]).max()),
            "leak_max": int(b[..., 3][~shown].max(initial=0))}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["install"])
    parser.add_argument("folder", type=Path)
    print(install(parser.parse_args().folder))
