"""GIF so sánh đồng bộ frame, contact sheet có bản đồ lệch, và chuỗi chuyển clip / đổi hướng. Nguồn: ảnh Godot chụp."""

from geo import *
from PIL import ImageDraw, ImageFont

S = ROOT / "shots"
Q = ROOT / "qa"
F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
im = lambda v, f: Image.open(S / f"{v}_{f:02}.png").convert("RGB")
N = dict(
    S="Baseline: sprite sheet hiện tại",
    T="Atlas xếp chặt",
    Tx="Xếp chặt + ASTC",
    Dx="Xếp chặt + dùng lại ảnh + ASTC",
    A="A · rigid, 48 ảnh",
    B="B · mesh, 48 ảnh",
    C="C · mesh lai, 355 ảnh",
    Cx="C + ASTC",
)
CL = dict(FreeNormalStand=(range(10), 100), DartThrow=(range(10, 18), 120))
D8 = ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]


def head(d, y, t):
    d.rectangle((0, y, 340, y + 20), fill=(30, 33, 40))
    d.text((6, y + 1), t, font=F, fill=(255, 220, 140))


def save(fr, p, ms, loop=0):
    pal = fr[len(fr) // 2].quantize(255)
    q = [x.quantize(palette=pal, dither=0) for x in fr]
    q[0].save(p, save_all=True, append_images=q[1:], duration=ms, loop=loop, optimize=True)


for c, (fs, ms) in CL.items():
    for nm, vs in (("cutout", ["S", "A", "B", "C"]), ("toi-uu", ["S", "T", "Tx", "Dx"])):
        fr = []
        for f in fs:
            o = Image.new("RGB", (1130, 180 * len(vs)))
            d = ImageDraw.Draw(o)
            for i, v in enumerate(vs):
                o.paste(im(v, f), (0, 180 * i))
                head(d, 180 * i, N[v])
            d.text((980, 2), f"{c[:4]} {f - fs[0] + 1}/{len(fs)}", font=F, fill="white")
            fr.append(o)
        save(fr, Q / f"{c}-{nm}.gif", ms)
    for v in ("Tx", "Dx", "A", "B", "C"):
        o = Image.new("RGB", (1130 * 2, 150 * len(fs) + 24), (30, 33, 40))
        d = ImageDraw.Draw(o)
        d.text(
            (8, 3),
            f"{c} · {N[v]}   |   phải: đỏ = thiếu so với baseline, xanh = thừa, trắng = lệch màu",
            font=F,
            fill=(255, 220, 140),
        )
        bg = np.array([74, 79, 92])
        for i, f in enumerate(fs):
            a, b = [np.asarray(im(x, f)).astype(int)[25:175] for x in ("S", v)]
            ma, mb = [np.abs(x - bg).max(-1) > 10 for x in (a, b)]
            e = np.abs(a - b).mean(-1)
            m = np.repeat((e * 4).clip(0, 255)[..., None], 3, -1).astype(np.uint8)
            m[ma & ~mb] = (255, 60, 60)
            m[mb & ~ma] = (70, 150, 255)
            o.paste(Image.fromarray(b.astype(np.uint8)), (0, 24 + 150 * i))
            o.paste(Image.fromarray(m), (1130, 24 + 150 * i))
            d.text((4, 28 + 150 * i), str(i + 1), font=F, fill="white")
        o.save(Q / f"contact-{c}-{v}.png", optimize=True)
# chuyển clip và đổi hướng: đứng → ném → đứng, xoay S, SE, E
seq = (
    [(0, f) for f in range(5)]
    + [(0, f) for f in range(10, 18)]
    + [(0, 0), (0, 1), (0, 2)]
    + [(7, 3), (7, 4), (7, 5)]
    + [(6, f) for f in range(10, 18)]
    + [(6, 0), (6, 1), (6, 2)]
)
fr = []
for d_, f in seq:
    o = Image.new("RGB", (160 * 2 * 5, 360))
    d = ImageDraw.Draw(o)
    for i, v in enumerate(["S", "Tx", "A", "B", "C"]):
        o.paste(im(v, f).crop((d_ * 140, 0, d_ * 140 + 160, 180)).resize((320, 360), 1), (320 * i, 0))
        d.text((320 * i + 6, 4), N[v].split(":")[0][:30], font=F, fill=(255, 220, 140))
    fr.append(o)
save(fr, Q / "chuyen-clip-doi-huong.gif", 110)
# độ mượt: bước dịch tâm giữa hai frame liền kề, so với baseline
bg = np.array([74, 79, 92])


def cen(v, f, d):
    m = np.abs(np.asarray(im(v, f)).astype(int)[:, 10 + d * 140 : 150 + d * 140] - bg).max(-1) > 10
    y, x = np.nonzero(m)
    return np.array([x.mean(), y.mean()])


for c, (fs, _) in CL.items():
    P = {
        v: np.array([[cen(v, f, d) for f in fs] for d in range(8)]) for v in ("S", "Tx", "Dx", "A", "B", "C")
    }
    if c == "FreeNormalStand":
        P = {v: np.concatenate([p, p[:, :1]], 1) for v, p in P.items()}
    for v in P:
        s = np.diff(P[v], axis=1)
        b = np.diff(P["S"], axis=1)
        print(
            f"{c:16}{v:3} bước TB {np.linalg.norm(s, axis=-1).mean():.3f} px (gốc {np.linalg.norm(b, axis=-1).mean():.3f}) | lệch bước lớn nhất {np.linalg.norm(s - b, axis=-1).max():.2f} px"
        )
