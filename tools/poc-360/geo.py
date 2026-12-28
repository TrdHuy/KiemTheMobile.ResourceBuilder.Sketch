"""Hình học đã xuất từ Blender: skin theo pose, chiếu qua camera tám hướng, rasterize từng part."""

import ctypes, io, json, os
from pathlib import Path
from zipfile import ZipFile
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = Path(os.environ.get("POC360", HERE / "work")).expanduser()
ROLES = ["BODY", "LEFTHAND", "RIGHTHAND", "HEAD", "HAIR", "WEPLEFT", "WEPRIGHT"]
DIRS = ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]
WD, HT = 320, 240
_L = ctypes.CDLL(str(HERE / "raster.so"))
P = lambda a: a.ctypes.data_as(ctypes.c_void_p)


def raster(scr, T, sel, s=1):
    p = np.ascontiguousarray(scr * [s, s, 1], np.float32)
    w, h = WD * s, HT * s
    i = np.empty((h, w), np.int32)
    z = np.empty((h, w), np.float32)
    b = np.zeros((h, w, 2), np.float32)
    _L.raster(P(p), P(T), P(np.ascontiguousarray(sel, np.uint8)), len(T), w, h, P(i), P(z), P(b))
    return i, z, b


class Geo:
    def __init__(s, path):
        z = np.load(path, allow_pickle=True)
        s.V, s.W, s.J, s.T, s.R, s.A, s.M = [z[k] for k in "V W J T R A M".split()]
        s.T = np.ascontiguousarray(s.T, np.int32)
        s.S = s.M @ np.linalg.inv(z["rest"])
        s.n = len(s.M)
        s.ms = [int(x) for x in z["ms"]]
        s.loop = bool(z["loop"])
        s.names = list(z["names"])
        s._c = {}
        s.role_v = np.full(len(s.V), -1)  # part của từng đỉnh (các part không chung đỉnh)
        s.role_v[s.T.ravel()] = np.repeat(s.R, 3)

    def world(s, p):
        if p not in s._c:
            h = np.c_[s.V, np.ones(len(s.V), np.float32)]
            s._c[p] = sum(
                s.W[:, k, None] * np.einsum("nij,nj->ni", s.S[p][s.J[:, k]][:, :3], h) for k in range(4)
            ).astype(np.float32)
        return s._c[p]

    def screen(s, p, d, v=None):
        v = s.world(p) if v is None else v
        return s.A[d][0] + v @ s.A[d][1:]


class Sheets:
    """Ảnh part do CI render (ZIP 8dir)."""

    def __init__(s, path):
        z = ZipFile(path)
        s.m = json.loads(z.read("manifest.json"))
        s.n = s.m["direction_stride"]
        s.roles = s.m["roles"]
        s.im = {
            r: np.asarray(Image.open(io.BytesIO(z.read(s.m["sheets"][r]))).convert("RGBA")) for r in s.roles
        }

    def part(s, r, d, p):
        return s.im[r][d * HT : (d + 1) * HT, p * WD : (p + 1) * WD]

    def order(s, d, p):
        return s.m["cells"][d * s.n + p]["order"]


X = ROOT / "geometry"
SRC = {a: X / f"{a}.npz" for a in ("FreeNormalStand", "DartThrow")}


def load(a):
    return Geo(SRC[a]), Sheets(ROOT / f"ci/{a}-8dir.zip")
