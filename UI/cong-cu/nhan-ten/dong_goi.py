#!/usr/bin/env python3
"""Ghép hình nhãn tên thành một atlas: dong_goi.py UI/<Style>. Đọc cau-hinh/nhan-ten.json, hinh-ve.json và asset/, ghi asset/nhan-ten/nhan.png, nhan.json và chép hai shader. Cần pillow numpy scipy."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from hinh import BoNet, khung, rgb

LE = 4  # khoảng trống giữa các hình, tránh lem màu khi thu nhỏ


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


def ve_thanh(cao, giua=24):
    """Khung thanh mảnh hai đầu nhọn, lòng rộng. Vẽ bằng lệnh để nét ở cỡ nhỏ. Trả về hình, bề dài đầu nhọn, lòng thanh."""
    S, n = 6, round(cao * .5)
    W, H = (2 * n + giua) * S, cao * S

    def da_giac(d):
        d *= S
        x = n * S
        return [(d * 1.5, H / 2), (x + d * .4, d), (W - x - d * .4, d), (W - d * 1.5, H / 2), (W - x - d * .4, H - d), (x + d * .4, H - d)]
    im = Image.new('RGBA', (W, H))
    ve = ImageDraw.Draw(im)
    ve.polygon(da_giac(0), fill=(20, 12, 8, 235))
    m = Image.new('L', (W, H))
    ImageDraw.Draw(m).polygon(da_giac(2.5), fill=255)
    y = np.linspace(0, 1, H)[:, None]
    vang = np.where(y < .5, 1, 0)[..., None] * (np.array([255, 238, 176]) * (1 - 2 * y[..., None]) + np.array([222, 168, 84]) * 2 * y[..., None])
    vang = vang + np.where(y < .5, 0, 1)[..., None] * (np.array([222, 168, 84]) * (2 - 2 * y[..., None]) + np.array([132, 84, 34]) * (2 * y[..., None] - 1))
    im.paste(Image.fromarray(np.uint8(np.broadcast_to(np.clip(vang, 0, 255), (H, W, 3)))), (0, 0), m)
    ve.polygon(da_giac(5), fill=(24, 14, 10, 255))
    ve.polygon(da_giac(6), fill=(16, 17, 22, 255))
    return im.resize((W // S, H // S), Image.LANCZOS), n, [n * .72, 6, n * .72, cao - 6]


def dai(gia_tri, alpha):
    v = np.uint8(np.clip(np.dstack([np.repeat(gia_tri[:, None], 16, 1)] * 3 + [np.repeat(alpha[:, None], 16, 1)]), 0, 1) * 255)
    return Image.fromarray(v)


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
    ve = json.loads((style / 'cau-hinh/hinh-ve.json').read_bytes())
    for ten, k in ve['khung'].items():
        im, d = khung(BoNet(ve), k)
        m = ch['muc'][k['muc_bac']]
        hinh[ten] = quang(im, m['hao'], m['sang'])
        bang[ten] = {'le': m['hao'][0], **d, 'cao': im.height / ch['ti_le'], 'muc': k['muc_bac']}
    for ten, cao in (('thanh_hp', 40), ('thanh_mp', 32)):
        hinh[ten], n, lan = ve_thanh(cao)
        bang[ten] = {'le': 0, 'trai': n, 'phai': n, 'chu': [0, 0], 'tam': cao / 2, 'cao': cao / ch['ti_le'], 'lan': lan}
    # ruột thanh: dải trắng có bóng để nhuộm màu theo quan hệ; bong: vệt sáng trắng phủ lên trên
    y = np.linspace(0, 1, 16)
    hinh['ruot'] = dai(1 - .38 * np.clip(y - .45, 0, 1) / .55, np.ones(16))
    hinh['bong'] = dai(np.ones(16), .62 * np.exp(-((y - .22) / .14) ** 2))
    bang['ruot'], bang['bong'] = {'le': 0}, {'le': 0}
    # xếp theo hàng, hình cao trước
    tot = None
    for W in (512, 1024, 2048):
        x = y = hang = 0
        cho = {}
        for ten in sorted(hinh, key=lambda n: (-hinh[n].height, -hinh[n].width)):
            w, h = hinh[ten].width + LE, hinh[ten].height + LE
            if w > W:
                break
            if x + w > W:
                x, y, hang = 0, y + hang, 0
            cho[ten] = (x, y)
            x, hang = x + w, max(hang, h)
        else:
            H = 4 * -(-(y + hang) // 4)
            if not tot or W * H < tot[0] * tot[1]:
                tot = (W, H, cho)
    W, H, cho = tot
    A = Image.new('RGBA', (W, H))
    for ten, (x, y) in cho.items():
        A.paste(hinh[ten], (x + LE // 2, y + LE // 2))
        bang[ten]['o'] = [x + LE // 2, y + LE // 2, *hinh[ten].size]
    # màu ở chỗ trong suốt lấy theo điểm gần nhất, tránh viền đen khi lọc
    a = np.array(A)
    i = nd.distance_transform_edt(a[..., 3] < 8, return_distances=False, return_indices=True)
    gan = nd.binary_dilation(a[..., 3] >= 8, iterations=12)[..., None]
    a[..., :3] = a[..., :3][tuple(i)] * gan
    bac = json.loads(json.dumps(ch['bac']))
    for x in (x for ds in bac.values() for x in ds):
        x['muc'] = x.pop('khi') if 'khi' in x else bang[x['khung']]['muc']
    ra = style / 'asset/nhan-ten'
    Image.fromarray(a).save(ra / 'nhan.png', optimize=True)
    json.dump({'schema': 'kiemthe.ui.nhan.v2', 'atlas': [W, H], 'ti_le': ch['ti_le'], 'kieu': ch['kieu'], 'rong_thanh': ch['rong_thanh'], 'mau': ch['mau'], 'khung': bang, 'muc': ch['muc'], 'bac': bac},
              open(ra / 'nhan.json', 'w'), ensure_ascii=False, indent=1)
    for t in ('khung', 'chu'):
        (ra / f'nhan-{t}.gdshader').write_bytes((Path(__file__).parent / f'nhan_{t}.gdshader').read_bytes())
    dung = sum(h.width * h.height for h in hinh.values()) / (W * H)
    print(f'atlas {W}x{H}, dùng {dung:.0%}, {(ra / "nhan.png").stat().st_size // 1024} KB')


if __name__ == '__main__':
    main(sys.argv[1])
