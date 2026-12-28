"""Sai lệch còn lại của một biến thể so với baseline trên ảnh Godot: residue.py Tx → $POC360/out/residue-Tx.csv.

max/p99: lệch kênh màu lớn nhất và bách phân vị 99 (thang 0–255); tren24: số pixel lệch quá 24;
ngoai: số pixel nền của baseline bị đổi màu, ngoai_max: mức đổi lớn nhất; nhay_*: thay đổi giữa hai frame liền nhau."""

import csv, sys
from geo import *
from scipy.ndimage import uniform_filter

v = sys.argv[1]
BG = np.array([74, 79, 92])
L = lambda k: np.stack(
    [np.asarray(Image.open(ROOT / f"shots/{k}_{f:02}.png").convert("RGB")).astype(int) for f in range(18)]
)
A, B = L("S"), L(v)
rows = []
for f in range(18):
    for d in range(8):
        s = np.s_[f, :, 10 + d * 140 : 150 + d * 140]
        a, b = A[s], B[s]
        e = np.abs(a - b).max(-1)
        body = np.abs(a - BG).max(-1) > 0
        y, x = np.unravel_index(e.argmax(), e.shape)
        g = f + 1 if f not in (9, 17) else (0 if f == 9 else 10)
        t = np.s_[g, :, 10 + d * 140 : 150 + d * 140]
        m = body | (np.abs(A[t] - BG).max(-1) > 0)
        rows.append(
            dict(
                clip="FreeNormalStand" if f < 10 else "DartThrow",
                huong=DIRS[d],
                frame=f + 1 if f < 10 else f - 9,
                max=int(e.max()),
                tai_x=int(x),
                tai_y=int(y),
                p99=float(np.percentile(e[body], 99)),
                tren24=int((e > 24).sum()),
                pixel=int(body.sum()),
                ngoai=int((e[~body] > 0).sum()),
                ngoai_max=int(e[~body].max()),
                nhay_goc=round(float(np.abs(A[t] - a).mean(-1)[m].mean()), 3),
                nhay_ban=round(float(np.abs(B[t] - b).mean(-1)[m].mean()), 3),
                nhay_them_o4=round(float((uniform_filter(np.abs((B[t] - b) - (A[t] - a)).mean(-1).astype(float), 4)).max()), 1),
            )
        )
with open(ROOT / f"out/residue-{v}.csv", "w", newline="") as o:
    w = csv.DictWriter(o, list(rows[0]))
    w.writeheader()
    w.writerows(rows)
for c in ("FreeNormalStand", "DartThrow"):
    r = [x for x in rows if x["clip"] == c]
    g = lambda k: np.array([x[k] for x in r], float)
    print(c, len(r), "max", g("max").max(), "median max", np.median(g("max")), "p99 TB", g("p99").mean().round(1), "p99 max", g("p99").max(),
          "pixel>24", int(g("tren24").sum()), "/", int(g("pixel").sum()), "ngoài viền", g("ngoai").max(), g("ngoai_max").max(),
          "nháy gốc/bản", g("nhay_goc").mean().round(3), g("nhay_ban").mean().round(3), "nháy ô 4x4 lớn nhất", g("nhay_them_o4").max())
    for x in sorted(r, key=lambda x: -x["max"])[:6]:
        print("  ", x)
# Cận cảnh đầu và tay lúc đứng, phóng 5 lần, APNG để không lẫn sai màu do bảng 256 màu của GIF
from PIL import ImageDraw, ImageFont

F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
fr = []
for f in range(10):
    o = Image.new("RGB", (1130, 640), (30, 33, 40))
    g = ImageDraw.Draw(o)
    for r, (k, t) in enumerate(((A, "Baseline"), (B, "Xếp chặt + ASTC" if v == "Tx" else v))):
        g.text((6, 320 * r + 2), f"{t} · đứng, frame {f + 1}/10 · phóng 5 lần", font=F, fill=(255, 220, 140))
        for i, d in enumerate((0, 1, 6, 7)):
            c = k[f, 66:124, 10 + d * 140 + 42 : 10 + d * 140 + 98].astype(np.uint8)
            o.paste(Image.fromarray(c).resize((280, 290), 0), (i * 283, 320 * r + 24))
    fr.append(o)
fr[0].save(ROOT / f"qa/b3-can-canh-{v}.png", save_all=True, append_images=fr[1:], duration=100, loop=0)
