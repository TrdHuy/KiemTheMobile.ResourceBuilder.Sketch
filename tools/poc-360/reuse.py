"""Thêm dần action, chỉ thêm ảnh part khi không ảnh có sẵn nào (12 ảnh có tư thế xương gần nhất) đạt ngưỡng."""

import sys, json, time
from multiprocessing import Pool
from bake import *

CR = ROOT / "crop"
NM = (ROOT / "ci46/list").read_text().split()
DI = [0, 6]
BONE = dict(
    BODY=["Body", "Torso", "Chest", "UpperLeg.L", "UpperLeg.R", "LowerLeg.L", "LowerLeg.R"],
    HEAD=["Head"],
    LEFTHAND=["UpperArm.L", "LowerArm.L"],
    RIGHTHAND=["UpperArm.R", "LowerArm.R"],
    WEPLEFT=["Palm.L", "Index2.L"],
    WEPRIGHT=["Palm.R", "Index2.R"],
)
_B = []


class RG:
    """Lưới chung của model, cắt theo part, tư thế lấy từ action."""

    def __init__(s, a, role):
        if not _B:
            _B.append(Geo(SRC["FreeNormalStand"]))
        b = _B[0]
        z = np.load(path(a), allow_pickle=True)
        t = b.T[np.isin(b.R, PART[role])]
        u, i = np.unique(t, return_inverse=True)
        s.V, s.W, s.J = b.V[u], b.W[u], b.J[u]
        s.T = np.ascontiguousarray(i.reshape(-1, 3), np.int32)
        s.R = np.full(len(s.T), PART[role][0], np.uint8)
        s.A, s.names = z["A"], list(z["names"])
        s.M = z["M"]
        s.S = s.M @ np.linalg.inv(z["rest"])
        s.n = len(s.M)
        s._c = {}

    world, screen = Geo.world, Geo.screen


class Arr:
    def __init__(s, a, k, role):
        z = np.load(CR / f"{a}.npz")
        s.n = int(z["n"])
        s.k = k
        s.im = z[role][k]
        s.od = json.loads(str(z["order"]))[k]
        s.H = int(z["H"])
        s.front = np.zeros((s.n,) + s.im.shape[1:3], bool)
        for r in z.files:
            if r in PART and r != role:
                A = z[r][k][..., 3] > 127
                for p in range(s.n):
                    if s.od[p].index(r) > s.od[p].index(role):
                        s.front[p] |= A[p]

    def part(s, r, d, p):
        return s.im[p]


def job(x):
    role, k, ths = x
    d = DI[k]
    acts = [a for a in ORDER if ok(a)]
    G0 = {}
    fr = []
    T = []
    for a in acts:
        g = RG(a, role)
        c = Arr(a, k, role)
        if g.n != c.n:
            continue
        ix = [g.names.index(b) for b in BONE[role]]
        for p in range(g.n):
            fr.append((a, g, c, p, g.S[p][ix][:, :3, :3].ravel()))
            im = c.im[p]
            T.append((pre(im), ~c.front[p], max(1, (im[..., 3] > 127).sum())))
    F = np.array([f[4] for f in fr])
    res = {}
    for mode in ("shift", "mesh"):
        for th in ths:
            keys = []
            K = {}
            cur = []
            px = 0
            mot = 0
            last = None
            for j, (a, g, c, p, _) in enumerate(fr):
                if a != last:
                    if last:
                        cur.append((last, len(keys), px, j))
                    last = a
                    bake._S.clear()
                    bake._Z.clear()
                t, v, ar = T[j]
                hit = False
                if not ((t[..., 3] > 0.5) & v).any():
                    continue
                if keys:
                    for i in np.argsort(((F[keys] - F[j]) ** 2).sum(1))[:12]:
                        i = keys[i]
                        im = T[i][0]
                        if mode == "shift":
                            ya, xa = np.nonzero(im[..., 3] > 0.5)
                            yt, xt = np.nonzero(t[..., 3] > 0.5)
                            if not len(ya):
                                continue
                            q = (round(yt.mean() - ya.mean()), round(xt.mean() - xa.mean()))
                            y0, y1, x0, x1 = (
                                max(2, yt.min() - 6),
                                yt.max() + 7,
                                max(2, xt.min() - 6),
                                xt.max() + 7,
                            )

                            def e(y, x):
                                return (
                                    np.abs(
                                        np.roll(im, (q[0] + y, q[1] + x), (0, 1))[y0:y1, x0:x1]
                                        - t[y0:y1, x0:x1]
                                    ).mean(-1)
                                    * v[y0:y1, x0:x1]
                                ).sum() / ar

                            b = min(e(y, x) for y, x in ((0, 0), (0, 1), (1, 0), (0, -1), (-1, 0)))
                        else:
                            key = K[i]
                            b = 9
                            if key.ok:
                                yt, xt = np.nonzero(t[..., 3] > 0)
                                o = np.array([max(0, xt.min() - 8), max(0, yt.min() - 8)])
                                w, h = np.array([xt.max() + 8, yt.max() + 8]) - o
                                w = min(w, WD - o[0])
                                h = min(h, HT - o[1])
                                b = (
                                    np.abs(
                                        warp(key.mesh(g, p) - o, key.V, key.T, key.im, int(w), int(h))
                                        - t[o[1] : o[1] + h, o[0] : o[0] + w]
                                    ).mean(-1)
                                    * v[o[1] : o[1] + h, o[0] : o[0] + w]
                                ).sum() / ar
                        if b <= th:
                            hit = True
                            break
                if hit:
                    if mode == "mesh":
                        mot += 4 * len(key.V)
                else:
                    keys.append(j)
                    ys, xs = np.nonzero(t[..., 3] > 0)
                    px += int((np.ptp(xs) + 3) * (np.ptp(ys) + 3))
                    if mode == "mesh":
                        K[j] = Key(g, c, role, d, p)
            cur.append((last, len(keys), px, len(fr)))
            res[f"{mode}|{th}"] = (cur, mot)
    return (
        role,
        k,
        len(fr),
        sum(
            (np.ptp(np.nonzero(t[0][..., 3] > 0)[1]) + 3) * (np.ptp(np.nonzero(t[0][..., 3] > 0)[0]) + 3)
            for t in T
            if (t[0][..., 3] > 0).any()
        ),
        res,
    )


def path(a):
    return SRC.get(a, X / f"{a}.npz")


def ok(a):
    return a in NM and path(a).exists() and int(np.load(CR / f"{a}.npz")["H"]) == 240


ORDER = ["FreeNormalStand", "DartThrow"] + [a for a in NM if a not in ("FreeNormalStand", "DartThrow")]
import bake

if __name__ == "__main__":
    ths = [float(x) for x in sys.argv[1].split(",")]
    t = time.time()
    part = sys.argv[2].split(",") if len(sys.argv) > 2 else list(PART)
    with Pool(4) as q:
        R = q.map(job, [(r, k, ths) for r in part for k in (0, 1)], chunksize=1)
    json.dump(
        [(r, k, n, int(px), {m: v for m, v in e.items()}) for r, k, n, px, e in R],
        open(f"{ROOT}/out/reuse-{sys.argv[1]}-{'-'.join(part)}.json", "w"),
        default=int,
    )
    print("giây", round(time.time() - t))
    for r, k, n, px, e in R:
        print(
            r,
            "SE"[k],
            "frame",
            n,
            "px",
            px,
            {m: (v[0][-1][1], round(v[0][-1][2] / px, 2)) for m, v in e.items()},
        )
