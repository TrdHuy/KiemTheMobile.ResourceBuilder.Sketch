"""Đổi khung đã vẽ thành gói client đọc được và kiểm hình."""
import io
import json
from pathlib import Path
import sys
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

import numpy as np
from PIL import Image

ATLAS = Path(__file__).resolve().parents[2] / "tools/godot_atlas"
sys.path.insert(0, str(ATLAS))
import atlas_pack  # noqa: E402
import bundle  # noqa: E402
import texture_compress  # noqa: E402

CAU_HINH = json.loads((ATLAS / "profiles.json").read_bytes())
NHO, RO = 8, 24  # mờ hơn NHO là trong suốt, từ NHO tới RO tắt dần để quầng sáng không lộ mép
TRAN = json.loads((Path(__file__).resolve().parents[1] / "quy-uoc/tran.json").read_bytes())  # KB ASTC


class SaiHinh(Exception):
    pass


def thuong(khung):
    """Client trộn hình kiểu thường: đổi màu đã nhân alpha sang alpha thường, giữ đúng màu sáng nhất."""
    a = khung.max(2)
    mau = khung[..., :3] * 255.0 / np.maximum(a, 1)[..., None]
    a = np.where(a < RO, (a.clip(NHO) - NHO) * (RO / (RO - NHO)), a)
    a = np.rint(a)
    return np.dstack([np.where(a[..., None] > 0, np.rint(mau).clip(0, 255), 0), a]).astype(np.uint8)


def kiem(ds, lap):
    """ds là các khung alpha thường của một hướng."""
    co = [bool(k[..., 3].any()) for k in ds]
    if not any(co):
        raise SaiHinh("mọi khung đều trống")
    dau, cuoi = co.index(True), len(co) - co[::-1].index(True)
    if not all(co[dau:cuoi]) or lap and not all(co):
        raise SaiHinh(f"khung trống ở giữa: {[i for i in range(0 if lap else dau, len(co) if lap else cuoi) if not co[i]]}")
    for i, k in enumerate(ds):
        a = k[..., 3]
        if a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any():
            raise SaiHinh(f"khung {i} chạm mép ô vẽ, tăng o hoặc giảm co")
    if lap:
        nhan = [k[..., :3].astype(float) * k[..., 3:] / 255 for k in ds]
        buoc = [float(np.abs(nhan[i] - nhan[i - 1]).mean()) for i in range(len(nhan))]  # buoc[0] là chỗ nối
        if buoc[0] > max(buoc[1:]) * 1.15:  # vòng nối liền thì chỗ nối vẫn có thể là bước lớn nhất
            raise SaiHinh(f"chỗ nối vòng lặp nhảy {buoc[0]:.2f}, các khung khác nhiều nhất {max(buoc[1:]):.2f}")


def cat(k):
    """(phần có hình, lệch so với tâm ô). Khung trống ở đầu hoặc cuối còn 4x4 điểm trong suốt vì client cần vùng khác 0."""
    ys, xs = np.nonzero(k[..., 3])
    giua = k.shape[0] // 2
    x0, x1, y0, y1 = (xs.min(), xs.max() + 1, ys.min(), ys.max() + 1) if len(ys) else (giua, giua + 4, giua, giua + 4)
    return k[y0:y1, x0:x1], int(x0) - giua, int(y0) - giua


def ghi(ten, data, atlas, poses, ban, nguon):
    meta = {"version": bundle.VERSION, "profile": ban, "width": atlas.shape[1], "height": atlas.shape[0], "mipmaps": 1,
            "pixels": bundle.identity(atlas), "nguon": nguon}
    block = io.BytesIO()
    with ZipFile(block, "w") as z:
        for n, d in ((ten, data), ("poses.json", json.dumps(poses).encode()), ("texture.json", json.dumps(meta).encode())):
            info = ZipInfo(n)
            info.create_system = 3
            z.writestr(info, d, ZIP_DEFLATED if ten == bundle.ASTC else ZIP_STORED, 9)
    return block.getvalue()


