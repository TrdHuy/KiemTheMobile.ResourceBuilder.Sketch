"""Ảnh của 8 quan hàm và 10 bậc tài phú Thủy Mặc: chữ dạng khoảng cách, vật trang trí, nhiễu. Đọc cau-hinh/quan-ham.json, tai-phu.json, hinh-ve.json và font.
Các kênh màu theo đúng cách quan-ham.gdshader đọc. cong-cu/nhan-ten/dung_hieu_ung.py gọi anh()."""
import heapq, json
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd
from hinh import BoNet, Tranh, rgb

CO = 300           # cỡ chữ lúc dựng; mọi khoảng cách tính theo cỡ này
THU = .26          # thu lại khi cất vào atlas
LAN = 96           # khoảng cách tối đa ghi trong ảnh
LE_GON = 24        # ánh sáng quanh chữ của mức gon rộng bao nhiêu, khớp chu-gon.gdshader
DV = 800 / 1141    # đổi px lúc dựng sang đơn vị của quan-ham.json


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
    # đường cắt giữa hai chữ kề nhau, nghiêng theo dáng chữ: [x trên, x dưới]
    cat, hang = [], np.arange(H)[:, None] / H - .5
    for i in range(1, len(ten)):
        if ten[i] == ' ':
            continue
        x = W / 2 + (f.getlength(ten[:i]) - (b[0] + b[2]) / 2) / 2
        tot = min(((net[np.arange(H), np.clip(x + dx - n * hang[:, 0], 0, W - 1).astype(int)].sum() + abs(dx) * .02), dx, n) for dx in range(-40, 41, 2) for n in range(0, 260, 20))
        cat.append([round(float(x + tot[1] + s * tot[2] / 2 - tam) * DV, 1) for s in (1, -1)])
    return np.dstack(kenh), dict(rong=round(float(xs[-1] - xs[0]) * DV, 1), hop=[round(float(v) * DV, 1) for v in (x0 - tam, y0 - H / 2, x1 - x0, y1 - y0)], cat=cat)


def nhieu(n=256):
    f, ra = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n)), []
    for hat, c in ((1, 9), (2, 22), (3, 5)):
        p = np.fft.fft2(np.random.default_rng(hat).normal(size=(n, n))) * np.exp(-(f / c) ** 2) / (1 + f ** 1.1)
        p[0, 0] = 0
        v = np.fft.ifft2(p).real
        ra.append(np.clip(v / v.std() * .19 + .5, 0, 1))
    return Image.fromarray(np.uint8(np.dstack(ra) * 255))


def vat(bo, v):
    """Vật trang trí quan hàm, có quầng sáng, màu nhân sẵn alpha."""
    T = Tranh(*v['co'], 2, 0, 5, v['net_vien'], v['vat'], .095)
    bo.ve(T, v['net'], v['chat'], np.array([[1, 0, v['goc'][0]], [0, 1, v['goc'][1]]], float), 1.)
    return quang_nhan(T.anh(), rgb(v['hao']), v['cao'])


def quang_nhan(o, hao, cao):
    """Thêm quầng sáng quanh vật trang trí, thu về chiều cao `cao`; màu nhân sẵn alpha."""
    o = np.pad(np.dstack([o[..., :3] * o[..., 3:], o[..., 3]]), ((60, 60), (60, 60), (0, 0)))
    m = (o[..., 3] > .5).astype(float)
    q = np.clip(nd.gaussian_filter(m, 7) + .9 * nd.gaussian_filter(m, 18), 0, 1) * .75
    y, x = np.mgrid[:o.shape[0], :o.shape[1]]
    q *= np.clip(np.minimum.reduce([x, y, o.shape[1] - 1 - x, o.shape[0] - 1 - y]) / 40, 0, 1)
    o = np.dstack([o[..., :3] + hao * (q * (1 - o[..., 3]))[..., None], o[..., 3] + q * (1 - o[..., 3]) * .45])
    w = round(o.shape[1] * cao / o.shape[0])
    return np.dstack([np.asarray(Image.fromarray(np.float32(o[..., i])).resize((w, cao), Image.LANCZOS)) for i in range(4)]).clip(0, 1)


def diem_net(m, n, rng):
    """n điểm rải trên nét, xếp từ trái sang phải."""
    y, x = np.nonzero(m)
    i = np.sort(rng.choice(len(x), n, replace=False))
    i = i[np.argsort(x[i])]
    return x[i], y[i]


