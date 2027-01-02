"""Đưa bốn góc về cùng chiều cao và đường chân đất, không sửa nét vẽ.

python views.py <thư mục có front, back, left, right.png> <thư mục ra>
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from concept import SIZE, VIEWS, bounds, silhouette

OUT = 1440
FEET = 0.9  # đường chân đất, tính từ mép trên


def main(source, target):
    target.mkdir(parents=True, exist_ok=True)
    boxes = {v: bounds(silhouette(source / (v + ".png"))[1]) for v in VIEWS}
    # Góc nghiêng rộng nhất quyết định cỡ chung để không góc nào chạm mép.
    wide = max((b[2] - b[0]) / (b[3] - b[1]) for b in boxes.values())
    tall = min(0.82, 0.92 / wide) * OUT
    for view, (x0, y0, x1, y1) in boxes.items():
        image = Image.open(source / (view + ".png")).convert("RGBA")
        unit = image.width / SIZE
        k = tall / ((y1 - y0) * unit)
        image = image.resize((round(image.width * k), round(image.height * k)), Image.Resampling.LANCZOS)
        edge = np.asarray(image)[:16].reshape(-1, 4)
        sheet = Image.new("RGBA", (OUT, OUT), tuple(int(v) for v in np.median(edge, axis=0)))
        sheet.paste(image, (round(OUT / 2 - (x0 + x1) / 2 * unit * k), round(FEET * OUT - y1 * unit * k)))
        opaque = np.asarray(sheet)[..., 3].min() == 255
        sheet.convert("RGB" if opaque else "RGBA").save(target / (view + ".png"), optimize=True)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
