"""Upscale một master đã duyệt và xuất ảnh đối chiếu ở cùng tọa độ."""
import argparse
import hashlib
from pathlib import Path
from time import perf_counter

from PIL import Image, ImageDraw, ImageFont

TARGET = (10240, 8192)
CROPS = [
    ("Lối đi", (632, 925)),
    ("Mái nhà", (221, 350)),
    ("Rừng trúc", (812, 152)),
    ("Mặt nước", (1150, 318)),
    ("Bậc thềm", (292, 455)),
]


def fit_canvas(image):
    width, height = TARGET
    factor = min(width / image.width, height / image.height)
    scaled = image.resize(
        (round(image.width * factor), round(image.height * factor)),
        Image.Resampling.LANCZOS,
    )
    left = (width - scaled.width) // 2
    top = (height - scaled.height) // 2
    canvas = Image.new("RGB", TARGET)
    canvas.paste(scaled, (left, top))
    if left:
        canvas.paste(scaled.crop((0, 0, 1, scaled.height)).resize((left, scaled.height)), (0, top))
    right = width - left - scaled.width
    if right:
        canvas.paste(scaled.crop((scaled.width - 1, 0, scaled.width, scaled.height))
                     .resize((right, scaled.height)), (left + scaled.width, top))
    if top:
        canvas.paste(canvas.crop((0, top, width, top + 1)).resize((width, top)), (0, 0))
    bottom = height - top - scaled.height
    if bottom:
        edge = top + scaled.height
        canvas.paste(canvas.crop((0, edge - 1, width, edge)).resize((width, bottom)), (0, edge))
    return canvas, (left, top, scaled.width, scaled.height)


def super_resolve(master, model):
    import cv2
    import numpy as np

    cv2.setNumThreads(4)
    engine = cv2.dnn_superres.DnnSuperResImpl_create()
    engine.readModel(str(model))
    engine.setModel("fsrcnn", 4)
    bgr = cv2.cvtColor(np.asarray(master), cv2.COLOR_RGB2BGR)
    result = engine.upsample(bgr)
    return Image.fromarray(cv2.cvtColor(result, cv2.COLOR_BGR2RGB))


def save_comparison(master, lanczos, fsrcnn, bounds, destination):
    left, top, width, height = bounds
    font = ImageFont.truetype("DejaVuSans.ttf", 20)
    for zoom in (1, 2):
        panel_w, panel_h = 440, 240
        sheet = Image.new("RGB", (panel_w * 2 + 30, (panel_h + 34) * len(CROPS) + 10), "#172326")
        draw = ImageDraw.Draw(sheet)
        for row, (label, (x, y)) in enumerate(CROPS):
            cx = left + round(x * width / master.width)
            cy = top + round(y * height / master.height)
            half_w, half_h = panel_w // (zoom * 2), panel_h // (zoom * 2)
            box = (cx - half_w, cy - half_h, cx + half_w, cy + half_h)
            for column, (name, image) in enumerate((("Lanczos", lanczos), ("FSRCNN + Lanczos", fsrcnn))):
                sx, sy = 10 + column * (panel_w + 10), 5 + row * (panel_h + 34)
                draw.text((sx, sy), f"{label} · {name}", font=font, fill="white")
                patch = image.crop(box)
                if zoom == 2:
                    patch = patch.resize((panel_w, panel_h), Image.Resampling.BILINEAR)
                sheet.paste(patch, (sx, sy + 29))
        sheet.save(destination / f"upscale-{zoom}x.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("master", type=Path)
    parser.add_argument("model", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    master = Image.open(args.master).convert("RGB")
    start = perf_counter()
    baseline, bounds = fit_canvas(master)
    print(f"Lanczos: {perf_counter() - start:.2f}s, bounds={bounds}", flush=True)
    start = perf_counter()
    sr, sr_bounds = fit_canvas(super_resolve(master, args.model))
    if sr_bounds != bounds:
        raise ValueError(f"Hai ảnh không cùng canvas: {bounds} và {sr_bounds}")
    print(f"FSRCNN + Lanczos: {perf_counter() - start:.2f}s, bounds={sr_bounds}", flush=True)
    for name, image in (("lanczos", baseline), ("fsrcnn", sr)):
        path = args.out / f"master-{name}.png"
        image.save(path, compress_level=6)
        with path.open("rb") as stream:
            digest = hashlib.file_digest(stream, "sha256").hexdigest()
        print(f"{digest}  {path.name}  {image.width}×{image.height}  {path.stat().st_size} byte", flush=True)
    save_comparison(master, baseline, sr, bounds, args.out)


if __name__ == "__main__":
    main()
