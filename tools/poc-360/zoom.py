"""Phóng 4 lần từng ô để soi bằng mắt: hàng trên baseline, hàng giữa biến thể, hàng dưới độ lệch nhân 8.

zoom.py <biến thể> <thư mục ra>"""

import sys
from geo import *
from PIL import ImageDraw, ImageFont

v, O = sys.argv[1], Path(sys.argv[2])
F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 16)
L = lambda k, f: np.asarray(Image.open(ROOT / f"shots/{k}_{f:02}.png").convert("RGB")).astype(int)
A, B = [[L(k, f) for f in range(18)] for k in ("S", v)]
for c, fs in (("dung", range(10)), ("nem", range(10, 18))):
    for d in range(8):
        cut = lambda x: x[:, 10 + d * 140 : 150 + d * 140]
        m = np.any([np.abs(cut(x[f]) - [74, 79, 92]).max(-1) > 6 for x in (A, B) for f in fs], 0)
        y, x = np.nonzero(m)
        s = np.s_[y.min() - 1 : y.max() + 2, x.min() - 1 : x.max() + 2]
        half = [list(fs)[: len(fs) // 2], list(fs)[len(fs) // 2 :]]
        for h, part in enumerate(half):
            col = []
            for f in part:
                a, b = cut(A[f])[s], cut(B[f])[s]
                e = (np.abs(a - b) * 8).clip(0, 255)
                g = np.concatenate([a, b, e], 0).astype(np.uint8)
                col.append(np.pad(g, ((0, 0), (0, 1), (0, 0)), constant_values=255))
            g = Image.fromarray(np.concatenate(col, 1))
            g = g.resize((g.width * 4, g.height * 4), 0)
            w = ImageDraw.Draw(g)
            for i, f in enumerate(part):
                w.text((i * g.width // len(part) + 4, 2), f"{DIRS[d]} {c} {f - fs[0] + 1}", font=F, fill="white")
            g.save(O / f"{c}-{DIRS[d]}-{h + 1}.png")
            print(c, DIRS[d], h + 1, g.size)
