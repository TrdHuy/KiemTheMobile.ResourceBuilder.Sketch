"""Vùng bị part khác che trong ZIP: có alpha không, và sáng bằng bao nhiêu vùng nhìn thấy."""

from bake import *

for a in SRC:
    g, c = load(a)
    for r in PART:
        v, h, n, m = [], [], 0, 0
        for p in range(0, g.n, 2):
            for d in range(8):
                sc = g.screen(p, d)
                sel = np.isin(g.R, PART[r])
                i, _, _ = raster(sc, g.T, sel)
                al, _, _ = raster(sc, g.T, np.ones(len(g.T)))
                mine = i >= 0
                vis = mine & (al == i)
                im = c.part(r, d, p)
                A = im[..., 3] > 200
                L = im[..., :3].mean(-1)
                hid = mine & ~vis
                n += hid.sum()
                m += (hid & ~A).sum()
                v.append(L[vis & A])
                h.append(L[hid & A])
        v, h = np.concatenate(v), np.concatenate(h)
        print(
            f"{a:16}{r:10} sáng TB vùng thấy {v.mean():5.1f} | vùng bị che {h.mean():5.1f} | che mà gần đen (<12) {100 * (h < 12).mean():4.0f}% | thiếu alpha {100 * m / max(n, 1):4.1f}%"
        )
