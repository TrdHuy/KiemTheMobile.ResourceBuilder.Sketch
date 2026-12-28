"""Byte của sprite sheet A3: đóng gói hiện tại (encode của godot_export) và xếp chặt."""

import sys, io, json, hashlib
from geo import *


def rects(c, d):
    for p in range(c.n):
        for r in c.roles:
            im = Image.fromarray(c.part(r, d, p))
            b = im.getchannel("A").getbbox()
            yield p, r, (im.crop(b) if b else Image.new("RGBA", (1, 1))), (b or (0, 0, 1, 1))


def encode_size(rows):
    w = max(x.width for x in rows) + 2
    h = max(x.height for x in rows) + 2
    c = min(len(rows), max(1, 2048 // w))
    return c * w, (len(rows) + c - 1) // c * h


def pack(sz, W):
    """Skyline: trả chiều cao và tọa độ."""
    sky = [(0, 0, W)]
    pos = {}
    for i in sorted(range(len(sz)), key=lambda i: (-sz[i][1], -sz[i][0])):
        w, h = sz[i]
        best = None
        for k, (x, y, _) in enumerate(sky):
            if x + w > W:
                break
            top = max(s[1] for s in sky if s[0] < x + w and s[0] + s[2] > x)
            if best is None or (top + h, x) < best[:2]:
                best = (top + h, x, top)
        t, x, y = best
        pos[i] = (x, y)
        n = []
        for s in sky:
            a, b = s[0], s[0] + s[2]
            if a < x:
                n.append((a, s[1], min(b, x) - a))
            if b > x + w:
                n.append((max(a, x + w), s[1], b - max(a, x + w)))
        n.append((x, t, w))
        sky = sorted(n)
    return max(s[1] for s in sky), pos


def best(sz):
    a = sum(w * h for w, h in sz)
    r = None
    for W in range(max(w for w, _ in sz), int((a * 2.5) ** 0.5) + 64, 4):
        W4 = (W + 3) // 4 * 4
        h, p = pack(sz, W4)
        h = (h + 3) // 4 * 4
        if r is None or W4 * h < r[0] * r[1]:
            r = (W4, h, p)
    return r


if __name__ == "__main__":
    G = dict(armor=["BODY", "LEFTHAND", "RIGHTHAND"], helm=["HEAD"], hand=["WEPLEFT", "WEPRIGHT"])
    tot = [0, 0, 0, 0, 0]
    for a in SRC:
        c = load(a)[1]
        s = [0] * 5
        for d in range(8):
            R = list(rects(c, d))
            uniq = {}
            for g, rs in G.items():
                w, h = encode_size([x[2] for x in R if x[1] in rs])
                s[0] += w * h * 4
            sz = [(x[2].width + 2, x[2].height + 2) for x in R]
            W, H, _ = best(sz)
            s[1] += W * H * 4
            s[2] += W * H
            s[3] += sum(w * h * 4 for w, h in sz)
            s[4] += len({hashlib.md5(x[2].tobytes() + str(x[2].size).encode()).digest() for x in R})
        print(
            a,
            "hiện tại",
            s[0],
            "xếp chặt",
            s[1],
            "+ETC2/ASTC4x4",
            s[2],
            "tổng ô",
            s[3],
            "ảnh khác nhau",
            s[4],
            "/",
            c.n * 48,
        )
        tot = [x + y for x, y in zip(tot, s)]
    print(
        "CẢ HAI hiện tại %.0f KiB | xếp chặt %.0f KiB (-%.0f%%) | chặt+nén 8bpp %.0f KiB (-%.0f%%)"
        % (
            tot[0] / 1024,
            tot[1] / 1024,
            100 - 100 * tot[1] / tot[0],
            tot[2] / 1024,
            100 - 100 * tot[2] / tot[0],
        )
    )
