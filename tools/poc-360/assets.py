"""Bảng byte asset (mục C1). Đọc $POC360/pkg, ghi $POC360/out/assets.csv và assets.json.

Lượt 1 ghi atlas của từng clip riêng vào $POC360/out/clip/; đổi chúng sang ASTC bằng convert.gd của ktmcli rồi chạy lại.
Mọi số là byte đếm từ file hoặc từ kích thước atlas, trừ cột uoc_tinh_*."""

import csv, gzip, io, json, sys, zipfile
from pkg import *

GR = [["BODY", "LEFTHAND", "RIGHTHAND"], ["HEAD"], ["WEPLEFT", "WEPRIGHT"]]
CLIP = {"FreeNormalStand": range(0, 10), "DartThrow": range(10, 18)}
ALONE = ROOT / "out/clip"
js = lambda x: json.dumps(x, separators=(",", ":")).encode()
gz = lambda b: len(gzip.compress(b, 9, mtime=0))


def png2(im):
    """PNG nén mức 2 như encode() của godot_export."""
    b = io.BytesIO()
    im.save(b, "PNG", compress_level=2)
    return b.getvalue()


def zipped(files, how):
    b = io.BytesIO()
    with zipfile.ZipFile(b, "w") as z:
        for n, x in files:
            z.writestr(zipfile.ZipInfo(n), x, compress_type=how, compresslevel=9)
    return len(b.getvalue())


def used(v, d, D, fr):
    """Ảnh nguồn mà từng frame của biến thể dùng: [{(part, ảnh)}] và ảnh đã cắt."""
    S = {}
    for r in PART:
        if v == "T":
            S[r] = list(range(len(fr)))
        else:
            S[r] = pick(V[{"D": "D-03", "A": "iA-1", "B": "iB-1", "C": "C-mesh-05"}[v]], r, d)[1]
    src = "iso" if v in "AB" else "zip"
    im = {}
    for r in PART:
        for i in set(S[r]):
            g, c = D[fr[i][0]]
            a = c.part(r, d, fr[i][1]) if src == "zip" else bake.iso(c.m["client_action"], r, d, fr[i][1])
            if v in "TD" or (a[..., 3] > 8).any():
                im[r, i] = crop(a)[0]
    return [{(r, S[r][j]) for r in PART if (r, S[r][j]) in im} for j in range(len(fr))], im


