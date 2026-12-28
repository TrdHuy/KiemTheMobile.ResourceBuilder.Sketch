"""46 action thật của Armor00: S (đóng gói hiện tại) và T (xếp chặt) cho từng action, từng hướng. $POC360/pkg46/{S,T}/<action>_<hướng>[_i].png + json"""

import io, json
from zipfile import ZipFile
from geo import *
from sheet import encode_size, best
from multiprocessing import Pool

O = ROOT / "pkg46"
RS = ["BODY", "LEFTHAND", "RIGHTHAND", "HEAD", "WEPLEFT", "WEPRIGHT"]
G = [RS[:3], RS[3:4], RS[4:]]


def f(a):
    z = ZipFile(ROOT / f"ci46/{a}.zip")
    i = ZipFile(io.BytesIO(z.read([n for n in z.namelist() if n.endswith("8dir.zip")][0])))
    m = json.loads(i.read("manifest.json"))
    W0, H0 = m["canvas"]
    n = m["direction_stride"]
    im = {r: Image.open(io.BytesIO(i.read(m["sheets"][r]))).convert("RGBA") for r in RS}
    px = [0, 0]

    def cr(r, d, p):
        x = im[r].crop((p * W0, d * H0, (p + 1) * W0, (d + 1) * H0))
        b = x.getchannel("A").getbbox() or (0, 0, 1, 1)
        return x.crop(b), b[0] - 160, b[1] + 140 - H0

    for d in range(8):
        od = [m["cells"][d * n + p]["order"] for p in range(n)]
        rows = [(p, r, *cr(r, d, p)) for p in range(n) for r in RS]
        F = [[] for _ in range(n)]
        for k, rs in enumerate(G):
            q = [x for x in rows if x[1] in rs]
            w = max(x[2].width for x in q) + 2
            h = max(x[2].height for x in q) + 2
            W, H = encode_size([x[2] for x in q])
            A = Image.new("RGBA", (W, H))
            c = W // w
            for j, (p, r, t, dx, dy) in enumerate(q):
                x, y = j % c * w + 1, j // c * h + 1
                A.paste(t, (x, y))
                F[p].append([od[p].index(r), k, x, y, *t.size, dx, dy])
            A.save(O / f"S/{a}_{d}_{k}.png")
            px[0] += W * H
        (O / f"S/{a}_{d}.json").write_text(
            json.dumps(dict(frames=[sorted(x) for x in F]), separators=(",", ":"))
        )
        sz = [(x[2].width + 2, x[2].height + 2) for x in rows]
        W, H, pos = best(sz)
        A = Image.new("RGBA", (W, H))
        F = [[] for _ in range(n)]
        for j, (p, r, t, dx, dy) in enumerate(rows):
            x, y = pos[j][0] + 1, pos[j][1] + 1
            A.paste(t, (x, y))
            F[p].append([od[p].index(r), 0, x, y, *t.size, dx, dy])
        A.save(O / f"T/{a}_{d}_0.png")
        px[1] += W * H
        (O / f"T/{a}_{d}.json").write_text(
            json.dumps(dict(frames=[sorted(x) for x in F]), separators=(",", ":"))
        )
    return a, n, px


if __name__ == "__main__":
    for v in "ST":
        (O / v).mkdir(parents=True, exist_ok=True)
    A = (ROOT / "ci46/list").read_text().split()
    with Pool(5) as q:
        X = q.map(f, A, chunksize=1)
    (O / "actions.json").write_text(json.dumps([[a, n] for a, n, _ in X]))
    print(
        "S MiB RGBA %.1f" % (sum(x[2][0] for x in X) * 4 / 2**20),
        "T %.1f" % (sum(x[2][1] for x in X) * 4 / 2**20),
        "ASTC %.1f" % (sum(x[2][1] for x in X) / 2**20),
    )
