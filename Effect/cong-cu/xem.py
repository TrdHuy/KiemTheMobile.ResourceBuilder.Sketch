"""GIF hình cũ và hình mới cạnh nhau, trên nền map và nhân vật, đúng nhịp client phát rồi chậm bốn lần."""
import functools
import io
from pathlib import Path

from PIL import Image

NEN = Path(__file__).resolve().parents[1] / "quy-uoc/xem"
CANH = 256
BUOC = 40  # mili giây mỗi khung GIF


@functools.cache
def nen():
    anh = Image.open(NEN / "nen.png").convert("RGBA")
    nguoi = Image.open(NEN / "nguoi.png").convert("RGBA")
    x, y = (anh.width - CANH) // 2, (anh.height - CANH) // 2
    anh = anh.crop((x, y, x + CANH, y + CANH))
    anh.alpha_composite(nguoi.crop((160 - CANH // 2, 0, 160 + CANH // 2, 240)), (0, CANH // 2 - 120))
    return anh


def o_xem(khung, t, lap, giay):
    """Một ô tại giây t. khung là danh sách của goi.mo, None khi chưa có hình cũ."""
    anh = nen().copy()
    if not khung or t >= giay and not lap:
        return anh
    hinh, dx, dy = khung[int(t % giay / giay * len(khung)) % len(khung)]
    lop = Image.new("RGBA", anh.size)
    lop.paste(hinh, (CANH // 2 + dx, CANH // 2 + dy))
    anh.alpha_composite(lop)
    return anh


def gif(cap, lap, giay):
    """cap là [(khung cũ, khung mới)] cho từng hướng cần xem, xếp thành hàng. Trái là cũ, phải là mới."""
    canh, le = CANH, 6
    ds = []
    for cham in (1, 4):
        n = round(giay * cham * 1000 / BUOC)
        for i in range(n + (0 if lap else 5)):
            t = i * BUOC / 1000 / cham
            tam = Image.new("RGB", (canh * 2 + le, (canh + le) * len(cap) - le), (24, 26, 25))
            for hang, doi in enumerate(cap):
                for cot, khung in enumerate(doi):
                    o = o_xem(khung, t, lap, giay).convert("RGB")
                    tam.paste(o, (cot * (canh + le), hang * (canh + le)))
            ds.append(tam)
    # Một bảng màu cho cả GIF, không rải hạt: nền đứng yên thì không phải ghi lại, file nhỏ.
    mau = Image.new("RGB", (ds[0].width * 3, ds[0].height))
    for i in range(3):
        mau.paste(ds[len(ds) * (2 * i + 1) // 14], (ds[0].width * i, 0))
    bang = mau.quantize(255)
    ds = [d.quantize(palette=bang, dither=Image.Dither.NONE) for d in ds]
    tep = io.BytesIO()
    ds[0].save(tep, "GIF", save_all=True, append_images=ds[1:], duration=BUOC, loop=0, optimize=False)
    return tep.getvalue()


def giay(d):
    """Thời lượng client phát một lượt."""
    return 0.5 if d["goi"][0].startswith("skill/") else 1.0