def mep_tren(m, chan, hop, cao):
    """Điểm mép trên của các cột không có dấu thanh, dấu mũ và không sát dấu."""
    tren = np.where(m.any(0), m.argmax(0), cao)
    y = hop[1] + (tren + .5) / cao * hop[3]
    dau = nd.binary_dilation(y < chan - 80, iterations=round(12 / hop[3] * cao))
    x = np.flatnonzero((y < chan - 40) & ~dau)
    return x, tren[x]


def hai_ben(m, chan, hop):
    """Chỗ bụi bay lên ở hai bên nhãn, cách nét 6 tới 20 đơn vị, để không giống dấu chữ hay dấu câu."""
    h, w = m.shape
    x = np.flatnonzero(m.any(0))
    cach = np.arange(6, 20.5, .5) * w / hop[2]
    x = np.concatenate([x[0] - cach, x[-1] + cach])
    y = chan - 5 - 35 * np.random.default_rng(3).random(len(x))
    return x, (y - hop[1]) / hop[3] * h


def goc_dien(r, hop, ngoai=44, cau=20):
    """Điểm trên mép ngoài của viền chữ: x, y, góc hướng ra ngoài, số của điểm bắc cầu sang.
    `ngoai` điểm đầu có khoảng trống phía trước để phóng ra ngoài (số cuối là -1), `cau` điểm sau bắc cầu sang nét gần đó."""
    f = nd.binary_fill_holes(r > .5 - 5.5 / 64)
    h, w = f.shape
    dv = w / hop[2]
    gy, gx = np.gradient(nd.gaussian_filter(f.astype(float), 4))
    q = np.argwhere(f & ~nd.binary_erosion(f))
    huong = -np.array([gx[q[:, 0], q[:, 1]], gy[q[:, 0], q[:, 1]]]).T
    huong /= np.hypot(*huong.T)[:, None] + 1e-9
    p = np.array([hop[0] + (q[:, 1] + .5) / w * hop[2], hop[1] + (q[:, 0] + .5) / h * hop[3]]).T
    g = np.arctan2(huong[:, 1], huong[:, 0])

    def trong(lech, tam):
        ra = np.ones(len(q), bool)
        for a in lech:
            for xa in range(9, tam, 5):
                y, x = (q[:, 0] + np.sin(g + a) * xa * dv).round().astype(int), (q[:, 1] + np.cos(g + a) * xa * dv).round().astype(int)
                ra &= ~f[y.clip(0, h - 1), x.clip(0, w - 1)] | (y < 0) | (y >= h) | (x < 0) | (x >= w)
        return ra

    def rai(ung, n):
        chon, xa = [ung[0]], np.full(len(ung), np.inf)
        for _ in range(n - 1):
            xa = np.minimum(xa, np.hypot(*(p[ung] - p[chon[-1]]).T))
            chon.append(ung[int(xa.argmax())])
        return chon

    ra = [[*p[i], g[i], -1] for i in rai(np.flatnonzero(trong((-.7, -.35, 0, .35, .7), 60)), ngoai)]
    dau = rai(np.flatnonzero(trong((0,), 28)), cau * 3)
    con, cap = list(dau), []
    while con and len(cap) < cau:           # ghép từng đôi điểm nhìn về phía nhau, mỗi điểm dùng một lần
        i = con.pop(0)
        for k in con:
            v = p[k] - p[i]
            d = np.hypot(*v)
            if 26 < d < 62 and v @ huong[i] > -.1 * d and -v @ huong[k] > -.1 * d:
                con.remove(k)
                cap += [i, k]
                break
    print(f'điện: {ngoai} điểm phóng ra ngoài, {len(cap) // 2} đôi bắc cầu')
    cap = (cap * cau)[:cau]
    ra += [[*p[i], g[i], ngoai + (n ^ 1)] for n, i in enumerate(cap)]
    return [[round(float(a), 1), round(float(b), 1), round(float(c), 3), int(e)] for a, b, c, e in ra]


def goc_net(m, n):
    """n đầu nét nhọn hoặc góc ngoài, cách xa nhau."""
    phu = nd.gaussian_filter(m.astype(float), 5)
    phu[~(m & ~nd.binary_erosion(m))] = 9
    ra = []
    for i in np.argsort(phu, None)[:4000]:
        y, x = divmod(int(i), m.shape[1])
        if all(np.hypot(x - a, (y - b)) > m.shape[1] / (n + 3) for a, b in ra):
            ra.append((x, y))
        if len(ra) == n:
            break
    return np.array(ra).T


