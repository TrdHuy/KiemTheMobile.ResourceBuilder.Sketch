#!/usr/bin/env python3
"""Dựng gói hiệu ứng quan hàm: quan_ham.py UI/<Style> [godot]. Đọc cau-hinh/quan-ham.json, hinh-ve.json và font Title, ghi vào asset/nhan-ten/
hieu-ung.json, các tệp .luoi, quan-ham.gdshader, quan-ham.png (chữ dạng khoảng cách và vật trang trí), nhieu.png. Cần pillow numpy scipy và Godot 4.7."""
import heapq, json, subprocess, sys, tempfile
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd
from hinh import BoNet, vat

CO = 300           # cỡ chữ lúc dựng; mọi khoảng cách tính theo cỡ này
THU = .26          # thu lại khi cất vào atlas
LAN = 96           # khoảng cách tối đa ghi trong ảnh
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


def main(style, godot='godot'):
    style = Path(style).resolve()
    ch, ra = json.loads((style / 'cau-hinh/quan-ham.json').read_bytes()), style / 'asset/nhan-ten'
    hinh, bang = {}, {'chu': {}, 'hinh': {}}
    for ten, b in ch['bac'].items():
        hinh[ten], bang['chu'][ten] = chu(b['chu'], style / 'asset/font/ChiTangBong-Title.ttf')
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
    Image.fromarray(np.uint8(A * 255 + .5)).save(ra / 'quan-ham.png', optimize=True)
    nhieu().save(ra / 'nhieu.png', optimize=True)
    day = Path(__file__).resolve().parent
    with tempfile.TemporaryDirectory() as tam:
        (Path(tam) / 'project.godot').write_text('config_version=5\n')
        (Path(tam) / 'o-anh.json').write_text(json.dumps({'atlas': [W, H], **bang}))
        log = subprocess.run([godot, '--headless', '--path', tam, '--script', day / 'dung_hieu_ung.gd', '--', f'--cau-hinh={style}/cau-hinh/quan-ham.json',
                              f'--o-anh={tam}/o-anh.json', f'--shader={day}/quan_ham.gdshader', f'--ra={ra}'], capture_output=True, text=True, timeout=120)
    print(log.stdout)
    if 'XONG' not in log.stdout or 'ERROR' in log.stderr:
        raise SystemExit(log.stderr)
    dung = {f'{t.replace("_", "-")}-{m}.luoi' for t, b in ch['bac'].items() for m in ('nhe', 'day-du')[:1 + ('day_du' in b)]}
    if thua := {p.name for p in ra.glob('*.luoi')} - dung:
        raise SystemExit(f'lưới thừa, xóa tay: {sorted(thua)}')
    print(f'quan-ham.png {W}x{H}', {t: v['rong'] for t, v in bang['chu'].items()})


if __name__ == '__main__':
    main(*sys.argv[1:])
