"""Ma trận sai số khi dùng lại ảnh part chỉ bằng dịch chuyển nguyên pixel."""

import time
from multiprocessing import Pool
from bake import *

_C = []


def job(a):
    d, role = a
    if not _C:
        _C.extend(Sheets(ROOT / f"ci/{x}-8dir.zip") for x in SRC)
    fr = [(c, p) for c in _C for p in range(c.n)]
    n = len(fr)
    E = np.full((n, n), 9, np.float32)
    S = np.zeros((n, n, 2), np.int16)
    X = []
    for c, p in fr:
        im = c.part(role, d, p)
        o = owner(c, d, p)
        od = c.order(d, p)
        X.append(
            (
                pre(im)[12:160, 96:224],
                ~np.isin(o, [ROLES.index(r) for r in od[od.index(role) + 1 :]])[12:160, 96:224],
                max(1, (im[..., 3] > 127).sum()),
            )
        )
    for i in range(n):
        a = X[i][0]
        ya, xa = np.nonzero(a[..., 3] > 0.5)
        for j in range(n):
            t, v, ar = X[j]
            yt, xt = np.nonzero(t[..., 3] > 0.5)
            if not len(yt) or not len(ya):
                E[i, j] = 0 if not (len(yt) and v[yt, xt].any()) else 9
                continue
            cy, cx = round(yt.mean() - ya.mean()), round(xt.mean() - xa.mean())
            f = lambda y, x: (np.abs(np.roll(a, (y, x), (0, 1)) - t).mean(-1) * v).sum() / ar
            c = {(cy, cx): f(cy, cx)}
            q = (cy, cx)
            for _ in range(4):
                for y, x in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                    k = (q[0] + y, q[1] + x)
                    if k not in c:
                        c[k] = f(*k)
                b = min(c, key=c.get)
                if b == q:
                    break
                q = b
            E[i, j] = c[q]
            S[i, j] = q
    return a_key(d, role), E, S


a_key = lambda d, r: f"shift_{r}_{d}"
if __name__ == "__main__":
    t = time.time()
    with Pool(4) as q:
        R = q.map(job, [(d, r) for r in PART for d in range(8)], chunksize=1)
    np.savez(str(ROOT) + "/out/shift.npz", **{k: e for k, e, _ in R}, **{"S" + k: s for k, _, s in R})
    print("giây", round(time.time() - t))
    for need in (0.03, 0.04, 0.05, 0.07):
        from variants import greedy

        n = px = 0
        for k, e, _ in R:
            n += len(greedy(e, 99, need))
        print("ngưỡng", need, "số ảnh", n, "/ 864")