def measure(d):
    D = [load(x) for x in SRC]
    fr = [(k, p) for k, (g, c) in enumerate(D) for p in range(g.n)]
    out = []
    ALONE.mkdir(parents=True, exist_ok=True)
    for v in "STDABC":
        F = json.loads((OUT / v / f"{d}.json").read_text())["frames"]
        if v != "S":
            use, im = used(v, d, D, fr)
        for scope, js_ in {**CLIP, "ca_hai": range(18)}.items():
            f = [F[j] for j in js_]
            # atlas và số ảnh
            if v == "S":
                ids = [i for i in range(6) if scope == "ca_hai" or (i < 3) == (scope == "FreeNormalStand")]
                files = [OUT / v / f"{d}_{i}.png" for i in ids]
                n = sum(len(x) for x in f)
            else:
                ks = sorted(set().union(*[use[j] for j in js_]))
                n = len(ks)
                if scope == "ca_hai":
                    files = [OUT / v / f"{d}_0.png"]
                else:
                    files = [ALONE / f"{v}-{scope}-{d}.png"]
                    A, _ = place([im[k] for k in ks])
                    (bleed(A) if v in "ABC" else A).save(files[0], compress_level=6)
            pic = [Image.open(x).convert("RGBA") for x in files]
            size = [x.size for x in pic]
            mesh = v in "ABC"
            # metadata: sprite của S đóng như parts.json production, còn lại là JSON thử nghiệm
            if v == "S":
                meta = []
                for c_, rng in CLIP.items():
                    if scope not in ("ca_hai", c_):
                        continue
                    for g_ in range(3):
                        rows = []
                        for j in rng:
                            od = D[fr[j][0]][1].order(d, fr[j][1])
                            for q in F[j]:
                                if q[1] % 3 == g_:
                                    rows.append([j - rng[0] + d * len(rng), CODE[od[q[0]]], *q[2:]])
                        meta.append(json.dumps(sorted(rows, key=lambda r: r[:2])).encode())
            else:
                meta = [js(dict(frames=f))]
            if mesh:
                nv = [len(x[0]) // 2 for x in f]
                ni = [len(x[2]) for x in f]
                move, still = sum(len(js(x[0])) for x in f), sum(len(js(x[1])) + len(js(x[2])) for x in f)
                uv = {(x[1][i], x[1][i + 1]) for x in f for i in range(0, len(x[1]), 2)}
                tri = {
                    tuple((x[1][2 * i], x[1][2 * i + 1]) for i in x[2][k : k + 3])
                    for x in f
                    for k in range(0, len(x[2]), 3)
                }
                least = sum(nv) * 4 + len(uv) * 4 + len(tri) * 6
            else:
                nv = [4 * len(x) for x in f]
                ni = [6 * len(x) for x in f]
                move, still = sum(len(js([[r[0], *r[6:]] for r in x])) for x in f), 0
                least = sum(len(x) for x in f) * 14
            buf = sum(nv) * 16 + sum(ni) * 2
            names = [f"{i}.json" for i in range(len(meta))]
            for tail in ("", "x"):
                if tail:
                    raw = [x.with_suffix(".astc") for x in files]
                    if not all(x.exists() for x in raw):
                        continue
                    data = [x.read_bytes() for x in raw]
                    tex = sum(len(x) - 4 for x in data)
                    assert tex == sum((w + 3) // 4 * ((h + 3) // 4) * 16 for w, h in size), files
                else:
                    data = [png2(x) for x in pic]
                    tex = sum(w * h * 4 for w, h in size)
                pack_ = lambda how: (
                    sum(zipped([("clip.bin", a), ("parts.json", m)], how) for a, m in zip(data, meta))
                )
                row = dict(
                    bien_the=v + tail,
                    pham_vi=scope,
                    huong=DIRS[d],
                    anh_part=n,
                    atlas=len(files),
                    kich_thuoc=" ".join(f"{w}x{h}" for w, h in size),
                    tep_anh=sum(map(len, data)),
                    json_tho=sum(map(len, meta)),
                    json_gzip=sum(map(gz, meta)),
                    json_chuyen_dong=move,
                    json_uv_chi_so=still,
                    tai_ve_zip_store=pack_(zipfile.ZIP_STORED),
                    tai_ve_zip_deflate=pack_(zipfile.ZIP_DEFLATED),
                    texture=tex,
                    bo_dem_luoi=buf if mesh else 0,
                    uoc_tinh_nhi_phan=least,
                )
                row["bung_tong"] = tex + (buf if mesh else row["json_tho"])
                out.append(row)
                if v in "TD":  # cùng gói, vẽ bằng lưới dựng lúc nạp
                    out.append(dict(row, bien_the=v + tail + "m", bo_dem_luoi=buf, bung_tong=tex + buf))
    return out


CODE = {"HEAD": 0, "BODY": 5, "LEFTHAND": 6, "RIGHTHAND": 7, "WEPLEFT": 8, "WEPRIGHT": 9}

if __name__ == "__main__":
    with Pool(3) as q:
        R = sum(q.map(measure, range(8), chunksize=1), [])
    S = {}
    for r in R:
        t = S.setdefault((r["bien_the"], r["pham_vi"]), dict(bien_the=r["bien_the"], pham_vi=r["pham_vi"]))
        for k, x in r.items():
            if isinstance(x, int):
                t[k] = t.get(k, 0) + x
        t["kich_thuoc"] = t.get("kich_thuoc", "") + (" | " if t.get("kich_thuoc") else "") + r["kich_thuoc"]
    # S phải khớp từng byte với gói production khi có encode() của CI
    order = "S Sx T Tx Tm Txm D Dx Dm Dxm A Ax B Bx C Cx".split()
    T = sorted(S.values(), key=lambda t: (order.index(t["bien_the"]), list(CLIP).index(t["pham_vi"]) if t["pham_vi"] in CLIP else 9))
    for t in T:
        b = S["S", t["pham_vi"]]
        for k in ("texture", "bung_tong", "tai_ve_zip_store"):
            t["giam_" + k + "_pct"] = round(100 * (b[k] - t[k]) / b[k], 1)
        if t["pham_vi"] == "ca_hai" and (t["bien_the"], "DartThrow") in S:
            a, c = S[t["bien_the"], "FreeNormalStand"], S[t["bien_the"], "DartThrow"]
            t["anh_dung_chung"] = a["anh_part"] + c["anh_part"] - t["anh_part"]
    F = list(T[-1])
    for t in T:
        F += [k for k in t if k not in F]
    for name, rows, fields in (("assets", T, F), ("assets-theo-huong", R, list(R[0]))):
        with open(ROOT / f"out/{name}.csv", "w", newline="") as o:
            w = csv.DictWriter(o, fields)
            w.writeheader()
            w.writerows(rows)
    (ROOT / "out/assets.json").write_text(json.dumps(T, indent=1, ensure_ascii=False))
    for t in T:
        print(*[t.get(k, "-") for k in F if k != "kich_thuoc"], sep="\t")
