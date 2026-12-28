"""Bake chuyển động 2D cho một part: lưới trên ảnh nguồn → vị trí lưới ở frame đích."""

from geo import *
import geo
from scipy.spatial import cKDTree

PART = {r: [ROLES.index(r)] for r in ROLES if r != "HAIR"}
PART["HEAD"] = [3, 4]
CELL = {"BODY": 9, "LEFTHAND": 6, "RIGHTHAND": 6, "HEAD": 7, "WEPLEFT": 5, "WEPRIGHT": 5}


def pre(im):
    f = im.astype(np.float32) / 255
    f = f.copy()
    f[..., :3] *= f[..., 3:]
    return f


def warp(dst, src, T, im, w=WD, h=HT):
    o = np.empty((h, w, 4), np.float32)
    a = [np.ascontiguousarray(x, np.float32) for x in (dst, src)]
    im = np.ascontiguousarray(im, np.float32)
    T = np.ascontiguousarray(T, np.int32)
    geo._L.warp(P(a[0]), P(a[1]), P(T), len(T), P(im), im.shape[1], im.shape[0], P(o), w, h)
    return o


def grid(alpha, cell):
    """Lưới ô vuông phủ alpha, thừa 1 px. Trả đỉnh, tam giác."""
    ys, xs = np.nonzero(alpha)
    x0, x1, y0, y1 = xs.min() - 1, xs.max() + 2, ys.min() - 1, ys.max() + 2
    nx, ny = max(1, round((x1 - x0) / cell)), max(1, round((y1 - y0) / cell))
    gx, gy = np.linspace(x0, x1, nx + 1), np.linspace(y0, y1, ny + 1)
    V = np.stack(np.meshgrid(gx, gy), -1).reshape(-1, 2)
    T = []
    from scipy.ndimage import binary_dilation as dil

    m = dil(alpha, np.ones((3, 3)))
    for j in range(ny):
        for i in range(nx):
            if m[
                max(0, int(gy[j])) : int(np.ceil(gy[j + 1])), max(0, int(gx[i])) : int(np.ceil(gx[i + 1]))
            ].any():
                a = j * (nx + 1) + i
                b = a + 1
                c = a + nx + 1
                e = c + 1
                T += [[a, b, e], [a, e, c]] if (i + j) % 2 else [[a, b, c], [b, e, c]]
    T = np.array(T, np.int32)
    u, inv = np.unique(T, return_inverse=True)
    return V[u], inv.reshape(-1, 3).astype(np.int32)


def baryc(V, T, Q):
    """Tam giác và trọng số chứa mỗi điểm Q trên lưới nguồn."""
    a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
    D = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1])
    d = Q[:, None] - a[None]
    u = (d[..., 0] * (c - a)[:, 1] - (c - a)[:, 0] * d[..., 1]) / D
    v = ((b - a)[:, 0] * d[..., 1] - d[..., 0] * (b - a)[:, 1]) / D
    s = np.minimum(np.minimum(u, v), 1 - u - v)
    k = s.argmax(1)
    i = np.arange(len(Q))
    return T[k], np.c_[1 - u[i, k] - v[i, k], u[i, k], v[i, k]], s.max(1) > -1e-6


def iso(a, r, d, p):
    return np.asarray(Image.open(ROOT / f"iso/{a}_{r}_{d}_{p}.png").convert("RGBA"))


_S, _Z = {}, {}


def scr(g, p, d):
    k = (id(g), p, d)
    if k not in _S:
        _S[k] = g.screen(p, d)
    return _S[k]


def depth(g, role, p, d):
    k = (id(g), role, p, d)
    if k not in _Z:
        _Z[k] = raster(scr(g, p, d), g.T, np.isin(g.R, PART[role]), 2)[1]
    return _Z[k]


class Key:
    """Một ảnh nguồn của part ở (action, hướng, pose), kèm lưới và liên kết bề mặt."""

    def __init__(s, g, c, role, d, p, cell=None, src="zip"):
        s.role, s.d, s.p = role, d, p
        im = c.part(role, d, p) if src == "zip" else iso(c.m["client_action"], role, d, p)
        s.ok = (im[..., 3] > 8).any()
        if not s.ok:
            return
        s.im = pre(im)
        s.V, s.T = grid(im[..., 3] > 0, cell or CELL[role])
        sel = np.isin(g.R, PART[role])
        sc = g.screen(p, d)
        i, _, b = raster(sc, g.T, sel, 2)
        ys, xs = np.nonzero(i >= 0)
        if len(ys) == 0:
            s.ok = False
            return
        k = slice(None, None, max(1, len(ys) // 1500))
        ys, xs = ys[k], xs[k]
        s.tri = g.T[i[ys, xs]]
        q = b[ys, xs]
        s.bc = np.c_[1 - q.sum(1), q]
        s.Q = np.c_[xs + 0.5, ys + 0.5] / 2
        s.vt, s.w, ok = baryc(s.V, s.T, s.Q)
        s.w = s.w * ok[:, None]
        n = len(s.V)
        e = np.unique(np.sort(np.r_[s.T[:, [0, 1]], s.T[:, [1, 2]], s.T[:, [2, 0]]], 1), axis=0)
        L = np.zeros((n, n))
        for a, b_ in e:
            L[a, b_] = L[b_, a] = -1
        L[np.arange(n), np.arange(n)] = -L.sum(1)
        s.reg = L.T @ L
        B = np.zeros((len(s.Q), n))
        np.put_along_axis(B, s.vt, s.w, 1)
        s.B = B

    def track(s, g, p):
        """Vị trí 2D và độ sâu ở pose p của các điểm bề mặt đã nhìn thấy trong ảnh nguồn."""
        q = scr(g, p, s.d)[s.tri]
        return np.einsum("ni,nij->nj", s.bc, q)

    def mesh(s, g, p, lam=0.6):
        q = s.track(g, p)
        u = q[:, :2] - s.Q
        # điểm bị chính part che ở frame đích ít quan trọng hơn
        z = depth(g, s.role, p, s.d)
        y = np.clip((q[:, 1] * 2).astype(int), 0, 2 * HT - 1)
        x = np.clip((q[:, 0] * 2).astype(int), 0, 2 * WD - 1)
        w = np.where(q[:, 2] < z[y, x] + 0.03, 1, 0.08)
        M = (s.B * w[:, None]).T @ s.B + lam * s.reg + 1e-4 * np.eye(len(s.V))
        return s.V + np.linalg.solve(M, s.B.T @ (w[:, None] * u))

    def rigid(s, g, p, scale=True):
        q = s.track(g, p)[:, :2]
        a, b = s.Q.mean(0), q.mean(0)
        H = (s.Q - a).T @ (q - b)
        U, S, Vt = np.linalg.svd(H)
        D = np.diag([1, np.sign(np.linalg.det(U @ Vt))])
        R = U @ D @ Vt
        k = (S * np.diag(D)).sum() / ((s.Q - a) ** 2).sum() if scale else 1
        return (s.V - a) @ R * k + b


def comp(c, d, p, imgs):
    o = np.zeros((HT, WD, 4), np.float32)
    for r in c.order(d, p):
        if r in imgs:
            x = imgs[r]
            o = x + o * (1 - x[..., 3:])
    return o


def owner(c, d, p):
    o = np.full((HT, WD), -1)
    for k, r in enumerate(c.order(d, p)):
        o[c.part(r, d, p)[..., 3] > 127] = ROLES.index(r)
    return o
