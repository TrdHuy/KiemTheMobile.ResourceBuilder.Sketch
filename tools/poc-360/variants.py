"""Dựng các phương án, chấm ảnh ghép, tính byte. variants.py → out/kq.json, out/<tên>.npy"""

import sys, json
from multiprocessing import Pool
from bake import *
import bake

N1 = 10
NT = 18
X0, Y0, X1, Y1 = 100, 20, 216, 152
O = np.array([X0, Y0])
E = dict(np.load(str(ROOT) + "/out/E.npz"))
EI = dict(np.load(str(ROOT) + "/out/Eiso.npz")) if os.path.exists(str(ROOT) + "/out/Eiso.npz") else {}
SH = dict(np.load(str(ROOT) + "/out/shift.npz"))


def ssim(a, b, m):
    from scipy.ndimage import gaussian_filter as G

    f = lambda x: x @ np.array([0.299, 0.587, 0.114])
    a, b = f(a), f(b)
    g = lambda x: G(x, 1.5)
    ma, mb = g(a), g(b)
    va, vb, co = g(a * a) - ma**2, g(b * b) - mb**2, g(a * b) - ma * mb
    return (((2 * ma * mb + 1e-4) * (2 * co + 9e-4)) / ((ma**2 + mb**2 + 1e-4) * (va + vb + 9e-4)))[m].mean()


def greedy(e, K, need=None):
    """Chọn dần ảnh nguồn làm giảm tổng sai số; e[i,j] = sai số khi lấy ảnh i dựng frame j."""
    c = []
    cur = np.full(e.shape[1], 9.0)
    while len(c) < K and (need is None or cur.max() > need):
        g = [np.minimum(cur, x).sum() for x in e]
        i = int(np.argmin(g))
        if i in c:
            break
        c.append(i)
        cur = np.minimum(cur, e[i])
    return c


def pick(kind, role, d):
    """Danh sách ảnh nguồn và ảnh dùng cho từng frame."""
    mode = kind["mode"]
    e = {"shift": SH}.get(mode, EI if kind.get("src") == "iso" else E)[f"{mode}_{role}_{d}"]
    e = np.where(np.isfinite(e), e, 9)
    c = greedy(e, kind.get("K", 99), kind.get("need"))
    return c, [c[int(np.argmin(e[c, j]))] for j in range(NT)]


V = {
    "A-rigid-1": dict(mode="rigid", K=1),
    "B-mesh-1": dict(mode="mesh", K=1),
    "A-rigid-2": dict(mode="rigid", K=2),
    "B-mesh-2": dict(mode="mesh", K=2),
    "C-mesh-10": dict(mode="mesh", need=0.10),
    "C-mesh-07": dict(mode="mesh", need=0.07),
    "C-mesh-05": dict(mode="mesh", need=0.05),
    "C-rigid-07": dict(mode="rigid", need=0.07),
    "C-rigid-05": dict(mode="rigid", need=0.05),
}
V.update(
    {
        "iA-1": dict(mode="rigid", K=1, src="iso"),
        "iB-1": dict(mode="mesh", K=1, src="iso"),
        "iB-2": dict(mode="mesh", K=2, src="iso"),
        "iB-3": dict(mode="mesh", K=3, src="iso"),
        "iC-10": dict(mode="mesh", need=0.10, src="iso"),
        "iC-07": dict(mode="mesh", need=0.07, src="iso"),
        "D-03": dict(mode="shift", need=0.03),
        "D-04": dict(mode="shift", need=0.04),
        "D-05": dict(mode="shift", need=0.05),
        "D-07": dict(mode="shift", need=0.07),
        "D-02": dict(mode="shift", need=0.02),
        "D-01": dict(mode="shift", need=0.01),
        "D-005": dict(mode="shift", need=0.005),
        "C-mesh-03": dict(mode="mesh", need=0.03),
        "C-mesh-02": dict(mode="mesh", need=0.02),
        "C-mesh-01": dict(mode="mesh", need=0.01),
    }
)
_D = []


