"""Dựng khuôn lưới 8 hướng nhiều dáng từ các tấm vẽ (R: khối sáng tối, G: khoảng cách tới mép, B: phần tô riêng). Cần scipy.

  python3 Effect/cong-cu/khuon_luoi.py Effect/chung/vat/nguon/mua-gay.json

`hang` đủ 8 mục theo thứ tự hàng của khuôn. Mục có `tam` cắt từ tấm vẽ, thân xám, phần tô riêng (gậy, râu) xanh dương;
`o_dau` là ô đầu tiên trên tấm, `dat` là [trái, trên, rộng] của từng dáng trong ô khuôn, `bat_dau` là dáng đứng đầu hàng.
Mục có `lat` là hàng khác lật ngang. `o_tam` là cỡ ô và số cột của tấm vẽ, mặc định 512 x 512, 3 cột.
`noi_gay` nối phần xanh thành một đoạn thẳng liền, dùng cho gậy bị tay che.
"""
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

O_TAM = 512, 512, 3  # rộng, cao, số cột của lưới trên tấm vẽ
NEN = 13  # tối hơn mức này là nền
CHE = .13  # mức kênh B ở chỗ gậy bị che


def dang(tam, k, rong, o_tam=O_TAM, noi_gay=True):
    """Một dáng: mảng cao x rộng x 3, giá trị 0 tới 1."""
    w, h, cot = o_tam
    dai = round(rong * h / w)
    x, y = k % cot * w, k // cot * h
    a = np.asarray(tam.crop((x, y, x + w, y + h))).astype(float)
    xam = np.minimum(a[..., 0], a[..., 1])
    gay = np.clip((a[..., 2] - np.maximum(a[..., 0], a[..., 1])) / 170, 0, 1)
    than = (xam > NEN) & (gay < .35)
    nhan, so = ndimage.label(than)
    than = np.isin(nhan, 1 + np.flatnonzero(ndimage.sum(than, nhan, range(1, so + 1)) > 250))
    # lấp phần thân nằm dưới gậy
    kin = than | (ndimage.binary_closing(than, iterations=9) & (gay > .02)) | ndimage.binary_closing(than, iterations=2)
    gan = ndimage.distance_transform_edt(~than, return_distances=False, return_indices=True)
    thu = lambda z: np.asarray(Image.fromarray(z.astype(np.float32)).resize((rong, dai), Image.LANCZOS))
    phu, khoi, gay = np.clip(thu(kin * 1.), 0, 1), thu(xam[gan[0], gan[1]]), np.clip(thu(gay), 0, 1)
    trong = phu > .5
    toi, sang = np.percentile(khoi[trong], [3, 97])
    khoi = np.clip((khoi - toi) / (sang - toi), 0, 1) ** .62
    quanh = ndimage.gaussian_filter(khoi * trong, 8) / (ndimage.gaussian_filter(trong * 1., 8) + 1e-3)
    khoi = np.clip(khoi * .72 + .16 + (khoi - quanh) * .9, 0, 1)
    mep = ndimage.distance_transform_edt(trong) - ndimage.distance_transform_edt(~trong)
    mep = np.where(trong, mep - .5, mep + .5) + np.where(abs(mep) <= 1, (phu - .5) * .8, 0)
    if noi_gay:  # nối liền gậy qua chỗ bị che
        diem = np.argwhere(gay > .6)[:, ::-1]
        tam_gay = diem.mean(0)
        huong = np.linalg.svd(diem - tam_gay, full_matrices=False)[2][0]
        doc = (diem - tam_gay) @ huong
        dau, cuoi = tam_gay + huong * doc.min(), tam_gay + huong * doc.max()
        net = Image.new("L", (rong * 4, dai * 4))
        ImageDraw.Draw(net).line([*(dau * 4 + 2), *(cuoi * 4 + 2)], fill=255, width=18)
        gay = np.maximum(gay, np.asarray(net.resize((rong, dai), Image.LANCZOS)) / 255 * CHE)
    return np.clip(np.stack([khoi, .5 + mep / 48, gay], -1), 0, 1)


def khuon(nguon):
    d = json.loads(nguon.read_bytes())
    rong, dai = d["o"]
    so = d["dang"]
    ra = np.zeros((dai * 8, rong * so, 3), np.uint8)
    for i, h in enumerate(d["hang"]):
        if "lat" in h:
            continue
        tam = Image.open(nguon.parent / h["tam"]).convert("RGB")
        for k, (x, y, w) in enumerate(h["dat"]):
            v = dang(tam, h.get("o_dau", 0) + k, w, d.get("o_tam", O_TAM), d.get("noi_gay", True))
            o = np.zeros((dai, rong, 3))
            x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, rong), min(y + v.shape[0], dai)
            o[y0:y1, x0:x1] = v[y0 - y:y1 - y, x0 - x:x1 - x]
            c = (k - h["bat_dau"]) % so
            ra[i * dai:(i + 1) * dai, c * rong:(c + 1) * rong] = (o * 255).round()
    for i, h in enumerate(d["hang"]):
        if "lat" in h:
            for c in range(so):
                ra[i * dai:(i + 1) * dai, c * rong:(c + 1) * rong] = ra[h["lat"] * dai:(h["lat"] + 1) * dai, c * rong:(c + 1) * rong][:, ::-1]
    return Image.fromarray(ra)


if __name__ == "__main__":
    nguon = Path(sys.argv[1])
    khuon(nguon).save(nguon.parents[1] / f"{nguon.stem}.png", optimize=True)
    print(nguon.stem)
