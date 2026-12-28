"""Cắt ảnh part của mọi action, chỉ hai hướng S và E, để không nạp cả sheet 46 action vào RAM."""

import io, json, sys, numpy as np
from zipfile import ZipFile
from PIL import Image
from multiprocessing import Pool
from pathlib import Path
import os

R = Path(os.environ.get("POC360", Path(__file__).parent / "work")).expanduser()


def f(a):
    o = ZipFile(R / f"ci46/{a}.zip")
    i = ZipFile(io.BytesIO(o.read([n for n in o.namelist() if n.endswith("8dir.zip")][0])))
    m = json.loads(i.read("manifest.json"))
    W, H = m["canvas"]
    n = m["direction_stride"]
    im = {r: Image.open(io.BytesIO(i.read(m["sheets"][r]))).convert("RGBA") for r in m["roles"]}
    area = 0
    for r, x in im.items():
        for q in range(8 * n):
            b = x.crop((q % n * W, q // n * H, (q % n + 1) * W, (q // n + 1) * H)).getchannel("A").getbbox()
            area += (b[2] - b[0] + 2) * (b[3] - b[1] + 2) if b else 0
    np.savez(
        R / f"crop/{a}.npz",
        H=H,
        n=n,
        order=json.dumps([[m["cells"][d * n + p]["order"] for p in range(n)] for d in (0, 6)]),
        **{
            r: np.stack(
                [
                    [np.asarray(x.crop((p * W, d * H, (p + 1) * W, (d + 1) * H))) for p in range(n)]
                    for d in (0, 6)
                ]
            )
            for r, x in im.items()
        },
    )
    return a, H, n, area


if __name__ == "__main__":
    with Pool(4) as q:
        X = q.map(f, (R / "ci46/list").read_text().split())
    print("canvas khác 240:", [x[:2] for x in X if x[1] != 240])
    print(
        "frame/hướng",
        sum(x[2] for x in X),
        "ảnh part",
        sum(x[2] for x in X) * 48,
        "px chặt",
        sum(x[3] for x in X),
        "→ MiB RGBA %.1f" % (sum(x[3] for x in X) * 4 / 2**20),
    )
