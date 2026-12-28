import sys, time
from multiprocessing import Pool
from bake import *
import bake

_D = []
ISO = len(sys.argv) > 1


def job(a):
    d, role = a
    D = _D or [_D.append(load(x)) for x in SRC] and _D
    fr = [(k, p) for k, (g, c) in enumerate(D) for p in range(g.n)]
    n = len(fr)
    E = {m: np.full((n, n), np.inf, np.float32) for m in ("mesh", "rigid")}
    bake._S.clear()
    bake._Z.clear()
    X0, Y0, X1, Y1 = 80, 0, 240, 200
    O = np.array([X0, Y0])
    tg = []
    for k, p in fr:
        c = D[k][1]
        o = owner(c, d, p)
        od = c.order(d, p)
        front = np.isin(o, [ROLES.index(r) for r in od[od.index(role) + 1 :]])
        tg.append(
            (
                pre(c.part(role, d, p))[Y0:Y1, X0:X1],
                ~front[Y0:Y1, X0:X1],
                max(1, (c.part(role, d, p)[..., 3] > 127).sum()),
            )
        )
    for i, (k, p) in enumerate(fr):
        key = Key(*D[k], role, d, p, src="iso" if ISO else "zip")
        for j, (k2, p2) in enumerate(fr):
            t, vis, area = tg[j]
            if not key.ok:
                if (t[..., 3][vis] > 0.5).sum() == 0:
                    for m in E:
                        E[m][i, j] = 0
                continue
            for mode in E:
                o = warp(getattr(key, mode)(D[k2][0], p2) - O, key.V, key.T, key.im, X1 - X0, Y1 - Y0)
                E[mode][i, j] = (np.abs(o - t).mean(-1) * vis).sum() / area
    return a, E


if __name__ == "__main__":
    t = time.time()
    J = [(d, r) for r in PART for d in range(8)]
    with Pool(4) as q:
        R = {(d, r, m): e for (d, r), E in q.imap_unordered(job, J) for m, e in E.items()}
    np.savez(
        str(ROOT) + "/out/Eiso.npz" if ISO else str(ROOT) + "/out/E.npz",
        **{f"{m}_{r}_{d}": e for (d, r, m), e in R.items()},
    )
    print("giây", round(time.time() - t))
    for r in PART:
        for m in ("rigid", "mesh"):
            e = np.stack([R[d, r, m] for d in range(8)])
            e = np.where(np.isfinite(e), e, 9)
            b = e[:, :10]
            f = lambda x: x[...].mean(-1).min(1).mean()
            print(
                f"{r:9} {m:5} | FNS→FNS {f(b[:, :, :10]):.3f}  Dart→Dart {f(e[:, 10:, 10:]):.3f}  FNS→Dart {f(b[:, :, 10:]):.3f}  1 ảnh cho cả hai {f(e):.3f}  2 ảnh {np.mean([min(np.minimum(x[i], x[j]).mean() for i in range(18) for j in range(i)) for x in e]):.3f}  4 kề nhau {np.mean([np.abs(np.diag(x, 1)).mean() for x in e]):.3f}"
            )
