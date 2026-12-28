"""Thử định dạng ảnh native bằng bộ dựng chỉ mục CDN của ktmcli."""
import argparse
import hashlib
import io
import json
import subprocess
import tempfile
from pathlib import Path
from zipfile import ZipFile

from PIL import Image, ImageDraw


def check(scripts, legacy_images, legacy_grid):
    with tempfile.TemporaryDirectory(prefix="ktm-362-") as temp:
        root = Path(temp)
        source, cdn = root / "tree", root / "cdn"
        native = source / "map/a3_trucgiang/images.zip"
        native.parent.mkdir(parents=True)
        with ZipFile(native, "w") as pack:
            for index in range(20):
                tile = Image.new("RGB", (2048, 2048), (20 + index * 10, 95, 50))
                ImageDraw.Draw(tile).rectangle((32, 64, 530, 330), fill="white")
                data = io.BytesIO()
                tile.save(data, "WEBP", lossless=True)
                pack.writestr(f"t{index + 1}.webp", data.getvalue())

        indexes = source / "index/map"
        indexes.mkdir(parents=True)
        # ID và bounds của fixture chỉ dùng để thử publish, chưa đăng ký trên QA.
        for key, code, image in [(5, "jiangjincun", legacy_images), (900005, "a3_trucgiang", native)]:
            folder = source / "map" / code
            folder.mkdir(exist_ok=True)
            if image != native:
                (folder / "images.zip").symlink_to(image)
            (folder / f"grid-{key}.zip").symlink_to(legacy_grid)
            doc = {
                "map": key, "bounds": [9700, 9700, 484, 339], "side": 512,
                "images": f"map/{code}/images.zip", "grid": f"map/{code}/grid-{key}.zip",
            }
            (indexes / f"{key}.json").write_text(json.dumps(doc))
        base = source / "base"
        base.mkdir()
        (base / "loading.bin").write_bytes(b"fixture")
        (base / "catalog.json").write_text(json.dumps({
            "loading": {"url": "loading.bin", "sha256": ""}, "packs": {},
        }))
        subprocess.run(["python3", str(scripts / "content_tree.py"), "publish", str(source), str(cdn)], check=True)
        for key, original in [(5, legacy_images), (900005, native)]:
            ref = json.loads((cdn / f"regions/{key}.json").read_text())["images"]
            actual = (cdn / ref["url"]).read_bytes()
            assert actual == original.read_bytes()
            assert len(actual) == ref["size"]
            assert hashlib.sha256(actual).hexdigest() == ref["sha256"]
        with ZipFile(native) as pack:
            for index in range(20):
                with Image.open(pack.open(f"t{index + 1}.webp")) as tile:
                    assert tile.size == (2048, 2048)
                    assert tile.getpixel((0, 0)) == (20 + index * 10, 95, 50)
                    assert tile.getpixel((40, 70)) == (255, 255, 255)
        print("PASS 20 native WebP, cả hai chỉ mục khớp SHA-256 và map 5 giữ nguyên byte ảnh")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scripts", type=Path)
    parser.add_argument("legacy_images", type=Path)
    parser.add_argument("legacy_grid", type=Path)
    args = parser.parse_args()
    check(args.scripts.resolve(), args.legacy_images.resolve(), args.legacy_grid.resolve())