def muc(d):
    """(mức nên giữ, mức chặn) của một hiệu ứng, KB ASTC."""
    nen = TRAN["canh_bao"]
    nen = nen["muoi_sau_huong"] if d["huong"] == 16 else min(TRAN["kho_lon"].get(g, nen["mot_huong"]) for g in d["goi"])
    return nen, max(nen, TRAN["chan"])


def quy(so):
    """Quỹ KB ASTC của một thư mục <phái>/<skin> có số hiệu ứng này."""
    return max(so, TRAN["it_nhat"]) * TRAN["trung_binh"]


def tinh_quy(nang):
    """nang là {<phái>/<skin>/<file>: byte} của trọn các thư mục. Trả {thư mục: (KB đang dùng, KB quỹ)} và danh sách lỗi."""
    nhom, loi = {}, []
    for ten, byte in nang.items():
        nhom.setdefault(ten.rpartition("/")[0], {})[ten] = byte / 1024
    bang = {k: (sum(v.values()), quy(len(v))) for k, v in sorted(nhom.items())}
    for k, (dung, co) in bang.items():
        if dung > co:
            top = sorted(nhom[k].items(), key=lambda x: -x[1])[:5]
            loi.append(f"{k}: cả phái nặng {dung:.0f} KB ASTC, quỹ {co} KB. Nặng nhất: "
                       + ", ".join(f"{t.rpartition('/')[2]} {kb:.0f} KB" for t, kb in top))
    return bang, loi


def dong(h, huong, astcenc):
    """{bản: [gói mỗi hướng]}, byte ASTC của mọi hướng. Trả sau khi mọi hướng đạt."""
    goi, nang = {"png": [], "astc4x4": []}, 0
    for i, khung in enumerate(huong):
        ds = [thuong(k) for k in khung]
        try:
            kiem(ds, h.du_lieu["lap"])
            sprites = [atlas_pack.Sprite(n, 0, *cat(k)) for n, k in enumerate(ds)]
            c = CAU_HINH["atlas"]
            atlas, rows = atlas_pack.pack(sprites, c["padding"], c["block"], c["max_size"], c["align"])
            nang += atlas.shape[0] * atlas.shape[1]
            if nang > muc(h.du_lieu)[1] * 1024:
                raise SaiHinh(f"nặng {nang / 1024:.0f} KB ASTC, mức chặn {muc(h.du_lieu)[1]} KB")
        except (SaiHinh, ValueError) as error:
            raise SaiHinh(f"{h.ten}{f' hướng {i}' if len(huong) > 1 else ''}: {error}") from None
        atlas = texture_compress.bleed(atlas, CAU_HINH["astc4x4"]["bleed"])  # mép không ngả đen khi client lọc
        poses, png = [r[2:] for r in rows], io.BytesIO()
        Image.fromarray(atlas).save(png, "PNG", compress_level=CAU_HINH["png"]["compress_level"])
        goi["png"].append(ghi(bundle.PNG, png.getvalue(), atlas, poses, "png", h.nguon))
        goi["astc4x4"].append(ghi(bundle.ASTC, texture_compress.compress(atlas, astcenc, CAU_HINH["astc4x4"]), atlas, poses,
                                  "astc4x4", h.nguon))
    return goi, nang


def dau_nguon(data):
    """Khóa nguon trong gói, None khi gói không do công cụ này tạo."""
    if data is None:
        return None
    with ZipFile(io.BytesIO(data)) as z:
        return json.loads(z.read("texture.json")).get("nguon") if "texture.json" in z.namelist() else None


def mo(data):
    """Các khung (ảnh RGBA, dx, dy) của một gói PNG, cũ hoặc mới."""
    with ZipFile(io.BytesIO(data)) as z:
        poses = json.loads(z.read("poses.json"))
        ten = next(n for n in z.namelist() if n.startswith("clip."))
        with Image.open(io.BytesIO(z.read(ten))) as image:
            atlas = image.convert("RGBA")
    return [(atlas.crop((x, y, x + w, y + h)), dx, dy) for x, y, w, h, dx, dy in poses]


def nang(data):
    """Byte bộ nhớ của hình trong gói ASTC."""
    with ZipFile(io.BytesIO(data)) as z:
        return z.getinfo(bundle.ASTC).file_size - 16
