#!/usr/bin/env python3
"""Dựng hình cho quan hàm từ cấu hình: quan_ham.py UI/<Style>. Đọc cau-hinh/quan-ham.json và font Title, ghi asset/nhan-ten/quan-ham.png (chữ dạng khoảng cách và vật trang trí), quan-ham.json, nhieu.png. Đổi tên bậc hay font thì chạy lại. Cần pillow numpy scipy."""
import heapq, json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

CO = 300           # cỡ chữ lúc dựng; mọi khoảng cách tính theo cỡ này
THU = .26          # thu lại khi cất vào atlas
LAN = 96           # khoảng cách tối đa ghi trong ảnh
DV = 800 / 1141    # đổi px lúc dựng sang đơn vị của quan-ham.json


def rgb(s):
    return np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)]) / 255


def chu(ten, tep_font):
    """R khoảng cách tới nét, G thứ tự hiện theo nét bút, B như G nhưng mềm, cho quầng sáng."""
    f = ImageFont.truetype(str(tep_font), CO * 2)
    b = f.getbbox(ten)
    le = 76
    W, H = 4 * -(-(b[2] - b[0] + 4 * le) // 8), 512
    im = Image.new('L', (W * 2, H * 2))
    ImageDraw.Draw(im).text((W - (b[0] + b[2]) / 2, H - 520), ten, font=f, fill=255)   # chân chữ cố định cho mọi tên
    m = np.asarray(im) > 127
    assert not (m[0].any() or m[-1].any() or m[:, 0].any() or m[:, -1].any()), f'{ten}: chữ tràn ô'
    d = (nd.distance_transform_edt(m) - nd.distance_transform_edt(~m)) / 2
    d = d.reshape(H, 2, W, 2).mean((1, 3))
    net = d > 0
    lab, n = nd.label(net)
    dist, T = np.full((H, W), np.inf), np.zeros((H, W))
    xs = np.flatnonzero(net.any(0))
    for i, o in enumerate(nd.find_objects(lab)):
        q = lab == i + 1
        y, x = np.nonzero(q)
        k = np.argmin(x + y * .6)
        dist[y[k], x[k]] = 0
        hang = [(0., y[k], x[k])]
        while hang:
            c, y, x = heapq.heappop(hang)
            if c > dist[y, x]:
                continue
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    Y, X = y + dy, x + dx
                    if 0 <= Y < H and 0 <= X < W and q[Y, X] and c + 1.2 < dist[Y, X]:
                        dist[Y, X] = c + (1.414 if dy and dx else 1)
                        heapq.heappush(hang, (dist[Y, X], Y, X))
        T[q] = np.clip((o[1].start - xs[0]) / (xs[-1] - xs[0]), 0, 1) * .62 + dist[q] / 900 * .38
    T = np.clip(T / T.max(), 0, 1)
    gan = nd.distance_transform_edt(~net, return_distances=False, return_indices=True)
    T = T[tuple(gan)]
    a = np.dstack([np.clip(d / LAN * .5 + .5, 0, 1), T, nd.gaussian_filter(T, 26), np.ones_like(T)])
    ys = np.flatnonzero(net.any(1))
    y0, y1 = max(0, ys[0] - le), min(H, ys[-1] + le)
    x0, x1 = max(0, xs[0] - le), min(W, xs[-1] + le)
    a = a[y0:y1, x0:x1]
    w, h = round((x1 - x0) * THU), round((y1 - y0) * THU)
    kenh = [np.asarray(Image.fromarray(np.float32(a[..., i])).resize((w, h), Image.BOX)) for i in range(4)]
    # gốc: giữa chữ theo chiều ngang, 256 theo chiều dọc
    tam = (xs[0] + xs[-1]) / 2
    return np.dstack(kenh), dict(rong=round(float(xs[-1] - xs[0]) * DV, 1), hop=[round(float(v) * DV, 1) for v in (x0 - tam, y0 - H / 2, x1 - x0, y1 - y0)])


def cong(P, n=14):
    P, R = np.array(P, float), []
    for i in range(len(P) - 1):
        a, b, c, e = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for t in np.linspace(0, 1, n, endpoint=False):
            R.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3))
    return np.array(R + [P[-1]])


