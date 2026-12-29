#!/usr/bin/env python3
"""Ghép hình nhãn tên thành một atlas: dong_goi.py UI/<Style>. Đọc cau-hinh/nhan-ten.json và hình trong asset/, thêm khung vẽ bằng lệnh nếu style có
nguon/nhan-ten/dung_khung.py, ghi asset/nhan-ten/nhan.png và nhan.json. Cần pillow numpy scipy."""
import importlib.util, json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from hinh import rgb

LE = 4   # khoảng trống giữa các hình, tránh lem màu khi thu nhỏ
LE_CAT = 4   # cắt chỗ trong suốt thì chừa lại mấy px cho phép lọc ảnh
PHA = 4  # nhãn thu nhỏ tối đa khoảng 4 lần, tức hai mức ảnh thu nhỏ


def phan_rieng(style, ten):
    """Nạp nguon/nhan-ten/<ten>.py của style, None nếu style không có."""
    tep = style / f'nguon/nhan-ten/{ten}.py'
    if not tep.exists():
        return None
    spec = importlib.util.spec_from_file_location(ten, tep)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def gon(im, k):
    """Bỏ phần giữa thừa, chỉ giữ đầu, một đoạn trơn và cuối."""
    a, W, H = np.asarray(im), im.width, im.height
    if 'chin' in k:                                     # khung 9 mảnh: giữ bốn góc và một ô trơn ở giữa
        n, g = k['chin'], 24
        for truc in (0, 1):
            dai = a.shape[truc]
            a = np.take(a, [*range(n), *range(dai // 2, dai // 2 + g), *range(dai - n, dai)], truc)
        return Image.fromarray(a), n, n
    if 'cat' not in k:
        return im, 0, 0
    t, p = (round(v * W) for v in k['cat'])
    g0, g1 = (round(v * W) for v in k['giua'])
    return Image.fromarray(np.concatenate([a[:, :t], a[:, g0:g1], a[:, W - p:]], 1)), t, p


def quang(im, hao, sang):
    """Nướng sẵn quầng sáng quanh khung để shader chỉ cần một lần lấy mẫu."""
    r, dam = hao
    if not r:
        return im
    a = np.pad(np.asarray(im).astype(float) / 255, ((r, r), (r, r), (0, 0)))
    m = (a[..., 3] > .5).astype(float)
    m = .9 * nd.gaussian_filter(m, r / 2.6) + .9 * nd.gaussian_filter(m, r / 7)
    ys, xs = np.mgrid[:a.shape[0], :a.shape[1]]
    xa = np.minimum.reduce([ys, xs, a.shape[0] - 1 - ys, a.shape[1] - 1 - xs]) / (r * .45)   # tắt hẳn ở mép
    h = np.clip(m, 0, 1) ** .65 * dam * np.clip(xa, 0, 1)
    al = a[..., 3] + h * (1 - a[..., 3])
    c = (a[..., :3] * a[..., 3:] + rgb(sang) * (h * (1 - a[..., 3]))[..., None]) / np.maximum(al, 1e-4)[..., None]
    return Image.fromarray(np.uint8(np.round(np.clip(np.dstack([c, al]), 0, 1) * 255)))


def manh(im, doan):
    """Ô [x, y, rộng, cao] ôm sát hình trong từng đoạn [đầu, cuối], để máy không phải tô phần trong suốt."""
    co = np.asarray(im)[..., 3] > 2
    ra = []
    for x0, x1 in doan:
        ys, xs = np.nonzero(co[:, x0:x1])
        x, y = max(x0 + int(xs.min()) - LE_CAT, x0), max(int(ys.min()) - LE_CAT, 0)
        ra.append([x, y, min(x0 + int(xs.max()) + 1 + LE_CAT, x1) - x, min(int(ys.max()) + 1 + LE_CAT, im.height) - y])
    return ra


def main(style):
    style = Path(style)
    ch = json.loads((style / 'cau-hinh/nhan-ten.json').read_bytes())
    hinh, bang = {}, {}
    for ten, k in ch['khung'].items():
        nhom, _, mon = k.get('tu', f'nhan-ten/{ten}').partition('/')
        goc = Image.open(style / f'asset/{nhom}/mon/{mon}.png').convert('RGBA')
        if 'cao' in k:
            goc = goc.resize((round(goc.width * k['cao'] / goc.height), k['cao']), Image.LANCZOS)
        im, t, p = gon(goc, k)
        m = ch['muc'].get(k.get('muc'), {'hao': [0, 0], 'sang': '#ffffff'})
        hinh[ten] = quang(im, m['hao'], m['sang'])
        d = {'le': m['hao'][0]}
        W, H = goc.size
        if 'chin' in k:
            d['chin'] = t
        elif 'cat' in k:
            d.update(trai=t, phai=p, chu=[round(k['chu'][0] * W), round(k['chu'][1] * W)], tam=round(k['tam'] * H, 1))
            if 'lan' in k:
                d['lan'] = [round(v * (W if i % 2 == 0 else H), 1) for i, v in enumerate(k['lan'])]
        if 'hien' in k:
            d['cao'] = k['hien']
        if 'muc' in k:
            d['muc'] = k['muc']
        bang[ten] = d
    if rieng := phan_rieng(style, 'dung_khung'):
        for ten, im, so_do in rieng.khung_ve(style, ch):
            m = ch['muc'][so_do['muc']] if 'muc' in so_do else {'hao': [0, 0], 'sang': '#ffffff'}
            hinh[ten] = quang(im, m['hao'], m['sang'])
            bang[ten] = {'le': m['hao'][0], **so_do}
    # Xếp theo hàng, hình cao trước. Khung đã có trong nhan.json giữ nguyên số dư của toạ độ khi chia PHA, nhờ vậy ảnh thu nhỏ của nó
    # không đổi khi thêm hay bớt khung khác.
    ra = style / 'asset/nhan-ten'
    cu = json.loads((ra / 'nhan.json').read_bytes())['khung'] if (ra / 'nhan.json').exists() else {}
    pha = {ten: [v % PHA for v in cu[ten]['o'][:2]] if ten in cu else [LE // 2, LE // 2] for ten in hinh}
    dich = lambda ten, x, y: ((pha[ten][0] - LE // 2 - x) % PHA, (pha[ten][1] - LE // 2 - y) % PHA)
    tot = None
    for W in (512, 1024, 2048):
        x = y = hang = 0
        cho = {}
        for ten in sorted(hinh, key=lambda n: (-hinh[n].height, -hinh[n].width)):
            w, h = hinh[ten].width + LE, hinh[ten].height + LE
            if dich(ten, 0, 0)[0] + w > W:
                break
            if x + dich(ten, x, y)[0] + w > W:
                x, y, hang = 0, y + hang, 0
            dx, dy = dich(ten, x, y)
            cho[ten] = (x + dx, y + dy)
            x, hang = x + dx + w, max(hang, dy + h)
        else:
            H = 4 * -(-(y + hang) // 4)
            if not tot or W * H < tot[0] * tot[1]:
                tot = (W, H, cho)
    W, H, cho = tot
    A = Image.new('RGBA', (W, H))
    for ten, (x, y) in cho.items():
        A.paste(hinh[ten], (x + LE // 2, y + LE // 2))
        d, w = bang[ten], hinh[ten].width
        d['o'] = [x + LE // 2, y + LE // 2, *hinh[ten].size]
        if 'chin' not in d:
            t, p = (d.get(k, 0) + d['le'] for k in ('trai', 'phai'))
            d['manh'] = manh(hinh[ten], [[0, t], [t, w - p], [w - p, w]] if 'trai' in d else [[0, w]])
    # màu ở chỗ trong suốt lấy theo điểm gần nhất, tránh viền đen khi lọc
    a = np.array(A)
    i = nd.distance_transform_edt(a[..., 3] < 8, return_distances=False, return_indices=True)
    gan = nd.binary_dilation(a[..., 3] >= 8, iterations=12)[..., None]
    a[..., :3] = a[..., :3][tuple(i)] * gan
    bac = json.loads(json.dumps(ch['bac']))
    for x in (x for ds in bac.values() for x in ds):
        x['muc'] = x.pop('khi') if 'khi' in x else bang[x['khung']]['muc']
    Image.fromarray(a).save(ra / 'nhan.png', optimize=True)
    json.dump({'schema': 'kiemthe.ui.nhan.v2', 'atlas': [W, H], 'ti_le': ch['ti_le'], 'kieu': ch['kieu'], **({'dong_nguoi': ch['dong_nguoi']} if 'dong_nguoi' in ch else {}), 'rong_thanh': ch['rong_thanh'], 'mau': ch['mau'], 'khung': bang, 'muc': ch['muc'], 'bac': bac},
              open(ra / 'nhan.json', 'w'), ensure_ascii=False, indent=1)
    dung = sum(h.width * h.height for h in hinh.values()) / (W * H)
    print(f'atlas {W}x{H}, dùng {dung:.0%}, {(ra / "nhan.png").stat().st_size // 1024} KB')


if __name__ == '__main__':
    main(sys.argv[1])
