"""Xuất dữ liệu runtime cho mọi biến thể: $POC360/pkg/<biến thể>/<hướng>.json + atlas PNG.
Khung hình i: 0–9 FreeNormalStand, 10–17 DartThrow.
Ảnh (sprite): frames[i] = [[rank, atlas, x, y, w, h, dx, dy], …]. Lưới (mesh): frames[i] = [[x,y…],[u,v…],[chỉ số…]] đã xếp đúng thứ tự vẽ."""

import json, sys, shutil
from variants import *
from sheet import encode_size, best, pack

OUT = ROOT / "pkg"


def bleed(A):
    from scipy.ndimage import distance_transform_edt as edt

    a = np.asarray(A).copy()
    ix = edt(a[..., 3] == 0, return_distances=False, return_indices=True)
    a[..., :3] = a[..., :3][ix[0], ix[1]]
    return Image.fromarray(a)


def crop(im):
    b = Image.fromarray(im).getchannel("A").getbbox()
    b = b or (0, 0, 1, 1)
    return Image.fromarray(im).crop(b), b[0] - 160, b[1] - 100  # neo client: y+140−240


def place(ims):
    sz = [(i.width + 2, i.height + 2) for i in ims]
    W, H, pos = best(sz)
    A = Image.new("RGBA", (W, H))
    for i, x in enumerate(ims):
        A.paste(x, (pos[i][0] + 1, pos[i][1] + 1))
    return A, [(pos[i][0] + 1, pos[i][1] + 1) for i in range(len(ims))]


def build(d):
    D = [load(x) for x in SRC]
    fr = [(k, p) for k, (g, c) in enumerate(D) for p in range(g.n)]

    def out(name, frames, atl):
        o = OUT / name
        o.mkdir(parents=True, exist_ok=True)
        for i, a in enumerate(atl):
            a.save(o / f"{d}_{i}.png", compress_level=6)
        (o / f"{d}.json").write_text(json.dumps(dict(frames=frames), separators=(",", ":")))

    # S: đúng cách đóng gói của godot_export.encode: mỗi clip, mỗi nhóm một atlas ô đều
    G = [["BODY", "LEFTHAND", "RIGHTHAND"], ["HEAD"], ["WEPLEFT", "WEPRIGHT"]]
    F = [[] for _ in fr]
    AT = []
    for k, (g, c) in enumerate(D):
        for rs in G:
            rows = [(j, r, *crop(c.part(r, d, p))) for j, (q, p) in enumerate(fr) if q == k for r in rs]
            w = max(x[2].width for x in rows) + 2
            h = max(x[2].height for x in rows) + 2
            W, H = encode_size([x[2] for x in rows])
            n = W // w
            A = Image.new("RGBA", (W, H))
            for i, (j, r, im, dx, dy) in enumerate(rows):
                x, y = i % n * w + 1, i // n * h + 1
                A.paste(im, (x, y))
                F[j].append([c.order(d, fr[j][1]).index(r), len(AT), x, y, *im.size, dx, dy])
            AT.append(A)
    for f in F:
        f.sort()
    out("S", F, AT)
    # T: cùng ảnh, xếp chặt chung một atlas mỗi hướng
    rows = [(j, r, *crop(D[k][1].part(r, d, p))) for j, (k, p) in enumerate(fr) for r in PART]
    A, pos = place([x[2] for x in rows])
    F = [[] for _ in fr]
    for (j, r, im, dx, dy), (x, y) in zip(rows, pos):
        F[j].append([D[fr[j][0]][1].order(d, fr[j][1]).index(r), 0, x, y, *im.size, dx, dy])
    for f in F:
        f.sort()
    out("T", F, [A])
    # D: dùng lại ảnh bằng dịch nguyên pixel
    for nm in ("D-03",):
        use = []
        S = {}
        for r in PART:
            c, u = pick(V[nm], r, d)
            S[r] = u
            use += [(r, i) for i in c]
        im = {x: crop(D[fr[x[1]][0]][1].part(x[0], d, fr[x[1]][1])) for x in use}
        A, pos = place([im[x][0] for x in use])
        P_ = dict(zip(use, pos))
        F = []
        for j, (k, p) in enumerate(fr):
            f = []
            for q, r in enumerate(D[k][1].order(d, p)):
                i = S[r][j]
                z, dx, dy = im[r, i]
                s = SH[f"Sshift_{r}_{d}"][i, j]
                f.append([q, 0, *P_[r, i], *z.size, int(dx + s[1]), int(dy + s[0])])
            F.append(f)
        out("D", F, [A])
    for nm, v in (("A", "iA-1"), ("B", "iB-1"), ("C", "C-mesh-05")):
        kd = V[v]
        keys = {}
        S = {}
        for r in PART:
            c, u = pick(kd, r, d)
            S[r] = u
            for i in c:
                x = Key(*D[fr[i][0]], r, d, fr[i][1], src=kd.get("src", "zip"))
                if x.ok:
                    keys[r, i] = x
        ks = list(keys)
        cr = []
        for q in ks:
            im = keys[q].im.copy()
            a = im[..., 3:]
            im[..., :3] = np.where(a > 0, im[..., :3] / np.maximum(a, 1e-6), 0)
            cr.append(crop((im * 255).round().astype(np.uint8)))
        A, pos = place([x[0] for x in cr])
        A = bleed(A)
        F = []
        off = {q: np.array([p_[0] - (x[1] + 160), p_[1] - (x[2] + 100)]) for q, x, p_ in zip(ks, cr, pos)}
        for j, (k, p) in enumerate(fr):
            vs, uv, ix = [], [], []
            n = 0
            for r in D[k][1].order(d, p):
                q = (r, S[r][j])
                if q not in keys:
                    continue
                x = keys[q]
                if kd["mode"] == "mesh":
                    Vs, T, m = x.V, x.T, x.mesh(D[k][0], p)
                else:
                    ys, xs = np.nonzero(x.im[..., 3] > 0)
                    x0, x1, y0, y1 = xs.min() - 1, xs.max() + 2, ys.min() - 1, ys.max() + 2
                    save = x.V
                    Vs = np.array([[x0, y0], [x1, y0], [x0, y1], [x1, y1]], float)
                    T = np.array([[0, 1, 2], [1, 3, 2]])
                    x.V = Vs
                    m = x.rigid(D[k][0], p)
                    x.V = save
                vs.append(m - [160, 100])
                uv.append((Vs + off[q]) / [A.width, A.height])
                ix.append(T + n)
                n += len(Vs)
            F.append(
                [
                    np.concatenate(vs).round(3).ravel().tolist(),
                    np.concatenate(uv).round(6).ravel().tolist(),
                    np.concatenate(ix).ravel().tolist(),
                ]
            )
        out(nm, F, [A])
    return d


if __name__ == "__main__":
    with Pool(4) as q:
        print(q.map(build, range(8), chunksize=1))
    for v in sorted(OUT.iterdir()):
        px = sum(np.prod(Image.open(f).size) for f in v.glob("*.png"))
        print(
            v.name,
            "KiB RGBA %.0f" % (px * 4 / 1024),
            "PNG KiB %.0f" % (sum(f.stat().st_size for f in v.glob("*.png")) / 1024),
            "json KiB %.0f" % (sum(f.stat().st_size for f in v.glob("*.json")) / 1024),
        )
