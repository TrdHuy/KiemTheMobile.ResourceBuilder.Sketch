#!/usr/bin/env python3
"""Kiểm một bộ UI: kiem.py UI/<Style> [--nhom chung,hud]. Đủ món theo quy ước, nền trong suốt, lề hợp lệ, bảng màn trỏ đúng món. CI chạy cho mọi style.
Kiểm luôn cong-cu/ không chứa phần của style, theo mục "Đặt file ở đâu" trong UI/README.md."""
import argparse, json, re, sys
from fnmatch import fnmatch
from pathlib import Path
import numpy as np
from PIL import Image
from bo import Bo


def kiem_mon(b, nhom, loi):
    """Trả (tên các món, tổng byte)."""
    thu_muc, can, nang = b.asset / nhom, set(b.mon(nhom)), 0
    co = {p.stem for p in (thu_muc / 'mon').glob('*.png')}
    if not (thu_muc / 'ui.json').exists():
        loi.append(f'{nhom}: chưa có ui.json, chạy cat.py {b.goc.name} {nhom}')
        return {f'{nhom}/{n}' for n in co}, 0
    bang = b.bang(nhom)['mon']
    if can != set(bang) or can != co:
        loi.append(f'{nhom}: lệch danh sách, ui.json {sorted(can ^ set(bang))}, hình {sorted(can ^ co)}')
    khai = {n for k, t in b.tam.items() if k.startswith(nhom + '/') for n in t['mon']}
    if khai and khai != can:
        loi.append(f'{nhom}: tấm khai lệch quy ước {sorted(can ^ khai)}')
    for n in sorted(co & set(bang)):
        tep, m, ten = thu_muc / 'mon' / f'{n}.png', bang[n], f'{nhom}/{n}'
        im = Image.open(tep)
        nang += tep.stat().st_size
        if im.size != (m['rong'], m['cao']):
            loi.append(f'{ten}: sai kích thước')
        if b.dac(nhom, n):
            continue
        if im.mode != 'RGBA':
            loi.append(f'{ten}: không có alpha')
            continue
        a = np.asarray(im)[..., 3]
        h, w = a.shape
        if (a > 200).sum() < .02 * a.size:
            loi.append(f'{ten}: gần như rỗng')
        if ten in b.quy_uoc.long_trong and a[h*9//20:h*11//20, w*9//20:w*11//20].max() > 20:
            loi.append(f'{ten}: lòng khung không trong suốt')
        if nhom in b.quy_uoc.dia_tron:   # vuông cạnh, góc trống, phần trong đường tròn kín
            y, x = np.mgrid[:h, :w] + .5
            q = np.hypot(x - w / 2, y - h / 2)
            if h != w or a[q > w / 2 + 1].max() > 0 or a[q < w / 2 - 2].min() < 255:
                loi.append(f'{ten}: không phải đĩa tròn đặc')
        lat = m.get('lat')
        if (n in b.lat) != bool(lat):
            loi.append(f'{ten}: thiếu hoặc thừa lề')
        if lat and (lat[0] + lat[2] >= w or lat[1] + lat[3] > h + 1):
            loi.append(f'{ten}: lề {lat} vượt {w}x{h}')
    return {f'{nhom}/{n}' for n in co}, nang


def kiem_nhan_vat_dong(d, loi):
    c = json.loads((d / 'thong_so.json').read_text())
    gw, gh = c['truong'][4:]
    n = (d / 'truong.bin').stat().st_size
    if n != (2 * gw + 8) * gh * 8:
        loi.append(f'{d.name}: truong.bin {n} byte, cần {(2 * gw + 8) * gh * 8}')
    elif not np.isfinite(v := np.fromfile(d / 'truong.bin', '<f2')).all() or abs(v).max() > 60:
        loi.append(f'{d.name}: bản đồ chuyển động có giá trị hỏng')
    for t in ('than', 'ngoc'):
        im, o = Image.open(d / f'{t}.png'), c[t]
        if im.mode != 'RGBA' or abs(im.width / im.height - (o[2] - o[0]) / (o[3] - o[1])) > .02:
            loi.append(f'{d.name}/{t}: sai kiểu ảnh hoặc tỉ lệ')
    if Image.open(d / 'nhieu.png').mode != 'RGB':
        loi.append(f'{d.name}/nhieu: phải là RGB')


CHO_DUNG = {**dict.fromkeys(('.gdshader', '.luoi'), 'asset/<nhóm>/'), **dict.fromkeys(('.ttf', '.otf', '.woff', '.woff2'), 'asset/font/'),
            **dict.fromkeys(('.wav', '.ogg'), 'asset/am/'),
            **dict.fromkeys(('.png', '.jpg', '.jpeg', '.webp', '.gif', '.svg'), 'asset/<nhóm>/ hoặc nguon/')}
CHU = re.compile(r'''"""[\s\S]*?"""|\'\'\'[\s\S]*?\'\'\'|("(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*')|#.*''')


def kiem_cho_dat(ui, loi):
    """cong-cu/ dùng chung cho mọi style nên không chứa shader, lưới, ảnh, font và không ghi cứng tên style trong code."""
    ten = {t for p in ui.glob('*/cau-hinh/bo.json') for t in (p.parents[1].name, json.loads(p.read_bytes())['ten'])}
    for p in sorted((ui / 'cong-cu').rglob('*')):
        cho = p.relative_to(ui.parent)
        if p.suffix.lower() in CHO_DUNG:
            loi.append(f'{cho}: sai chỗ, chuyển tới UI/<Style>/{CHO_DUNG[p.suffix.lower()]}')
        elif p.suffix in ('.py', '.gd', '.sh'):
            # bỏ chú thích và chuỗi ba nháy, giữ số dòng
            code = CHU.sub(lambda m: m[1] or '\n' * m[0].count('\n'), p.read_text())
            for i, dong in enumerate(code.split('\n'), 1):
                loi += [f'{cho}:{i}: ghi cứng tên style "{t}", nhận style qua đối số hoặc chuyển phần này tới UI/<Style>/nguon/' for t in sorted(ten) if t in dong]


def kiem(b, chon=None):
    loi, tat, nang = [], set(), 0
    kiem_cho_dat(Path(__file__).resolve().parents[1], loi)
    if la := set(b.nhom) - set(b.quy_uoc.nhom) - {'icon'}:
        loi.append(f'nhóm không có trong quy ước: {sorted(la)}')
    nhom = [g for g in b.nhom if g not in la and (not chon or g in chon)]
    for g in nhom:
        mon, byte = kiem_mon(b, g, loi)
        tat |= mon
        nang += byte
    for p in sorted((b.asset / 'nhan-vat-dong').glob('*/thong_so.json')):
        kiem_nhan_vat_dong(p.parent, loi)
    for man, ds in b.quy_uoc.man.items():
        loi += [f'màn {man}: không có món {x}' for x in ds if x.split('/')[0] in nhom and not any(fnmatch(t, x) for t in tat)]
    if set(b.quy_uoc.man) != set(b.quy_uoc.ten_man):
        loi.append('bảng màn không khớp danh sách màn')
    return loi, len(tat), nang


if __name__ == '__main__':
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument('style')
    a.add_argument('--nhom', type=lambda s: s.split(','), help='chỉ kiểm các nhóm này')
    a = a.parse_args()
    b = Bo(a.style)
    loi, n, nang = kiem(b, a.nhom)
    print('\n'.join(loi) or 'ĐẠT', f'| {b.ten} | {n} món, {nang / 1e6:.1f} MB')
    sys.exit(bool(loi))
