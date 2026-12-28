"""Mục B3: chấm chuỗi đứng → ném → đứng và đổi hướng do scripts/poc_360/sequence.gd của ktmcli chụp.

sequence.py <thư mục chụp>: đọc timeline.json và ảnh, ghi $POC360/out/b3.json và GIF vào $POC360/qa."""

import json, sys
from geo import *
from PIL import ImageDraw, ImageFont

C = Path(sys.argv[1])
F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
BG = np.array([74, 79, 92])
VS = ["S", "T", "Tx"]
t = json.loads((C / "timeline.json").read_text())
R = {}

# 1. Điểm gắn part: khung cắt và vị trí của 864 part phải trùng giữa S và T (Tx dùng cùng bảng với T)
n = bad = px = 0
for d in range(8):
    s, q = [json.loads((ROOT / f"pkg/{v}/{d}.json").read_text())["frames"] for v in "ST"]
    a = [np.asarray(Image.open(ROOT / f"pkg/S/{d}_{i}.png").convert("RGBA")) for i in range(6)]
    b = np.asarray(Image.open(ROOT / f"pkg/T/{d}_0.png").convert("RGBA"))
    for f, g in zip(s, q):
        for u, v in zip(f, g):
            n += 1
            bad += u[0] != v[0] or u[4:] != v[4:]
            cut = lambda A, r: A[r[3] : r[3] + r[5], r[2] : r[2] + r[4]]
            px += not np.array_equal(cut(a[u[1]], u), cut(b, v))
R["part"] = dict(so_part=n, lech_vi_tri_hoac_thu_tu=int(bad), lech_pixel=int(px))

# 2. Từng lần đổi frame: so ba hàng, và so hàng S với ảnh tĩnh của đúng frame phải hiện
im = [np.asarray(Image.open(C / f"{i:03}.png").convert("RGB")).astype(int) for i in range(len(t["shots"]))]
still = lambda f: np.asarray(Image.open(ROOT / f"shots/S_{f:02}.png").convert("RGB")).astype(int)
rows = []
for i, (sec, what, turn, frame) in enumerate(t["shots"]):
    ref = still(frame)
    for d in range(8):
        cell = [im[i][180 * v : 180 * v + 180, 10 + d * 140 : 150 + d * 140] for v in range(3)]
        e = (d + turn) % 8
        dung = bool(np.array_equal(cell[0], ref[:, 10 + e * 140 : 150 + e * 140]))
        m = [np.abs(x - BG).max(-1) > 10 for x in cell]
        pt = [np.argwhere(x) for x in m]
        for v in (1, 2):
            rows.append(
                dict(
                    anh=i, giay=sec, viec=what, huong=DIRS[e], frame=frame, ban=VS[v], dung_frame=dung,
                    lech_max=int(np.abs(cell[0] - cell[v]).max()),
                    iou=float((m[0] & m[v]).sum() / (m[0] | m[v]).sum()),
                    tam=float(np.hypot(*(pt[0].mean(0) - pt[v].mean(0)))),
                    chan=int(pt[v][:, 0].max() - pt[0][:, 0].max()),
                    trai=int(pt[v][:, 1].min() - pt[0][:, 1].min()),
                    phai=int(pt[v][:, 1].max() - pt[0][:, 1].max()),
                )
            )
# 3. Nhịp: thời lượng hiện của từng frame, và thời điểm cú ném bắt đầu/kết thúc
S = t["shots"]
hold = [(b[0] - a[0], a[1], a[3]) for a, b in zip(S, S[1:])]
R["nhip"] = dict(
    dung_ms=[round(1000 * h[0], 1) for h in hold if h[1] == "idle"],
    nem_ms=[round(1000 * h[0], 1) for h in hold if h[1] == "throw"],
)
seq = []
for s in S:
    if not seq or seq[-1][0] != s[1]:
        seq.append([s[1], s[0], []])
    seq[-1][2].append(s[3])
R["doan"] = [dict(viec=a, bat_dau=b, frame=c) for a, b, c in seq]
for v in ("T", "Tx"):
    r = [x for x in rows if x["ban"] == v]
    R[v] = dict(
        o=len(r),
        giong_tung_pixel=sum(x["lech_max"] == 0 for x in r),
        s_dung_frame=sum(x["dung_frame"] for x in r),
        iou_min=min(x["iou"] for x in r),
        tam_max=max(x["tam"] for x in r),
        chan_lech=sorted({(x["huong"], x["viec"], x["frame"], x["chan"]) for x in r if x["chan"]}),
        mep_ngang_lech_max=max(max(abs(x["trai"]), abs(x["phai"])) for x in r),
    )
# bước dịch tâm giữa hai ảnh liền nhau: giật thêm so với S
P = np.array([[[np.argwhere(np.abs(x[180 * v : 180 * v + 180, 10 + d * 140 : 150 + d * 140] - BG).max(-1) > 10).mean(0)
      for d in range(8)] for v in range(3)] for x in im])
D = np.diff(P, axis=0)
for v in (1, 2):
    e = np.linalg.norm(D[:, v] - D[:, 0], axis=-1)
    i, d = np.unravel_index(e.argmax(), e.shape)
    R[VS[v]]["giat_them_max_px"] = float(e.max())
    R[VS[v]]["giat_them_o"] = [S[i], S[i + 1], int(d)]
    turn = [k for k in range(len(S) - 1) if S[k][1:3] != S[k + 1][1:3]]
    R[VS[v]]["giat_them_tai_diem_chuyen_px"] = float(e[turn].max())
    loop = [k for k in range(len(S) - 1) if S[k][3] == 9 and S[k + 1][3] == 0 and S[k][2] == S[k + 1][2]]
    R[VS[v]]["giat_them_vong_09_00_px"] = float(e[loop].max())
    R["vong_09_00_buoc_S_px"] = float(np.linalg.norm(D[loop, 0], axis=-1).max())
(ROOT / "out/b3.json").write_text(json.dumps(R, indent=1, ensure_ascii=False))
print(json.dumps(R, indent=1, ensure_ascii=False))

# 4. GIF: hàng S, T, Tx, và lệch S–Tx nhân 8; thời lượng từng khung lấy từ lúc chạy
N = ["Baseline", "Atlas xếp chặt", "Xếp chặt + ASTC", "Lệch baseline và ASTC, nhân 8"]
fr = []
for i, x in enumerate(im):
    o = Image.new("RGB", (1130, 720), (0, 0, 0))
    o.paste(Image.fromarray(x.astype(np.uint8)), (0, 0))
    e = np.abs(x[:180] - x[360:540]) * 8
    o.paste(Image.fromarray(e.clip(0, 255).astype(np.uint8)), (0, 540))
    g = ImageDraw.Draw(o)
    for v in range(4):
        g.rectangle((0, 180 * v, 300, 180 * v + 20), fill=(30, 33, 40))
        g.text((6, 180 * v + 1), N[v], font=F, fill=(255, 220, 140))
    a = S[i]
    g.text((760, 2), f"{a[0]:.2f}s  {'ném' if a[1] == 'throw' else 'đứng'}  frame {a[3] % 10 + 1}  xoay +{a[2]}", font=F, fill="white")
    fr.append(o)
ms = [max(20, round(h[0] * 100) * 10) for h in hold] + [100]
pal = fr[16].quantize(255)
q = [x.quantize(palette=pal, dither=0) for x in fr]
q[0].save(ROOT / "qa/b3-chuoi.gif", save_all=True, append_images=q[1:], duration=ms, loop=0, optimize=True)
