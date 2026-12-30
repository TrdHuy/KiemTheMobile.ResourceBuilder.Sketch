"""Tổng hợp và đo âm giao diện bằng thuật toán, không dùng mẫu thu. Mọi số ngẫu nhiên lấy từ seed trong cấu hình.

Khóa của từng loại lớp ghi ở README.md cùng thư mục.
"""
import math
import numpy as np

TAN_SO = 48000
CUA_SO = .2          # giây, cửa sổ đo độ to
XEP = (0, 1, -1, .5, -.5)   # độ lệch của biến thể 1, 2, 3... theo biên khai trong cấu hình


def he_so(db):
    return 10 ** (db / 20)


def mau(ms):
    return round(ms * TAN_SO / 1000)


def duong(diem, n):
    """Đường tần số: một số, hoặc [[ms, Hz], ...] nối theo thang log."""
    if isinstance(diem, (int, float)):
        return np.full(n, float(diem))
    ms, hz = zip(*diem)
    return np.exp(np.interp(np.arange(n) * 1000 / TAN_SO, ms, np.log(hz)))


def bao(vao, giu, tat):
    """Đường bao: vào theo nửa chu kỳ cosin, giữ, rồi tắt theo hàm mũ. `tat` là thời gian giảm 60 dB."""
    v, g, t = max(mau(vao), 1), mau(giu), mau(tat)
    return np.concatenate([.5 - .5 * np.cos(np.pi * np.arange(v) / v), np.ones(g), .001 ** (np.arange(t) / t)])


def loc(x, hz, q, kieu):
    """Bộ lọc biến trạng thái, tần số đổi theo từng mẫu mà không sinh tiếng tách."""
    hz = np.minimum(np.broadcast_to(hz, x.shape), .45 * TAN_SO)
    gs, k, ra, s1, s2 = np.tan(np.pi * hz / TAN_SO).tolist(), 1 / q, [], 0., 0.
    for v, g in zip(x.tolist(), gs):
        a = 1 / (1 + g * (g + k))
        v3 = v - s2
        v1 = a * (s1 + g * v3)
        v2 = s2 + g * v1
        s1, s2 = 2 * v1 - s1, 2 * v2 - s2
        ra.append(k * v1 if kieu == 'dai' else v2 if kieu == 'thap' else v - k * v1 - v2)
    return np.array(ra)


def pha(hz):
    return 2 * np.pi * np.cumsum(hz) / TAN_SO


def dao_dong(o, rng, cao):
    e = bao(*o['bao'])
    hz = duong(o['tan_so'], len(e)) * cao
    x = sum(np.sin(pha(hz * 2 ** (c / 1200))) for c in o.get('chum', [0]))
    if o.get('song') == 'tam_giac':
        x = 2 / np.pi * np.arcsin(np.sin(pha(hz)))
    return x * e


