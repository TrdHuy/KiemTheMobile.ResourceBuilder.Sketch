"""Cắt vật thể từ tấm thang xám thành khuôn cho shader (R: khối sáng tối, G: khoảng cách tới mép). Cần scipy.

  python3 Effect/cong-cu/khuon.py Effect/chung/vat/nguon/tam-01.json [tên vật...]

Mục trong `vat` có `cat` [trái, trên, phải, dưới] thì cắt được. `khung` là cỡ khuôn, `cao` là chiều cao vật trong khuôn,
`bo_goc` [y, tâm x, bán kính x, bán kính y] bo tròn phần dưới y thay cho vết cắt ngang.
`ca_manh` giữ mọi mảnh rời thay vì mảnh lớn nhất, `giu_lo` giữ lỗ thủng trong hình.
"""
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import binary_fill_holes, distance_transform_edt, label

NEN = 22  # tối hơn mức này là nền


def khuon(tam, cat, khung=(256, 256), cao=232, bo_goc=None, ca_manh=False, giu_lo=False):
    a = np.array(tam.convert("L").crop(cat)).astype(float)
    nhan, _ = label(a > NEN)
    co = np.bincount(nhan.ravel())[1:]
    hinh = np.isin(nhan, np.flatnonzero(co > 60) + 1) if ca_manh else nhan == np.argmax(co) + 1
    if not giu_lo:
        hinh = binary_fill_holes(hinh)
    if bo_goc:
        y0, cx, rx, ry = bo_goc
        y, x = np.mgrid[:hinh.shape[0], :hinh.shape[1]]
        hinh &= (y < y0) | (((x - cx) / rx) ** 2 + ((y - y0) / ry) ** 2 < 1)
    ys, xs = np.where(hinh)
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    rong, dai = khung
    ti_le = min(cao / (y1 - y0), (rong - 16) / (x1 - x0))
    toi, sang = np.percentile(a[hinh], [4, 97])
    khoi = np.clip((a - toi) / (sang - toi), 0, 1) * hinh
    mep = np.clip(.5 + (distance_transform_edt(hinh) - distance_transform_edt(~hinh)) * ti_le / 48, 0, 1)
    vien = 20 / ti_le  # chừa 20 điểm quanh vật cho khoảng cách mép tan hết
    w, h = int((x1 - x0) * ti_le) + 40, int((y1 - y0) * ti_le) + 40
    hop = x0 - vien, y0 - vien, x0 - vien + w / ti_le, y0 - vien + h / ti_le
    lay = lambda z: np.array(Image.fromarray(z.astype(np.float32)).transform((w, h), Image.EXTENT, hop, Image.BICUBIC)).clip(0, 1)
    vat = np.dstack([lay(khoi), lay(mep), np.zeros((h, w))]) * 255
    ra = np.zeros((dai, rong, 3), np.uint8)
    x, y = (rong - w) // 2, (dai - h) // 2
    phan = vat[max(0, -y):max(0, -y) + dai - max(y, 0), max(0, -x):max(0, -x) + rong - max(x, 0)]
    ra[max(y, 0):max(y, 0) + phan.shape[0], max(x, 0):max(x, 0) + phan.shape[1]] = phan
    return Image.fromarray(ra)


if __name__ == "__main__":
    nguon = Path(sys.argv[1])
    tam = Image.open(nguon.with_suffix(".png"))
    for v in json.loads(nguon.read_bytes())["vat"]:
        if "cat" in v and (len(sys.argv) == 2 or v["ten"] in sys.argv[2:]):
            khuon(tam, **{k: v[k] for k in ("cat", "khung", "cao", "bo_goc", "ca_manh", "giu_lo") if k in v}).save(nguon.parents[1] / f"{v['ten']}.png")
            print(v["ten"])