class Tranh:
    """Vẽ vật trang trí bằng đa giác, vát cạnh theo khoảng cách tới mép. Bản tạm, chờ hình vẽ thật."""
    S = 2

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.c, self.a = np.zeros((h * 2, w * 2, 3)), np.zeros((h * 2, w * 2))

    def mat(self, ds):
        i = Image.new('L', (self.w * 2, self.h * 2))
        for p in ds:
            ImageDraw.Draw(i).polygon([(x * 2, y * 2) for x, y in p], fill=255)
        return np.asarray(i) > 127

    def phu(self, m, c):
        m = np.asarray(m, float)
        self.c = self.c * (1 - m[..., None]) + c * m[..., None]
        self.a = np.maximum(self.a, m)

    def khoi(self, ds, tren, duoi, vien, sang, day=5, vat=16):
        m = self.mat(ds)
        d = nd.distance_transform_edt(m) / 2
        self.phu(nd.binary_dilation(m, iterations=day), vien)
        gy, gx = np.gradient(nd.gaussian_filter(np.minimum(d, vat), 3))
        L = np.clip(.5 + (gy * 1.3 + gx * .5) * .55, 0, 1)[..., None]
        y = np.flatnonzero(m.any(1))
        k = np.clip((np.arange(self.h * 2) - y[0]) / max(1, y[-1] - y[0]), 0, 1)[:, None, None]
        c = tren * (1 - k) + duoi * k
        c = c * (.72 + .4 * L) + (sang - c) * np.clip((L - .7) / .3, 0, 1) * .7
        c = c + (sang - c) * np.exp(-((d - 4) / 2.2) ** 2)[..., None] * .85
        self.phu(m, np.clip(c, 0, 1))

    def ngoc(self, cx, cy, rx, ry, mau):
        y, x = np.mgrid[:self.h * 2, :self.w * 2] / 2
        r = np.abs(x - cx) / rx + np.abs(y - cy) / ry
        self.phu(r < 1.34, np.array([.45, .15, .02]))
        self.phu(r < 1.26, np.array([1, .96, .78]) * np.clip(1.25 - (y - cy + ry)[..., None] / (3 * ry), .5, 1))
        mat = np.where(x < cx, np.where(y < cy, 1.25, .8), np.where(y < cy, .95, .5))[..., None]
        den = np.clip(1 - np.hypot(x - cx + rx * .3, y - cy + ry * .35) / (rx * .5), 0, 1)[..., None]
        self.phu(r < 1, np.clip(np.array(mau) * mat + .25 * den, 0, 1))

    def xuat(self, hao, cao):
        """Trả hình có quầng sáng, thu về chiều cao `cao`."""
        return them_quang(np.dstack([self.c * self.a[..., None], self.a]).reshape(self.h, 2, self.w, 2, 4).mean((1, 3)), hao, cao)


def them_quang(o, hao, cao):
    """Quầng sáng quanh vật trang trí, màu nhân sẵn alpha."""
    o = np.pad(o, ((60, 60), (60, 60), (0, 0)))
    m = (o[..., 3] > .5).astype(float)
    q = np.clip(nd.gaussian_filter(m, 7) + .9 * nd.gaussian_filter(m, 18), 0, 1) * .75
    y, x = np.mgrid[:o.shape[0], :o.shape[1]]
    q *= np.clip(np.minimum.reduce([x, y, o.shape[1] - 1 - x, o.shape[0] - 1 - y]) / 40, 0, 1)
    o = np.dstack([o[..., :3] + hao * (q * (1 - o[..., 3]))[..., None], o[..., 3] + q * (1 - o[..., 3]) * .45])
    w = round(o.shape[1] * cao / o.shape[0])
    return np.dstack([np.asarray(Image.fromarray(np.float32(o[..., i])).resize((w, cao), Image.LANCZOS)) for i in range(4)]).clip(0, 1)