def job(a):
    d, names = a
    if not _D:
        _D.extend(load(x) for x in SRC)
    bake._S.clear()
    bake._Z.clear()
    return [one(n, d, _D) for n in names]


def one(name, d, D):
    kind = V[name]
    fr = [(k, p) for k, (g, c) in enumerate(D) for p in range(g.n)]
    keys = {}
    out = []
    st = dict(img=0, px=0, vert=0, tri=0, motion=0)
    sel = {}
    for r in PART:
        c, u = pick(kind, r, d)
        sel[r] = u
        for i in c:
            k = keys[r, i] = Key(*D[fr[i][0]], r, d, fr[i][1], src=kind.get("src", "zip"))
            if not k.ok:
                continue
            ys, xs = np.nonzero(k.im[..., 3] > 0)
            st["img"] += 1
            st["px"] += (np.ptp(xs) + 3) * (np.ptp(ys) + 3)
            if kind["mode"] == "mesh":
                st["vert"] += len(k.V)
                st["tri"] += len(k.T)
                st["motion"] += len(k.V) * 4 * u.count(i)
            else:
                st["motion"] += 8 * u.count(i)
    m = []
    for j, (k, p) in enumerate(fr):
        g, c = D[k]
        im = {}
        for r in PART:
            key = keys[r, sel[r][j]]
            if key.ok:
                im[r] = warp(
                    (
                        key.V + SH[f"Sshift_{r}_{d}"][sel[r][j], j][::-1]
                        if kind["mode"] == "shift"
                        else getattr(key, kind["mode"])(g, p)
                    )
                    - O,
                    key.V,
                    key.T,
                    key.im,
                    X1 - X0,
                    Y1 - Y0,
                )
        o = np.zeros((Y1 - Y0, X1 - X0, 4), np.float32)
        t = o.copy()
        for r in c.order(d, p):
            if r in im:
                o = im[r] + o * (1 - im[r][..., 3:])
            x = pre(c.part(r, d, p))[Y0:Y1, X0:X1]
            t = x + t * (1 - x[..., 3:])
        A, B = o[..., 3] > 0.5, t[..., 3] > 0.5
        U = A | B
        bg = 0.3
        a_, b_ = [z[..., :3] + bg * (1 - z[..., 3:]) for z in (o, t)]
        m.append(
            [
                (A & B).sum() / U.sum(),
                ssim(a_, b_, U),
                np.abs(a_ - b_).mean(-1)[U].mean() * 255,
                (B & ~A).sum() / B.sum() * 100,
            ]
        )
        out.append(o.astype(np.float16))
    return name, d, m, np.array(out), st


if __name__ == "__main__":
    want = sys.argv[1:] or list(V)
    res = {}
    with Pool(3) as q:
        for name, d, m, o, st in (x for y in q.imap_unordered(job, [(d, want) for d in range(8)]) for x in y):
            res.setdefault(name, {})[d] = (m, o, st)
    kq = {}
    for n in want:
        r = res[n]
        m = np.array([r[d][0] for d in range(8)])
        st = {k: int(sum(r[d][2][k] for d in range(8))) for k in r[0][2]}
        np.save(f"{ROOT}/out/{n}.npy", np.array([r[d][1] for d in range(8)]).astype(np.float16))
        f = lambda x: [round(float(v), 3) for v in x.reshape(-1, 4).mean(0)]
        b = st["px"] * 4 + st["motion"] + st["vert"] * 8 + st["tri"] * 6
        kq[n] = dict(
            st,
            bytes_rgba=b,
            FNS=f(m[:, :N1]),
            Dart=f(m[:, N1:]),
            dart_iou_min=round(float(m[:, N1:, 0].min()), 3),
        )
        print(
            f"{n:11} ảnh {st['img']:4} | px {st['px']:7} | motion {st['motion']:6} đỉnh {st['vert']:5} | tổng {b / 1024:6.0f} KiB | FNS iou/ssim/mae/thiếu {kq[n]['FNS']} | Dart {kq[n]['Dart']} min {kq[n]['dart_iou_min']}"
        )
    json.dump(kq, open(str(ROOT) + "/out/kq.json", "w"), indent=1)