def tai_phu(style):
    """Chữ của 10 bậc tài phú và số đo từng chữ, đơn vị: cỡ chữ là 100."""
    ch = json.loads((style / 'cau-hinh/tai-phu.json').read_bytes())
    tep = style / 'asset/font' / (json.loads((style / 'cau-hinh/bo.json').read_bytes())['font'][ch['font']] + '.ttf')
    chan = ((512 - 520 + ImageFont.truetype(str(tep), CO * 2).getmetrics()[0]) / 2 - 256) * 100 / CO
    hinh, do, W, x, y, hang, cho = {}, {}, 512, 0, 0, 0, {}
    for i, (ten, b) in enumerate(ch['bac'].items()):
        hinh[ten], k = chu(b['chu'], tep)
        h, w = hinh[ten].shape[:2]
        doi = 100 / CO / DV                     # đơn vị quan hàm sang đơn vị tài phú
        hop = [v * doi for v in k['hop']]
        m = hinh[ten][..., 0] > .5
        lay = lambda q: [[round(float(hop[0] + (a + .5) / w * hop[2]), 1), round(float(hop[1] + (b + .5) / h * hop[3]), 1)] for a, b in zip(*q)]
        ys, xs = np.flatnonzero(m.any(1)), np.flatnonzero(m.any(0))
        a, b0, c, d = (*lay(([xs[0]], [ys[0]]))[0], *lay(([xs[-1]], [ys[-1]]))[0])
        do[ten] = {'rong': k['rong'] * doi, 'chan': round(chan, 1), 'hop': hop, 'muc': [a, b0, c - a, d - b0], 'dinh': lay(mep_tren(m, chan, hop, h)), 'ben': lay(hai_ben(m, chan, hop)), **({'dien': goc_dien(hinh[ten][..., 0], hop)} if 'dien' in b else {}), 'net': lay(diem_net(m, 40, np.random.default_rng(i))), 'goc': lay(goc_net(m, 6))}
    for ten in sorted(hinh, key=lambda t: (-hinh[t].shape[0], -hinh[t].shape[1])):
        h, w = hinh[ten].shape[:2]
        if x + w + 4 > W:
            x, y, hang = 0, y + hang, 0
        cho[ten] = (x + 2, y + 2)
        x, hang = x + w + 4, max(hang, h + 4)
    H = 4 * -(-(y + hang) // 4)
    A = np.zeros((H, W, 3))
    for ten, (x, y) in cho.items():
        h, w = hinh[ten].shape[:2]
        A[y:y + h, x:x + w] = hinh[ten][..., :3]
        do[ten]['uv'] = [x / W, y / H, w / W, h / H]
    print(f'tai-phu.png {W}x{H}')
    return Image.fromarray(np.uint8(A * 255 + .5)), {**ch, 'do': do}


def anh(style):
    """Trả (các ảnh, số liệu cho dung_luoi.gd). Mỗi ảnh là (tên trong bảng kê, tên tệp, ảnh, có mipmap không)."""
    ch = json.loads((style / 'cau-hinh/quan-ham.json').read_bytes())
    tep_font = style / 'asset/font' / (json.loads((style / 'cau-hinh/bo.json').read_bytes())['font']['Title'] + '.ttf')
    hinh, bang = {}, {'chu': {}, 'hinh': {}}
    for ten, b in ch['bac'].items():
        hinh[ten], bang['chu'][ten] = chu(b['chu'], tep_font)
    ve = json.loads((style / 'cau-hinh/hinh-ve.json').read_bytes())
    for ten, v in ve['vat'].items():
        hinh[ten], bang['hinh'][ten] = vat(BoNet(ve), v), {'khung': [-v['goc'][0] - 60, -v['goc'][1] - 60, v['co'][0] + 120, v['co'][1] + 120]}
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
        if ten in bang['chu']:     # ô ôm sát chữ và ánh sáng mỏng của mức gon, tính trong ô o
            ys, xs = np.nonzero((hinh[ten][..., 0] - .5) * 2 * LAN > -LE_GON)
            bang['chu'][ten]['sat'] = [int(v) for v in (xs.min(), ys.min(), xs.max() + 1 - xs.min(), ys.max() + 1 - ys.min())]
    print(f'quan-ham.png {W}x{H}', {t: v['rong'] for t, v in bang['chu'].items()})
    tp, so_tp = tai_phu(style)
    return ([('chu', 'quan-ham.png', Image.fromarray(np.uint8(A * 255 + .5)), True), ('nhieu', 'nhieu.png', nhieu(), False), ('tai_phu', 'tai-phu.png', tp, True)],
            {**ch, 'atlas': [W, H], **bang, 'tai_phu': so_tp})