def mien():
    T = Tranh(720, 460)
    lat = lambda p: [(720 - x, y) for x, y in p]
    giua = [*cong([(360, 18), (346, 62), (322, 104)]), *cong([(322, 104), (300, 116), (296, 140), (314, 158), (330, 160)]), *cong([(330, 160), (318, 196), (290, 232), (262, 262)]), (262, 330), (360, 352)]
    giua += lat(giua[::-1])
    canh = [*cong([(28, 78), (70, 118), (120, 136), (150, 150)]), *cong([(150, 150), (152, 176), (166, 204), (182, 216)]), *cong([(182, 216), (196, 190), (204, 166), (206, 140)]), *cong([(206, 140), (222, 196), (252, 236), (290, 262)]), (300, 340), *cong([(170, 336), (140, 250), (100, 170), (28, 78)])]
    de = [*cong([(136, 318), (230, 344), (300, 352), (360, 372)]), *cong([(360, 372), (420, 352), (490, 344), (584, 318)]), *cong([(590, 346), (610, 372)]), *cong([(610, 372), (500, 384), (420, 396), (360, 428)]), *cong([(360, 428), (300, 396), (220, 384), (110, 372)]), (130, 346)]
    vang = [rgb(s) for s in ('#ffe27a', '#ef8a14', '#782804', '#fff7c8')]
    for ds in ([canh, lat(canh)], [giua], [de]):
        T.khoi(ds, *vang)
    T.ngoc(360, 276, 34, 48, (.93, .12, .07))
    T.ngoc(360, 96, 11, 19, (1, .75, .3))
    for s in (-1, 1):
        T.ngoc(360 + s * 122, 278, 15, 22, (.95, .3, .06))
        T.ngoc(360 + s * 190, 254, 10, 16, (.95, .3, .06))
    return T.xuat(np.array([1, .5, .06]), 216)


def canh_sen(cx, cy, goc, dai, rong):
    t = np.linspace(0, 1, 40)
    r = rong * np.sin(np.pi * t ** .8) ** .9
    p = np.concatenate([np.stack([r, -dai * t], 1), np.stack([-r, -dai * t], 1)[::-1]])
    c, s = np.cos(goc), np.sin(goc)
    return [(cx + x * c - y * s, cy + x * s + y * c) for x, y in p]


def sen():
    T = Tranh(520, 380)
    vien, sang = rgb('#4a1290'), rgb('#ffffff')
    for goc, dai, rong, tren, duoi in ((1.32, 215, 36, '#d9a2ff', '#8a35e0'), (.98, 225, 44, '#e6b8ff', '#9a45ea'), (.62, 240, 50, '#efcaff', '#a855f2')):
        for s in (-1, 1):
            T.khoi([canh_sen(260, 318, s * goc, dai, rong)], rgb(tren), rgb(duoi), vien, sang, 4, 12)
    T.khoi([canh_sen(260, 322, 0, 285, 60)], rgb('#fbe6ff'), rgb('#b868f8'), vien, sang, 4, 12)
    for s in (-1, 1):
        T.khoi([canh_sen(260 + s * 14, 338, s * .42, 205, 48)], rgb('#fff0ff'), rgb('#c27cfa'), vien, sang, 4, 12)
        T.khoi([canh_sen(260 + s * 8, 342, s * 1.12, 150, 34)], rgb('#f5d8ff'), rgb('#a24cf0'), vien, sang, 4, 12)
    return T.xuat(np.array([.62, .2, 1]), 176)


