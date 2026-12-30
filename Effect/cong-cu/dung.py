"""Dựng hiệu ứng ra thư mục để xem ở máy.

  python3 Effect/cong-cu/dung.py --godot <Godot 4.7.2> --astcenc <astcenc> --ra <thư mục> [tên...]

Tên là <phái>/<skin>/<file>, dùng được mẫu như 'vo-dang/*'. Không ghi tên thì dựng hết. Chỉ kiểm nguồn thì thêm --kiem.
"""
import argparse
import fnmatch
from pathlib import Path

import goi
from nguon import Kho, SaiNguon
import ve
import xem


def duong_dan(h, g, i):
    """Đường dẫn gói trên nhánh godot, chưa có tiền tố của bản nén."""
    goc = "" if h.skin == "goc" else f"skin/{h.phai}/{h.skin}/"
    return goc + g + (f"_{i}" if h.du_lieu["huong"] == 16 else "") + ".zip"


def tep(h, ket_qua):
    """{đường dẫn: byte} của mọi gói nhận hình này."""
    return {("astc4x4/" if ban == "astc4x4" else "") + duong_dan(h, g, i): data
            for ban, ds in ket_qua.items() for i, data in enumerate(ds) for g in h.du_lieu["goi"]}


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("ten", nargs="*", default=["*"])
    p.add_argument("--nguon", type=Path, default=Path(__file__).resolve().parents[1])
    p.add_argument("--godot")
    p.add_argument("--astcenc")
    p.add_argument("--ra", type=Path)
    p.add_argument("--kiem", action="store_true")
    a = p.parse_args()
    try:
        kho = Kho(a.nguon)
    except SaiNguon as error:
        raise SystemExit(f"Nguồn sai:\n{error}")
    ds = [h for ten, h in kho.hieu_ung.items() if any(fnmatch.fnmatch(ten, m) for m in a.ten)]
    print(f"Nguồn đạt: {len(kho.hieu_ung)} hiệu ứng, chọn {len(ds)}.")
    if a.kiem:
        return
    if not (a.godot and a.astcenc and a.ra):
        raise SystemExit("Cần --godot, --astcenc và --ra.")
    loi, nang = [], {}
    for h, huong in ve.ve(kho, ds, a.godot):
        try:
            ket_qua, nang[h.ten] = goi.dong(h, huong, goi.texture_compress.verify(a.astcenc))
        except goi.SaiHinh as error:
            loi.append(str(error))
            continue
        for path, data in tep(h, ket_qua).items():
            (a.ra / path).parent.mkdir(parents=True, exist_ok=True)
            (a.ra / path).write_bytes(data)
        (a.ra / f"{h.ten.replace('/', '-')}.gif").write_bytes(
            xem.gif([(None, goi.mo(x)) for x in ket_qua["png"][::4]], h.du_lieu["lap"], xem.giay(h.du_lieu)))
        nen = goi.muc(h.du_lieu)[0]
        print(f"{h.ten}: {nang[h.ten] / 1024:.0f} KB ASTC" + (f", quá mức nên giữ {nen} KB" if nang[h.ten] > nen * 1024 else ""))
    # Chỉ tính được quỹ của thư mục đã dựng trọn.
    thieu = {t.rpartition("/")[0] for t in kho.hieu_ung.keys() - nang.keys()}
    bang, qua = goi.tinh_quy({t: b for t, b in nang.items() if t.rpartition("/")[0] not in thieu})
    for ten, (dung_, co) in bang.items():
        print(f"{ten}: dùng {dung_:.0f} trong quỹ {co} KB ASTC")
    loi += qua
    if loi:
        raise SystemExit("Hình không đạt:\n" + "\n".join(loi))


if __name__ == "__main__":
    main()
