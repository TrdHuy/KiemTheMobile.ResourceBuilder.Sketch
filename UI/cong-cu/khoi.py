#!/usr/bin/env python3
"""Thêm khối nổi vào món đã cắt: viền vát, ánh kim, bóng đổ, nướng sẵn trong hình nên client không cần shader (KiemTheMobile#300).

    khoi.py UI/<Style> --muc vua --ra <thư mục>     ghi asset/<nhóm> đã thêm khối ra ngoài repo để xem thử, bỏ --muc thì lấy mức đang dùng

Hình trong asset/ luôn là bản phẳng. Khối chỉ được thêm lúc CI đóng gói sang Godot (ui_godot_export.py), theo mức ghi ở khóa `dung`
của cau-hinh/khoi.json. Cần pillow numpy scipy."""
import argparse, json, shutil
from fnmatch import fnmatch
from pathlib import Path
import numpy as np
from PIL import Image, ImageColor
from scipy import ndimage as nd
from bo import Bo

mo = lambda a, s: nd.gaussian_filter(a, s, mode='constant')
muot = lambda v: v * v * (3 - 2 * v)


class Khoi:
    def __init__(self, b, muc=None):
        self.d = b.doc('khoi.json') if (b.cau_hinh / 'khoi.json').exists() else {'dung': '', 'mon': {}}
        self.muc = muc or self.d['dung']

    def kieu(self, nhom, ten):
        """Tham số của món, None khi món giữ nguyên."""
        for loai, ds in self.d['mon'].items() if self.muc else ():
            if any(fnmatch(f'{nhom}/{ten}', x) for x in ds):
                return self.d['loai'][loai]

    def dung(self, im, k):
        """Trả hình đã thêm khối và phần bóng nằm ngoài thân, None khi cỡ ảnh giữ nguyên."""
        manh, xa = (self.d['muc'][self.muc][t] for t in ('manh', 'xa'))
        sang, toi = (np.array(ImageColor.getrgb(self.d['mau'][t])) / 255 for t in ('sang', 'toi'))
        w, h = im.size
        t, tr, p, d = k['le']
        W, H = (w + t + p, h + tr + d) if k.get('noi') else (w, h)
        s = min(1, (W - t - p) / w, (H - tr - d) / h)
        than = im if s == 1 else im.resize((round(w * s), round(h * s)), Image.LANCZOS)
        nen = Image.new('RGBA', (W, H))
        nen.paste(than, (t + (W - t - p - than.width) // 2, tr + (H - tr - d - than.height) // 2))
        A = np.asarray(nen) / 255.
        mau, a = A[..., :3].copy(), np.clip(A[..., 3] * k.get('net', 1), 0, 1)
        lop = lambda che, he: np.clip(che * he * manh, 0, 1)[..., None]

        # Viền: vành sát mép ngoài, lấy đúng phần kim loại hoặc cả dải.
        sau = nd.distance_transform_edt(np.pad(a > .5, 1))[1:-1, 1:-1]
        vien = np.clip(k['vien'] - sau + .5, 0, 1) * a
        if k['kim'] == 'vang':
            do, luc, lam = (mau[..., i] for i in range(3))
            vang = np.clip((do - lam - .12) * 6, 0, 1) * np.clip((do - .28) * 6, 0, 1) * np.clip((luc - .53 * do) * 9, 0, 1) * (do >= luc)
            vang = nd.grey_closing(vang, 5) * vien
            manh_vang, _ = nd.label(vang > .3)               # hình vẽ trong lòng cũng có màu vàng, chỉ lấy mảnh nối với mép ngoài
            vien = vang * nd.binary_dilation(np.isin(manh_vang, np.setdiff1d(manh_vang[sau < 7], 0)))
            if day := k.get('day'):                          # viền vẽ quá mảnh: đắp thêm vào trong bằng chính màu vàng của nó
                dai = np.clip(day + 2.5 - sau, 0, 1) * np.clip(sau - 1.5, 0, 1) * a
                vang = np.dstack([mo(mau[..., i] * vien, 7) for i in range(3)]) / np.maximum(mo(vien, 7), 1e-3)[..., None]
                them = np.clip(dai - vien, 0, 1)[..., None]
                mau, vien = mau * (1 - them) + np.clip(vang, 0, 1) * them, np.maximum(vien, dai)
        # Mép vành phải mềm và cách mép hình một điểm, không thì ánh sáng ăn thành răng cưa. Điểm ngoài cùng là nét mực.
        vien = mo(vien, .8) * a * np.clip(sau - 1, 0, 1)
        mau *= 1 - lop(np.clip(2 - sau, 0, 1) * (k['bong_kim'] > 0), .55)

        # Cạnh vát: độ dốc của viền đã làm tròn, đèn ở trên hơi chếch trái.
        doc = mo(vien, k['tron'])
        gy, gx = np.gradient(doc)
        chieu = np.clip((.45 * gx + .9 * gy) * k['tron'] * 2.8, -1, 1) * np.clip(vien * 1.4, 0, 1)
        y, x = np.mgrid[:H, :W]
        goc = lambda px, py: np.exp(-((x - px * W) ** 2 + (y - py * H) ** 2) / (.3 * min(W, H)) ** 2)
        tam = .15 if k['kim'] == 'vang' and k['le'] and not k.get('noi') else .04
        dom = (goc(tam, tam) + .45 * goc(1 - tam, 1 - tam)) * muot(np.clip(doc * 1.3 - .3, 0, 1)) * vien
        mau *= np.clip(1 / np.maximum(mau.max(2, keepdims=True), 1e-6), 1, 1 + lop(vien, k['bong_kim']))   # kênh đỏ chạm trần thì dừng, không ngả xanh
        to = 1 - (1 - lop(chieu, k['vat'][0])) * (1 - lop(dom, k['dom']))
        mau = 1 - (1 - mau) * (1 - to * sang)
        mau *= 1 - lop(-chieu, k['vat'][1])

        # Viền hắt bóng xuống lòng món, mép dưới bắt lại chút sáng.
        long = a * (1 - np.clip(vien * 2, 0, 1)) * (sau > 2)
        tran = np.clip(k['vien'] + 14 - sau, 0, 14) / 14
        mau *= 1 - lop(long * tran * mo(nd.shift(vien, (5, 1)), 3), k['trong'][0] * 1.6)
        mau = 1 - (1 - mau) * (1 - lop(long * tran * mo(nd.shift(vien, (-3, 0)), 1.6), k['trong'][1]) * sang)

        # Bóng đổ, tắt dần trước mép ảnh để không có vệt cắt.
        bong = 1.
        for he, roi, nhoe in (k['bong'], k['sat']):
            bong = bong * (1 - np.clip(mo(nd.shift(a, (roi * xa, 0), order=1), nhoe * xa) * he * manh, 0, .85))
        bong = 1 - bong
        mep = np.minimum(np.minimum(x + .5, W - x - .5), np.minimum(y + .5, H - y - .5))
        bong *= muot(np.clip(mep / 7, 0, 1))
        ra = a + bong * (1 - a)
        ra[ra < 3 / 255] = 0
        phu = np.where(ra > 0, a / np.maximum(ra, 1e-6), 0)[..., None]
        mau = np.where(ra[..., None] > 0, np.clip(mau, 0, 1) * phu + toi * (1 - phu), toi)
        hinh = Image.fromarray(np.uint8(np.round(np.dstack([mau, ra]) * 255)), 'RGBA')
        return hinh, list(k['le']) if k.get('noi') else None


def nhom(b, khoi, ten, ra):
    """Chép một nhóm sang `ra` rồi thêm khối. Trả số byte RGBA trước và sau."""
    shutil.copytree(b.asset / ten, ra, dirs_exist_ok=True)
    bang, truoc, sau = b.bang(ten), 0, 0
    for n, m in bang['mon'].items():
        truoc += m['rong'] * m['cao'] * 4
        if k := khoi.kieu(ten, n):
            hinh, le = khoi.dung(Image.open(b.asset / ten / f'mon/{n}.png').convert('RGBA'), k)
            hinh.save(ra / f'mon/{n}.png', optimize=True)
            noi_le(m, hinh, le)
        sau += m['rong'] * m['cao'] * 4
    (ra / 'ui.json').write_text(json.dumps(bang, ensure_ascii=False, indent=1))
    return truoc, sau


def noi_le(m, hinh, le):
    """Sửa thông số của món theo hình mới: lề 9-slice tính từ mép ảnh nên cộng thêm phần bóng."""
    m['rong'], m['cao'] = hinh.size
    if le:
        m['quang'] = [u + v for u, v in zip(m.get('quang', [0] * 4), le)]
        if 'lat' in m:
            m['lat'] = [u + v for u, v in zip(m['lat'], le)]


def ap(b, ra, muc=None):
    """Ghi các nhóm có món được thêm khối vào ra/<nhóm>. Trả {nhóm: số byte RGBA trước và sau}, trống khi không có mức nào."""
    khoi = Khoi(b, muc)
    if khoi.muc and khoi.muc not in khoi.d['muc']:
        raise SystemExit(f"khoi.json không có mức {khoi.muc}, chỉ có: {', '.join(khoi.d['muc'])}")
    co = {x.split('/')[0] for ds in khoi.d['mon'].values() for x in ds} if khoi.muc else ()
    return {g: nhom(b, khoi, g, Path(ra) / g) for g in b.nhom if g in co}


if __name__ == '__main__':
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument('style')
    a.add_argument('--muc')
    a.add_argument('--ra', type=Path, required=True)
    a = a.parse_args()
    for g, (truoc, sau) in ap(Bo(a.style), a.ra, a.muc).items():
        print(f'{g}: RGBA {truoc / 1e6:.2f} -> {sau / 1e6:.2f} MB ({(sau - truoc) / 1e6:+.3f})')
