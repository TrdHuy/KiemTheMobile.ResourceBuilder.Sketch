"""Khung nhãn Thủy Mặc vẽ bằng lệnh: khung sơn mài viền kim loại khai trong cau-hinh/hinh-ve.json, khung thanh máu và ruột thanh.
cong-cu/nhan-ten/dong_goi.py gọi khung_ve() rồi ghép vào atlas."""
import json
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from hinh import BoNet, Tranh, rgb


def dau_khung(dang, h):
    """Nửa trên của đầu trái thân khung, từ mũi (0, 0) tới mép trên. h là nửa chiều cao."""
    if dang == 'nhon':
        return [(0, 0), (h * .95, -h)]
    if dang == 'tron':
        a = np.linspace(np.pi, np.pi * 1.5, 16)
        return [(h * .8 + h * .8 * np.cos(t), h * np.sin(t)) for t in a]
    if dang == 'khuyet':                          # góc lõm
        a = np.linspace(np.pi * .5, 0, 9)
        return [(0, 0), (0, -h * .5), *[(h * .5 * np.cos(t), -h + h * .5 * np.sin(t)) for t in a]]
    if dang == 'may':                             # đầu mây ba múi
        a, b = np.linspace(np.pi, np.pi * 1.45, 8), np.linspace(np.pi * .95, np.pi * 1.5, 10)
        return [*[(h * .42 + h * .42 * np.cos(t), h * .46 * np.sin(t)) for t in a], *[(h * .95 + h * .55 * np.cos(t), -h * .42 + h * .58 * np.sin(t)) for t in b]]
    if dang == 'vat':
        return [(0, 0), (h * .12, -h * .5), (h * .62, -h)]
    raise SystemExit(f'không có dáng khung {dang}')


def khung(bo, k, S=3, giua=24, le=(110, 64)):
    """Một khung ngang: thân sơn mài viền kim loại, hoạ tiết hai đầu. Trả về ảnh RGBA và số đo để kéo ngang."""
    dau, h, (x0, y0) = k['dau'], k['than'] / 2, (le[0], le[1] + k['than'] // 2)
    W, H = 2 * (dau + x0) + giua, 2 * y0
    T = Tranh(W, H, S, .35, 5, 2.2, 5, .19, giua)
    nua = np.array(dau_khung(k['dang'], h), float)
    vong = [nua * [a, b] + [x0 if a > 0 else W - x0, y0] for a, b in ((1, 1), (-1, 1), (-1, -1), (1, -1))]
    m = T.mat([np.concatenate([vong[0], vong[1][::-1], vong[2], vong[3][::-1]])])
    d, vach = nd.distance_transform_edt(m) / S, k['vach']
    if k.get('muc'):                              # dải mực rách phía sau, như khung đầu rồng
        y, x = np.mgrid[:H * S, :W * S] / S
        xa = np.maximum(np.abs(y - y0) - h, 0) + np.maximum(np.abs(x - W / 2) - W / 2 + x0 + 2, 0) * .5
        T.phu(np.clip((5 + T.on(.8 * S, 7 * S) * 4 - xa) * 1.2, 0, 1) * .92, rgb(k['muc']))
    T.vien(m, rgb('#0d0a09'), 2.6)
    T.khoi(m & (d < vach), *bo.chat[k['chat']], day=0, vat=vach * .9)
    long = m & (d >= vach)
    q = np.clip((np.arange(H * S) / S - y0) / h * .5 + .5, 0, 1)[:, None, None]
    c = (rgb(k['son'][0]) * (1 - q) + rgb(k['son'][1]) * q) * (1 + .13 * T.van[..., None]) * (1 - .6 * np.exp(-(d - vach) / 2.6))[..., None]
    T.phu(long, np.clip(c, 0, 1))
    if k.get('chi'):                              # chỉ kim loại mảnh chạy trong lòng
        tren, _, _, sang, _ = bo.chat[k.get('chat_chi', k['chat'])]
        T.phu(np.clip(1.1 - np.abs(d - vach - k['chi']) * 1.5, 0, 1) * long * .9, tren * .75 + sang * .25)
    for ben, ds in ((1, k['trai']), (-1, k.get('phai', k['trai']))):
        for v in ds:
            bo.dat(T, v, np.array([[ben, 0, x0 if ben > 0 else W - x0], [0, 1, y0]], float), 1., k['chat'])
    o, t = T.anh(), dau + x0
    o[:, t:t + giua] = o[:, t + giua // 2:t + giua // 2 + 1]
    ys, xs = (np.flatnonzero((o[..., 3] > .02).any(i)) for i in (1, 0))
    o, a, b = o[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1], xs[0], W - 1 - xs[-1]
    chu = k['chu'] if isinstance(k['chu'], list) else [k['chu']] * 2
    return Image.fromarray(np.uint8(o * 255 + .5)), dict(trai=int(t - a), phai=int(t - b), chu=[int(chu[0] + x0 - a), int(chu[1] + x0 - b)], tam=int(y0 - ys[0]))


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


def khung_ve(style, ch):
    """Trả lần lượt (tên, ảnh RGBA, số đo ghi vào nhan.json). ch là cau-hinh/nhan-ten.json."""
    ve = json.loads((style / 'cau-hinh/hinh-ve.json').read_bytes())
    for ten, k in ve['khung'].items():
        im, d = khung(BoNet(ve), k)
        yield ten, im, {**d, 'cao': im.height / ch['ti_le'], 'muc': k['muc_bac']}
    for ten, cao in (('thanh_hp', 40), ('thanh_mp', 32)):
        im, n, lan = ve_thanh(cao)
        yield ten, im, {'trai': n, 'phai': n, 'chu': [0, 0], 'tam': cao / 2, 'cao': cao / ch['ti_le'], 'lan': lan}
    # ruột thanh: dải trắng có bóng để nhuộm màu theo quan hệ; bong: vệt sáng trắng phủ lên trên
    y = np.linspace(0, 1, 16)
    yield 'ruot', dai(1 - .38 * np.clip(y - .45, 0, 1) / .55, np.ones(16)), {}
    yield 'bong', dai(np.ones(16), .62 * np.exp(-((y - .22) / .14) ** 2)), {}
