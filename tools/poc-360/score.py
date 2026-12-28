"""Chấm ảnh Godot vẽ thật so với baseline S: IoU, SSIM, sai số màu, lệch tâm và lệch mép chân."""

import sys, json
from geo import *
from scipy.ndimage import gaussian_filter as G

Sd = ROOT / "shots"
bg = np.array([74, 79, 92.0])
VS = ["T", "D", "Tx", "Dx", "Dxm", "Txm", "A", "B", "C", "Cx"]
L = lambda v, f: np.asarray(Image.open(Sd / f"{v}_{f:02}.png").convert("RGB")).astype(float)


def ss(a, b, m):
    a, b = [x @ [0.299, 0.587, 0.114] / 255 for x in (a, b)]
    g = lambda x: G(x, 1.5)
    ma, mb = g(a), g(b)
    va, vb, co = g(a * a) - ma**2, g(b * b) - mb**2, g(a * b) - ma * mb
    return (((2 * ma * mb + 1e-4) * (2 * co + 9e-4)) / ((ma**2 + mb**2 + 1e-4) * (va + vb + 9e-4)))[m].mean()


R = {}
for v in VS:
    m = []
    for f in range(18):
        A, B = L("S", f), L(v, f)
        for d in range(8):
            s = np.s_[:, 10 + d * 140 : 150 + d * 140]
            a, b = A[s], B[s]
            ma, mb = [np.abs(x - bg).max(-1) > 10 for x in (a, b)]
            U = ma | mb
            ya, xa = np.nonzero(ma)
            yb, xb = np.nonzero(mb)
            m.append(
                [
                    (ma & mb).sum() / U.sum(),
                    ss(a, b, U),
                    np.abs(a - b).mean(-1)[U].mean(),
                    np.hypot(ya.mean() - yb.mean(), xa.mean() - xb.mean()),
                    abs(int(ya.max()) - int(yb.max())),
                ]
            )
    m = np.array(m).reshape(18, 8, 5)
    R[v] = {
        c: dict(
            iou=x[..., 0].mean(),
            iou_min=x[..., 0].min(),
            ssim=x[..., 1].mean(),
            ssim_min=x[..., 1].min(),
            mae=x[..., 2].mean(),
            tam_px=x[..., 3].mean(),
            tam_max=x[..., 3].max(),
            chan_max=x[..., 4].max(),
        )
        for c, x in (("FreeNormalStand", m[:10]), ("DartThrow", m[10:]))
    }
    np.save(ROOT / f"out/score-{v}.npy", m)
    for c in R[v]:
        print(f"{v:4}{c:16}", " ".join(f"{k} {z:.3f}" for k, z in R[v][c].items()))
json.dump(R, open(ROOT / "out/score.json", "w"), indent=1, default=float)