def truc():
    """Nhánh trúc mọc từ dưới phải lên trên trái."""
    T = Tranh(460, 420)
    vien, sang = rgb('#06331d'), rgb('#f0ffd8')
    than = cong([(440, 405), (345, 320), (265, 225), (185, 120)], 20)
    d = np.gradient(than, axis=0)
    n = np.stack([-d[:, 1], d[:, 0]], 1) / np.hypot(*d.T)[:, None]
    day = np.linspace(6, 2, len(than))[:, None]
    T.khoi([[*map(tuple, than + n * day), *map(tuple, (than - n * day)[::-1])]], rgb('#9be08a'), rgb('#3c9a50'), vien, sang, 3, 6)
    for i, goc, dai in ((16, -1.75, 170), (18, -.55, 150), (30, -2.0, 190), (32, -.2, 185), (44, -1.55, 165), (46, .25, 170), (59, -.75, 150), (58, -1.3, 110)):
        x, y = than[min(i, len(than) - 1)]
        T.khoi([canh_sen(x, y, goc, dai, dai * .105)], rgb('#c9f59a'), rgb('#2f9a4c'), vien, sang, 3, 8)
    return T.xuat(np.array([.15, .85, .4]), 192)


def nhieu(n=256):
    f, ra = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n)), []
    for hat, c in ((1, 9), (2, 22), (3, 5)):
        p = np.fft.fft2(np.random.default_rng(hat).normal(size=(n, n))) * np.exp(-(f / c) ** 2) / (1 + f ** 1.1)
        p[0, 0] = 0
        v = np.fft.ifft2(p).real
        ra.append(np.clip(v / v.std() * .19 + .5, 0, 1))
    return Image.fromarray(np.uint8(np.dstack(ra) * 255))


def main(style):
    style = Path(style)
    ch, ra = json.loads((style / 'cau-hinh/quan-ham.json').read_bytes()), style / 'asset/nhan-ten'
    hinh, bang = {}, {'chu': {}, 'hinh': {}}
    for ten, b in ch['bac'].items():
        hinh[ten], bang['chu'][ten] = chu(b['chu'], style / 'asset/font/ChiTangBong-Title.ttf')
    for ten, ve, bac, cao in (('mien', mien, 'hoang_de', 216), ('sen', sen, 'thua_tuong', 176), ('truc', truc, 'thieu_khanh', 192)):
        tep = style / f'asset/nhan-ten/mon/qh_{ten}.png'      # có hình vẽ thật thì dùng, chưa có thì vẽ tạm
        if tep.exists():
            im = Image.open(tep).convert('RGBA')
            im = im.resize((round(im.width * 420 / im.height), 420), Image.LANCZOS)
            a = np.asarray(im) / 255.
            hinh[ten] = them_quang(np.dstack([a[..., :3] * a[..., 3:], a[..., 3]]), rgb(ch['bac'][bac]['mau']['hao']), cao)
        else:
            hinh[ten] = ve()
        bang['hinh'][ten] = {}
    # xếp hàng, hình cao trước
    W, x, y, hang, cho = 1024, 0, 0, 0, {}
    for ten in sorted(hinh, key=lambda t: (-hinh[t].shape[0], -hinh[t].shape[1])):
        h, w = hinh[ten].shape[:2]
        if x + w + 4 > W:
            x, y, hang = 0, y + hang, 0
        cho[ten] = (x + 2, y + 2)
        x, hang = x + w + 4, max(hang, h + 4)
    H = 4 * -(-(y + hang) // 4)
    A = np.zeros((H, W, 4))
    for ten, (x, y) in cho.items():
        h, w = hinh[ten].shape[:2]
        A[y:y + h, x:x + w] = hinh[ten]
        (bang['chu'] if ten in bang['chu'] else bang['hinh'])[ten]['o'] = [x, y, w, h]
    Image.fromarray(np.uint8(A * 255 + .5)).save(ra / 'quan-ham.png', optimize=True)
    nhieu().save(ra / 'nhieu.png', optimize=True)
    json.dump({'schema': 'kiemthe.ui.quan-ham.v1', 'atlas': [W, H], **bang, 'net': ch['net'], 'bac': ch['bac']}, open(ra / 'quan-ham.json', 'w'), ensure_ascii=False, separators=(',', ':'))
    print(f'quan-ham.png {W}x{H}', {t: v['rong'] for t, v in bang['chu'].items()})


if __name__ == '__main__':
    main(sys.argv[1])
