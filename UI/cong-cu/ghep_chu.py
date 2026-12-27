#!/usr/bin/env python3
"""Ghép chữ và số bằng font của style lên tấm nền trống: ghep_chu.py UI/<Style> [<nhóm/tấm> ...]. Chạy trước cat.py.
Đọc nguon/tam-trong/<nhóm/tấm>.png và cau-hinh/chu.json, ghi nguon/tam/<nhóm/tấm>.png. Vẽ lại nền bằng gen.py thì chép tấm mới sang tam-trong rồi mới ghép."""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from bo import Bo
from cat import gan_o


def ghep(b, khoa, c):
    """Mỗi dòng: [chữ, x, y tâm, cao, rộng tối đa, kiểu]. Số đo là tỉ lệ theo khung bao của món."""
    im = Image.open(b.nguon / 'tam-trong' / f'{khoa}.png').convert('RGBA')
    t = b.tam[khoa]
    lab, ds, _ = gan_o(np.asarray(im)[..., 3], *t['luoi'], len(t['mon']))
    ve = ImageDraw.Draw(im)
    for mon, ids in zip(t['mon'], ds):
        y, x = np.nonzero(np.isin(lab, [i + 1 for i in ids]))
        x0, y0, w, h = x.min(), y.min(), np.ptp(x) + 1, np.ptp(y) + 1
        for chu, cx, cy, cao, rong, kieu in c['tam'][khoa][mon]:
            mau, vien, day = c['kieu'][kieu]
            co = 400                                    # thu cỡ chữ đến khi nét chữ lọt khung cao x rộng
            while True:
                f, net = ImageFont.truetype(str(b.tep_font('Title')), co), max(1, round(co * day))
                o = ve.textbbox((0, 0), chu, font=f, stroke_width=net)
                if o[3] - o[1] <= cao * h and o[2] - o[0] <= rong * w:
                    break
                co -= 2
            ve.text((x0 + cx * w - (o[0] + o[2]) / 2, y0 + cy * h - (o[1] + o[3]) / 2), chu, font=f, fill=mau, stroke_width=net, stroke_fill=vien)
    im.save(b.nguon / 'tam' / f'{khoa}.png', optimize=True)
    print(khoa, len(ds), 'món')


if __name__ == '__main__':
    b = Bo(sys.argv[1])
    c = b.doc('chu.json')
    for k in sys.argv[2:] or c['tam']:
        ghep(b, k, c)