def nhieu(o, rng, cao):
    e = bao(*o['bao'])
    x = loc(rng.uniform(-1, 1, len(e)), duong(o['tan_so'], len(e)) * cao, o['q'], o.get('loc', 'dai'))
    if 'nham' in o:                                 # độ to rung ngẫu nhiên, như sợi lông cọ hay thớ giấy
        nhip, sau = o['nham']
        moc = rng.uniform(1 - sau, 1, len(e) * nhip // TAN_SO + 2)
        x *= np.interp(np.arange(len(e)) * nhip / TAN_SO, np.arange(len(moc)), moc)
    return x * e


def cong_huong(o, rng, cao):
    """Vật rắn bị gõ: mỗi dòng `mode` là [tỉ lệ tần số, mức dB, thời gian tắt ms]."""
    ra = np.zeros(mau(o.get('vao', 1) + max(m[2] for m in o['mode'])) + 2)
    for ti_le, db, tat in o['mode']:
        e = bao(o.get('vao', 1), 0, tat)
        lech = 2 ** (rng.uniform(-1, 1) * o.get('lech', 0) / 1200)
        ra[:len(e)] += he_so(db) * e * np.sin(pha(np.full(len(e), o['goc'] * ti_le * lech * cao)))
    return ra


def hat(o, rng, cao):
    """Nhiều hạt nhỏ rải trong khoảng thời gian: tiếng sột soạt (có `q`) hoặc chuông li ti (không có `q`)."""
    tu, den = o['khoang']
    ra = np.zeros(mau(den + sum(o['bao'])) + 2)
    for i in range(o['so']):
        cho = mau(tu + (den - tu) * (i + rng.uniform(0, .8)) / o['so'])
        e = bao(*o['bao']) * rng.uniform(.45, 1) * (1 - o.get('nhat_dan', 0) * i / o['so'])
        if 'q' in o:
            lo, hi = np.log(o['tan_so'])
            x = loc(rng.uniform(-1, 1, len(e)), np.exp(rng.uniform(lo, hi)), o['q'], 'dai')
        else:
            x = np.sin(pha(np.full(len(e), o['tan_so'][(i + rng.integers(2)) % len(o['tan_so'])] * cao)))
        ra[cho:cho + len(e)] += x * e
    return ra


LOP = {'dao_dong': dao_dong, 'nhieu': nhieu, 'cong_huong': cong_huong, 'hat': hat}


def dung(am, k, chung):
    """Biến thể thứ k (từ 1) của một âm, mảng PCM16."""
    seed, lech = [am['seed'], k], am.get('lech', {})
    rng, vi_tri = np.random.default_rng(seed), XEP[k - 1]
    cao = 2 ** (vi_tri * lech.get('cao_do', 0) / 1200)
    doan = []
    for o in am['lop']:
        x = LOP[o['loai']](o, rng, cao)
        db = o.get('muc', 0) + rng.uniform(-1, 1) * lech.get('muc', 0)
        cham = o.get('cham', 0) * (1 + rng.uniform(-1, 1) * lech.get('nhip', 0))
        doan.append((mau(cham), x * he_so(db) / abs(x).max()))
    y = np.zeros(max(c + len(x) for c, x in doan))
    for c, x in doan:
        y[c:c + len(x)] += x
    if am.get('bao_hoa'):                           # thêm bồi âm để loa nhỏ vẫn nghe được âm trầm
        y *= am['bao_hoa'] / abs(y).max()
        y = y / np.sqrt(1 + y * y)
    y = loc(loc(y, am.get('cat_tram', chung['cat_tram']), .7, 'cao'), am.get('cat_cao', chung['cat_cao']), .7, 'thap')
    het = np.flatnonzero(abs(y) > abs(y).max() * he_so(chung['cat_duoi']))[-1] + 1
    y = y[:min(het, mau(am['dai'][1] - chung['le']))]
    vao, ra = mau(chung['vao']), mau(chung['ra'])
    y[:vao] *= np.arange(vao) / vao
    y[-ra:] *= .5 + .5 * np.cos(np.pi * np.arange(1, ra + 1) / ra)
    y = np.concatenate([y, np.zeros(mau(chung['le']))])
    y *= he_so(round(chung['do_to'] - do_to(y), 2))  # làm tròn 0,01 dB để máy khác ra cùng byte
    return np.round(y * 32767).astype(np.int64)


# ---- đo ----

def _ham(b, a, w):
    z = np.exp(-1j * w)
    return (b[0] + b[1] * z + b[2] * z * z) / (1 + a[0] * z + a[1] * z * z)


def do_to(y):
    """Độ to lớn nhất trong cửa sổ 200 ms, trọng số K theo ITU-R BS.1770 ở 48 kHz. Âm ngắn hơn cửa sổ thì tính cả phần lặng."""
    n = 1 << math.ceil(math.log2(len(y) + TAN_SO // 5))
    w = 2 * np.pi * np.arange(n // 2 + 1) / n
    h = _ham((1.53512485958697, -2.69169618940638, 1.19839281085285), (-1.69065929318241, .73248077421585), w) \
        * _ham((1, -2, 1), (-1.99004745483398, .99007225036621), w)
    x = np.fft.irfft(np.fft.rfft(y, n) * h, n)
    nang = np.concatenate([[0], np.cumsum(x * x)])
    m = round(CUA_SO * TAN_SO)
    return -.691 + 10 * math.log10((nang[m:] - nang[:-m]).max() / m)


def do(y):
    """Các số đo của một âm, y trong khoảng -1..1."""
    pho = abs(np.fft.rfft(y, 1 << 16)) ** 2
    hz = np.fft.rfftfreq(1 << 16, 1 / TAN_SO)
    tong, bien = pho.sum(), abs(y)
    muot = np.sqrt(np.convolve(y * y, np.ones(mau(5)) / mau(5), 'same'))
    co = np.flatnonzero(muot > muot.max() * he_so(-20))
    return {
        'dai_ms': round(len(y) * 1000 / TAN_SO, 1),
        'dinh_dbfs': round(20 * math.log10(bien.max()), 2),
        'do_to': round(do_to(y), 2),
        'trong_tam_hz': round(float((pho * hz).sum() / tong)),
        'tren_8k': round(float(pho[hz > 8000].sum() / tong), 4),
        'dinh_luc_ms': round(int(muot.argmax()) * 1000 / TAN_SO, 1),
        'than_ms': round(int(co[-1] - co[0]) * 1000 / TAN_SO, 1),
    }


def dau_van(y):
    """Vector so hai âm: phổ theo 24 dải và đường bao theo 16 đoạn 40 ms, cùng đơn vị dB, không phụ thuộc độ to."""
    khung = [y[i:i + mau(40)] for i in range(0, mau(640), mau(40))]
    nl = np.array([(k * k).sum() if len(k) else 0 for k in khung])
    pho = abs(np.fft.rfft(y, 1 << 16)) ** 2
    dai = np.array([p.sum() for p in np.split(pho, (np.geomspace(100, 12000, 25) * (1 << 16) / TAN_SO).astype(int))[1:-1]])
    db = [np.maximum(10 * np.log10(v / v.max() + 1e-12), -40) for v in (dai, nl)]
    return np.concatenate([db[0] / math.sqrt(24), db[1] / math.sqrt(16)])


def khac(a, b):
    """Độ khác giữa hai dấu vân, dB trung bình bình phương."""
    return float(np.sqrt(((a - b) ** 2).sum()))
