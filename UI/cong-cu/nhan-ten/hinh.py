"""Bộ nét vẽ dùng chung cho mọi style: nét bút, đường xoắn, cánh, ngọc, vát cạnh, vân kim loại. Hình dáng và chất liệu lấy từ cấu hình của style."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd


def rgb(s):
    return np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)]) / 255


def cong(P, n=14):
    """Đường cong đi qua các điểm."""
    P, R = np.array(P, float), []
    for i in range(len(P) - 1):
        a, b, c, e = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        t = np.linspace(0, 1, n, endpoint=False)[:, None]
        R.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3))
    return np.concatenate(R + [P[-1:]])


def xoan(cx, cy, r, vong, goc, chieu=1):
    """Đường xoắn từ ngoài vào tâm."""
    t = np.linspace(0, 1, int(40 * vong) + 8)
    a = np.radians(goc) + chieu * t * vong * 2 * np.pi
    k = r * (1 - t) ** .8 * .86 + r * .14
    return np.stack([cx + k * np.cos(a), cy + k * np.sin(a)], 1)


def canh(x, y, goc, dai, rong, bau=.8):
    """Cánh hoa hoặc lá: gốc ở (x, y), mũi hướng theo góc (0 là lên trên)."""
    t = np.linspace(0, 1, 40)
    r = rong * np.sin(np.pi * t ** bau) ** .9
    p = np.concatenate([np.stack([r, -dai * t], 1), np.stack([-r, -dai * t], 1)[::-1]])
    c, s = np.cos(np.radians(goc)), np.sin(np.radians(goc))
    return p @ np.array([[c, s], [-s, c]]) + [x, y]


class Tranh:
    """Bức vẽ w x h đơn vị, dựng lớn gấp S lần rồi thu lại."""

    def __init__(self, w, h, S=2, nham=0., hat=5, net_vien=2.2, vat=5, mem=.19, giua=None):
        self.w, self.h, self.S = w, h, S
        self.c, self.a = np.zeros((h * S, w * S, 3)), np.zeros((h * S, w * S))
        self.net_vien, self.vat, self.mem = net_vien, vat, mem
        # nhiễu lặng dần về đoạn giữa để kéo ngang không lộ vệt nối
        self.nhat = np.clip((np.abs(np.arange(w * S) / S - w / 2) - giua / 2) / 30, 0, 1) if giua else np.ones(w * S)
        rng = np.random.default_rng(hat)
        on = lambda *s: self.lang((lambda v: v / v.std())(nd.gaussian_filter(rng.normal(size=(h * S, w * S)), s)))
        self.on = on
        self.lech = (on(3 * S, 3 * S) * nham * S, on(3 * S, 3 * S) * nham * S) if nham else None   # tay run nhẹ ở mép
        self.van = on(.5 * S, 5 * S) * .6 + on(3 * S, 9 * S) * .6                                 # vân cọ kéo ngang

    def lang(self, v):
        g = v.shape[1] // 2
        return v * self.nhat + v[:, g:g + 1] * (1 - self.nhat)

    def mat(self, ds):
        i = Image.new('L', (self.w * self.S, self.h * self.S))
        for p in ds:
            ImageDraw.Draw(i).polygon([(x * self.S, y * self.S) for x, y in p], fill=255)
        return self.run(np.asarray(i) > 127)

    def but(self, diem, day):
        """Nét bút có bề dày thay đổi theo từng điểm."""
        i, S = Image.new('L', (self.w * self.S, self.h * self.S)), self.S
        v = ImageDraw.Draw(i)
        for (x0, y0), (x1, y1), r0, r1 in zip(diem[:-1], diem[1:], day[:-1], day[1:]):
            n = int(max(2, np.hypot(x1 - x0, y1 - y0) * S / 2))
            for t in np.linspace(0, 1, n):
                x, y, r = (x0 + (x1 - x0) * t) * S, (y0 + (y1 - y0) * t) * S, max(.6, (r0 + (r1 - r0) * t) * S)
                v.ellipse([x - r, y - r, x + r, y + r], fill=255)
        return self.run(np.asarray(i) > 127)

    def run(self, m):
        if self.lech is None:
            return m
        y, x = np.mgrid[:m.shape[0], :m.shape[1]]
        return nd.map_coordinates(m.astype(float), [y + self.lech[0], x + self.lech[1]], order=1) > .5

    def phu(self, m, c):
        m = np.asarray(m, float)
        self.c = self.c * (1 - m[..., None]) + c * m[..., None]
        self.a = np.maximum(self.a, m)

    def vien(self, m, mau, day):
        self.phu(np.clip((day + .5) * self.S - nd.distance_transform_edt(~m), 0, 1), mau)

    def khoi(self, m, tren, duoi, vien, sang, cu=0., day=None, vat=None):
        """Một mảnh nổi: viền mực, chuyển màu, vát cạnh sáng từ trên trái, vân cọ. cu: độ cũ của kim loại."""
        S, day, vat = self.S, self.net_vien if day is None else day, vat or self.vat
        if not m.any():
            return
        self.vien(m, vien, day)
        d = nd.distance_transform_edt(m) / S
        gy, gx = np.gradient(nd.gaussian_filter(np.minimum(d, vat), vat * self.mem * S))
        L = np.clip(.5 + (gy * 1.3 + gx * .5) * .27 * S, 0, 1)[..., None]
        y = np.flatnonzero(m.any(1))
        k = np.clip((np.arange(self.h * S) - y[0]) / max(1, y[-1] - y[0]), 0, 1)[:, None, None]
        c = (tren * (1 - k) + duoi * k) * (.68 + .46 * L)
        c = c * (1 + self.van[..., None] * .16 * cu)
        c = c + (sang - c) * np.clip((L - .7) / .3, 0, 1) * .7
        c = c + (sang - c) * (np.exp(-((d - vat * .25) / (vat * .14)) ** 2) * (.85 - .45 * cu))[..., None]
        self.phu(m, np.clip(c, 0, 1))

    def khac(self, m, toi, sang):
        """Nét khắc chìm: vệt tối và ánh sáng hắt ngay bên dưới."""
        m = nd.gaussian_filter(m.astype(float), .25 * self.S) * (self.a > .5)
        duoi = np.clip(nd.shift(m, (.7 * self.S, .35 * self.S), order=1) - m, 0, 1)
        self.phu(duoi * .75 * (self.a > .5), sang)
        self.phu(m * .8, toi)

    def ngoc(self, cx, cy, rx, ry, mau, vien=np.array([.2, .07, .02])):
        y, x = np.mgrid[:self.h * self.S, :self.w * self.S] / self.S
        r = np.abs(x - cx) / rx + np.abs(y - cy) / ry
        self.phu(r < 1.4, vien)
        self.phu(r < 1.27, np.array([1, .96, .78]) * np.clip(1.25 - (y - cy + ry)[..., None] / (3 * ry), .5, 1))
        mat = np.where(x < cx, np.where(y < cy, 1.25, .8), np.where(y < cy, .95, .5))[..., None]
        den = np.clip(1 - np.hypot(x - cx + rx * .3, y - cy + ry * .35) / (rx * .5), 0, 1)[..., None]
        self.phu(r < 1, np.clip(np.array(mau) * mat + .3 * den, 0, 1))

    def chau(self, cx, cy, r, mau, vien=np.array([.07, .05, .06])):
        """Viên ngọc tròn."""
        y, x = np.mgrid[:self.h * self.S, :self.w * self.S] / self.S
        d = np.hypot(x - cx, y - cy)
        self.phu(np.clip((r + 2.2 - d) * self.S, 0, 1), vien)
        s = np.clip(1 - np.hypot(x - cx + r * .3, y - cy + r * .38) / (r * 1.5), 0, 1)[..., None]
        c = mau * (.35 + .95 * s) + np.clip((s - .72) / .16, 0, 1) * .75
        c = c + mau * .5 * np.clip(1 - np.abs(d - r * .78) / (r * .2), 0, 1)[..., None] * (y > cy)[..., None]
        self.phu(np.clip((r - d) * self.S, 0, 1), np.clip(c, 0, 1))

    def anh(self):
        """Ảnh RGBA 0..1, màu chưa nhân alpha."""
        S = self.S
        o = np.dstack([self.c * self.a[..., None], self.a]).reshape(self.h, S, self.w, S, 4).mean((1, 3))
        o[..., :3] /= np.maximum(o[..., 3:], 1e-4)
        return o.clip(0, 1)


class BoNet:
    """Vẽ các nét khai trong hinh-ve.json lên một bức vẽ."""

    def __init__(self, ch):
        self.chat = {k: [rgb(m) for m in v[:4]] + [v[4]] for k, v in ch['chat_lieu'].items()}
        self.ngoc = {k: rgb(v) for k, v in ch['ngoc'].items()}
        self.hinh = ch['hoa_tiet']

    def ve(self, T, net, chat, M, co):
        """M: ma trận 2x3 từ toạ độ của hoạ tiết sang bức vẽ; co: hệ số cỡ."""
        doi = lambda p: np.asarray(p, float) @ M[:, :2].T + M[:, 2]
        chat_nay = self.chat[chat]
        tren, duoi, vien, sang, cu = chat_nay
        for x in net:
            loai = x[0]
            if loai == 'net':                     # [net, điểm, nửa bề dày, chỗ dày nhất]
                p = doi(cong(x[1]))
                s = np.linspace(0, 1, len(p))
                T.khoi(T.but(p, x[2] * co * np.sin(np.pi * s ** (np.log(.5) / np.log(x[3]))).clip(0) ** .8), *chat_nay)
            elif loai == 'xoan':                  # [xoan, x, y, bán kính, số vòng, góc đầu, nửa bề dày, chiều]
                p = doi(xoan(*x[1:6], x[7]))
                s = np.linspace(0, 1, len(p))
                T.khoi(T.but(p, x[6] * co * (np.minimum(1, s * 5 + .25) * (1 - .45 * s))), *chat_nay)
            elif loai == 'canh':                  # [canh, x, y, góc, dài, nửa rộng]
                T.khoi(T.mat([doi(canh(*x[1:6]))]), *chat_nay)
            elif loai == 'manh':                  # [manh, đoạn, đoạn...]: đa giác ghép từ các đoạn cong, gãy góc ở chỗ nối
                T.khoi(T.mat([doi(np.concatenate([cong(d) for d in x[1:]]))]), *chat_nay)
            elif loai == 'goc':                   # [goc, điểm]: đa giác cạnh thẳng
                T.khoi(T.mat([doi(x[1])]), *chat_nay)
            elif loai == 'khac':                  # [khac, điểm, nửa bề dày]
                p = doi(cong(x[1]))
                T.khac(T.but(p, np.full(len(p), x[2] * co)), vien * .8 + duoi * .2, sang)
            elif loai == 'ngoc':                  # [ngoc, x, y, rx, ry, màu]
                T.ngoc(*doi([x[1:3]])[0], x[3] * co, x[4] * co, self.ngoc[x[5]], vien)
            elif loai == 'chau':                  # [chau, x, y, r, màu]
                T.chau(*doi([x[1:3]])[0], x[3] * co, self.ngoc[x[4]])
            elif loai == 'hinh':                  # [hinh, tên, x, y, cỡ, góc, chất liệu, lật]
                self.dat(T, x[1:], M, co, chat)

    def dat(self, T, x, M=np.eye(2, 3), co=1., chat=None):
        ten, dx, dy, k, goc = x[:5]
        c, s = np.cos(np.radians(goc)) * k, np.sin(np.radians(goc)) * k
        lat = -1 if len(x) > 6 and x[6] else 1
        A = np.array([[c * lat, -s, dx], [s * lat, c, dy]])
        N = np.column_stack([M[:, :2] @ A[:, :2], M[:, :2] @ A[:, 2] + M[:, 2]])
        self.ve(T, self.hinh[ten], (x[5] if len(x) > 5 and x[5] else chat), N, co * k)
