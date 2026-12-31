#!/usr/bin/env python3
"""Dựng hai tấm của thẻ chi tiết vật phẩm trong nguon/tam/chung/ cho cat.py cắt: `the_vat_pham` và `muc_the`.
khung.png (khung, dải chéo, hai dãy núi) và bieu-tuong.png (15 biểu tượng nét mực trên nền trắng) là hình vẽ gốc; viên nhãn, dải nền, ô giá vẽ bằng lệnh.
Số đo ghi theo điểm hiện trên khung 2230x1080, hình xuất gấp K lần. Chạy: python ThuyMac/nguon/the/dung_tam.py"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

O = Path(__file__).resolve().parent
RA = O.parent / 'tam/chung'
K = 1.5
GIAY, MUC = (244, 233, 216), (35, 40, 45)
KHUNG = (105, 107, 727, 498)            # trái, trên, phải, dưới của từng hình trong khung.png
NUI_TUYET, NUI_GIAY = (60, 600, 752, 880), (850, 600, 1495, 860)
DAI = (1040, 200, 1250, 380)            # đoạn giữa dải chéo, để lấy vân vải
px = lambda v: round(v * K)


def anh(a):
    return Image.fromarray(np.uint8(np.clip(a, 0, 255) + .5))


def doc(hop):
    A = np.asarray(Image.open(O / 'khung.png').convert('RGBA').crop(hop)).astype(np.float32)
    A[..., 3] = np.clip((A[..., 3] - 14) / (244 - 14), 0, 1) * 255   # bỏ quầng mờ quanh món
    return A


def co(A, w, h):
    """Đổi cỡ với màu nhân alpha để mép không ám màu nền."""
    a = A[..., 3:] / 255
    B = np.dstack([np.asarray(Image.fromarray((A[..., k:k + 1] * (a if k < 3 else 1))[..., 0]).resize((w, h), Image.LANCZOS)) for k in range(4)])
    al = np.clip(B[..., 3:], 0, 255)
    return np.dstack([np.clip(np.where(al > 0, B[..., :3] * 255 / np.maximum(al, 1), 0), 0, 255), al])


def chong(nen, A, x, y):
    """Đặt A (RGBA) lên nền (RGBA) tại x, y."""
    h, w = A.shape[:2]
    v = nen[y:y + h, x:x + w]
    A = A[:v.shape[0], :v.shape[1]]
    a, b = A[..., 3:] / 255, v[..., 3:] / 255
    r = a + b * (1 - a)
    v[..., :3] = np.where(r > 0, (A[..., :3] * a + v[..., :3] * b * (1 - a)) / np.maximum(r, 1e-6), 0)
    v[..., 3:] = r * 255


def nhieu(h, w, s, hat=447):
    n = nd.gaussian_filter(np.random.default_rng(hat).standard_normal((h, w)), s, mode='wrap')
    return (n / n.std())[..., None].astype(np.float32)


def phu(w, h, ve, s=8):
    """Độ phủ 0..1 của hình do `ve(d, s)` vẽ, khử răng cưa bằng cách vẽ to s lần."""
    m = Image.new('L', (w * s, h * s), 0)
    ve(ImageDraw.Draw(m), s)
    return np.asarray(m.resize((w, h), Image.BOX)).astype(np.float32)[..., None] / 255


def mang(w, h, trong, vien, mau, mau_vien):
    """Hình đặc màu `mau` có viền: `vien` là hình ngoài, `trong` là phần ruột."""
    f, t = phu(w, h, vien), phu(w, h, trong)
    c = np.array(mau_vien, np.float32) * (1 - t) + np.asarray(mau, np.float32) * t
    return np.dstack([np.broadcast_to(c, (h, w, 3)), f * 255])


def the_khung(canh=600):
    """Trả (viền kèm giấy, riêng viền). Khung thẳng tuyệt đối giữa các góc để kéo giãn không gợn: đoạn giữa mỗi cạnh lấy một lát cắt trung vị."""
    goc = doc(KHUNG)
    q = goc[..., 3] > 100
    y, x = np.flatnonzero(q.any(1)), np.flatnonzero(q.any(0))
    goc = goc[y[0]:y[-1] + 1, x[0]:x[-1] + 1]
    s = .78
    w, h = round(goc.shape[1] * s), round(goc.shape[0] * s)
    A = co(goc, w, h)
    g = 74
    V = np.zeros((canh, canh, 4), np.float32)
    for y, yy in ((slice(0, g), slice(0, g)), (slice(-g, None), slice(-g, None))):
        for x, xx in ((slice(0, g), slice(0, g)), (slice(-g, None), slice(-g, None))):
            V[y, x] = A[yy, xx]
    giua = lambda B, truc: np.median(B, truc, keepdims=True)
    x, y = slice(w // 3, 2 * w // 3), slice(h // 3, 2 * h // 3)
    V[:g, g:-g], V[-g:, g:-g] = giua(A[:g, x], 1), giua(A[-g:, x], 1)
    V[g:-g, :g], V[g:-g, -g:] = giua(A[y, :g], 0), giua(A[y, -g:], 0)
    H = 8                                                                                # hòa góc vào cạnh
    f = np.linspace(0, 1, H, dtype=np.float32)
    for a in (0, 1):
        V = V.swapaxes(0, 1)
        for d in (V, V[::-1]):
            d[g - H:g, :g] = d[g - H:g, :g] * (1 - f[:, None, None]) + d[g:g + 1, :g] * f[:, None, None]
            d[g - H:g, -g:] = d[g - H:g, -g:] * (1 - f[:, None, None]) + d[g:g + 1, -g:] * f[:, None, None]
    # giấy: lấp phần trong khung, mép hơi sậm, vân mịn không hướng
    dac = V[..., 3] > 100
    mang_, _ = nd.label(np.pad(~dac, 1, constant_values=True))       # mọi mảng trống thông ra ngoài khung
    ngoai = nd.binary_dilation((mang_ == mang_[0, 0])[1:-1, 1:-1], iterations=3)
    m = nd.gaussian_filter(np.float32(~ngoai), .7)[..., None]
    k = np.arange(canh) + .5
    le = np.minimum(k, canh - k)
    xa = np.minimum(le[:, None], le[None, :])[..., None]
    mep = np.clip(1 - (xa - 16) / 60, 0, 1) ** 2
    giay = np.array(GIAY, np.float32) - mep * np.array([16, 22, 30]) + nhieu(canh, canh, 1.2) * np.clip((xa - 80) / 40, 0, 1)   # mép không vân, kéo dài khỏi thành sọc
    P = np.dstack([giay, m * 255])
    chong(P, V, 0, 0)
    return P, V


def the_dau(w=1164, h=330):
    y = np.linspace(0, 1, h, dtype=np.float32)[:, None, None]
    c = np.array([19, 30, 45], np.float32) * (1 - y) + np.array([45, 73, 105], np.float32) * y
    x = np.arange(w, dtype=np.float32)[None, :, None]
    van = nhieu(h, w, 26, 3) * 2.2 + nhieu(h, w, 5, 4) * 1.1 + nhieu(h, w, .8, 6) * .8
    c = np.broadcast_to(c, (h, w, 3)) + van
    c = c * (1 - .22 * np.clip(1 - np.minimum(x, w - x) / 60, 0, 1) ** 2)
    A = np.dstack([c, np.full((h, w), 255, np.float32)])
    N = doc(NUI_TUYET)
    N = co(N, 430, round(430 * N.shape[0] / N.shape[1]))
    n, m = N.shape[:2]
    sang = N[..., :3].mean(-1, keepdims=True) / 255                 # đổi sang nét trắng xanh trên mực, mây trắng thành trong
    chan = np.clip((n - np.arange(n)) / (n * .42), 0, 1)[:, None, None]
    trai = np.clip(np.arange(m) / (m * .35), 0, 1)[None, :, None]
    M = np.dstack([np.array([58, 82, 108]) * (1 - sang) * 1.0 + np.array([206, 217, 224]) * sang, N[..., 3:] * chan ** .8 * trai * .8])
    chong(A, M, w - m + 24, h - n + 18)
    A[-3:, :, :3] = np.array([[222, 189, 128]] * 1)                 # vạch vàng mảnh sát mép dưới
    A[-5:-3, :, :3] *= .55
    return A


def the_nui(w=450, h=225):
    """Núi mờ: nét xám ấm, chỗ sáng trong suốt. Màu đã nhạt sẵn cho nền giấy."""
    N = doc(NUI_GIAY)
    N = co(N, w - 2, round((w - 2) * N.shape[0] / N.shape[1]))
    toi = 1 - nd.gaussian_filter(N[..., :3].mean(-1), .5) / 255
    n, m = toi.shape
    f = np.clip(np.minimum(np.arange(m), m - 1 - np.arange(m)) / 60, 0, 1)[None] * np.clip((n - np.arange(n)) / 70, 0, 1)[:, None]
    a = np.clip(toi * 4.2 - .15, 0, 1) * N[..., 3] / 255 * f
    V = np.zeros((h, w, 4), np.float32)
    V[..., :3] = (209, 201, 188)
    V[h - n if n < h else 0:, 1:1 + m, 3] = (a * 255)[max(0, n - h):]
    return V


def the_hien_tai(c=225):
    """Dải chéo 45 độ, tâm đi qua (55, 55) điểm, hai đầu cắt theo mép thẻ và gập mũi nhọn."""
    t, r = 55 * 2 * K, 66 * 2 ** .5 / 2
    a, b = t - r, t + r
    v = 3 * 2 ** .5                                                 # độ dày viền vàng đo theo trục
    than = [(a, 0), (b, 0), (0, b), (0, a)]
    gap = [[(b, 0), (c, 0), (b - 26, 26)], [(0, b), (0, c), (26, b - 26)]]
    P = lambda d, s, q, m: d.polygon([(x * s, y * s) for x, y in q], fill=m)
    g = doc(DAI)[..., :3]
    vai = np.asarray(anh(g).rotate(-45, expand=False).crop((75, 60, 135, 120)).resize((c, c), Image.BICUBIC)).astype(np.float32)
    vai = vai.mean((0, 1)) * .92 + (vai - vai.mean((0, 1))) * .6
    y, x = np.mgrid[:c, :c]
    vai = vai * (1.08 - .28 * np.clip((x + y - a) / (b - a), 0, 1))[..., None]
    vang = np.array([224, 187, 117], np.float32) * (1 + .10 * np.sin((x - y) / 23.))[..., None]
    toi = np.array([14, 24, 31], np.float32)
    A = np.zeros((c, c, 4), np.float32)
    f = phu(c, c, lambda d, s: [P(d, s, q, 255) for q in gap])
    chong(A, np.dstack([np.broadcast_to(toi, (c, c, 3)), f * 255]), 0, 0)
    def vien_gap(d, s):
        d.line([(b * s, s * 1.5), (c * s, s * 1.5)], fill=255, width=3 * s)
        d.line([(s * 1.5, b * s), (s * 1.5, c * s)], fill=255, width=3 * s)
        d.line([((c - 1) * s, 0), ((b - 26) * s, 26 * s)], fill=255, width=3 * s)
        d.line([(0, (c - 1) * s), (26 * s, (b - 26) * s)], fill=255, width=3 * s)
    chong(A, np.dstack([vang * .82, phu(c, c, vien_gap) * f * 255]), 0, 0)
    chong(A, np.dstack([vai, phu(c, c, lambda d, s: P(d, s, than, 255)) * 255]), 0, 0)
    def vien(d, s):
        for p in (a, b - v):
            P(d, s, [(p, 0), (p + v, 0), (0, p + v), (0, p)], 255)
    chong(A, np.dstack([vang, phu(c, c, vien) * 255]), 0, 0)
    return A


def vien_tron(w, h, day, mau, mau_vien, r=None):
    r = h / 2 if r is None else r
    ve = lambda t: lambda d, s: d.rounded_rectangle((t * s, t * s, (w - t) * s - 1, (h - t) * s - 1), (r - t) * s, fill=255)
    return mang(w, h, ve(day), ve(0), mau, mau_vien)


def the_nhan():
    w, h = px(120), px(44)
    y = np.linspace(0, 1, h)[:, None, None]
    return vien_tron(w, h, 2, np.array([248, 240, 226]) * (1 - y) + np.array([241, 229, 210]) * y, (190, 172, 140))


def the_nhan_loai():
    w, h = px(120), px(44)
    y = np.linspace(0, 1, h)[:, None, None]
    A = vien_tron(w, h, 2.4, np.array([63, 126, 105]) * (1 - y) + np.array([40, 94, 78]) * y, (196, 178, 132))
    return A


def the_dai_muc():
    w, h = px(300), px(42)
    A = vien_tron(w, h, 0, (209, 202, 191), (209, 202, 191))
    x = np.arange(w)
    doc_ = np.clip(1.12 - .35 * np.abs(np.linspace(-1, 1, h)) ** 3, 0, 1)[:, None]
    f = np.clip(1 - (x - px(40)) / (w - px(40)), 0, 1)
    k = nd.gaussian_filter(A[..., 3], 1.2) * doc_ * (f * f * (3 - 2 * f))
    A[..., 3] = np.maximum(k, (A[..., 3] > 0) * 1.)                  # chừa mép phải để giữ đúng bề rộng khi cắt
    A[..., :3] = (209, 202, 191)
    return A


def the_so_sanh():
    c = px(64)
    y = np.linspace(0, 1, c)[:, None, None]
    return vien_tron(c, c, 1.6, np.array([228, 232, 203]) * (1 - y) + np.array([222, 228, 196]) * y, (201, 208, 168), px(8))


def the_gia():
    """Viên có bốn góc khuyết lượn, hai đầu tròn."""
    w, h = px(200), px(60)
    def hinh(t):
        def ve(d, s):
            u = px(11)
            d.rectangle(((u * 2) * s, t * s, (w - u * 2) * s, (h - t) * s - 1), fill=255)
            d.rounded_rectangle((t * s, (u + t) * s, (w - t) * s, (h - u - t) * s), (h / 2 - u) * s * .98, fill=255)
            r = u * 1.25 - t
            for x in (u * 2.05, w - u * 2.05):
                for y in (u * 1.25, h - u * 1.25):
                    d.ellipse(((x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s), fill=255)
            d.rectangle(((u * 1.4) * s, (u * 1.25) * s, (w - u * 1.4) * s, (h - u * 1.25) * s), fill=255)
        return ve
    y = np.linspace(0, 1, h)[:, None, None]
    return mang(w, h, hinh(1.8), hinh(0), np.array([243, 226, 196]) * (1 - y) + np.array([234, 213, 178]) * y, (205, 176, 126))


def bieu_tuong(o=160):
    """Nét đen trên nền trắng thành nét mực nền trong."""
    a = np.asarray(Image.open(O / 'bieu-tuong.png').convert('L')).astype(np.float32)
    A = np.dstack([np.broadcast_to(np.float32(MUC), (*a.shape, 3)), np.clip((205 - a) / 150, 0, 1) * 255])
    return A


def xep(ds, cot, ten, dem=48):
    """Xếp món vào lưới đều ô, mỗi món giữa ô."""
    w, h = max(a.shape[1] for a in ds) + dem, max(a.shape[0] for a in ds) + dem
    V = np.zeros((h * -(-len(ds) // cot), w * cot, 4), np.float32)
    for i, a in enumerate(ds):
        y, x = i // cot * h + (h - a.shape[0]) // 2, i % cot * w + (w - a.shape[1]) // 2
        V[y:y + a.shape[0], x:x + a.shape[1]] = a
    V[V[..., 3] == 0] = 0
    anh(V).save(RA / f'{ten}.png', optimize=True)


if __name__ == '__main__':
    xep([*the_khung(), the_dau(), the_nui(), the_hien_tai(), the_nhan(), the_nhan_loai(), the_dai_muc(), the_so_sanh(), the_gia()], 4, 'the_vat_pham')
    anh(bieu_tuong()).save(RA / 'muc_the.png', optimize=True)
