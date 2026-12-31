"""GIF hình gốc, hình đang dùng và hình mới cạnh nhau, trên nền map và nhân vật, đúng nhịp client phát rồi chậm bốn lần."""
import functools
import io
from pathlib import Path

from PIL import Image

NEN = Path(__file__).resolve().parents[1] / "quy-uoc/xem"
CANH = 256
BUOC = 40  # mili giây mỗi khung GIF


@functools.cache
def nen(canh):
    goc = Image.open(NEN / "nen.png").convert("RGBA")
    nguoi = Image.open(NEN / "nguoi.png").convert("RGBA").crop((32, 0, 288, 240))
    x, y = (goc.width - canh) // 2, (goc.height - canh) // 2
    anh = Image.new("RGBA", (canh, canh))
    for i in range(-1, 2):  # nền nhỏ hơn khung thì lát lật gương, không lộ chỗ nối
        for j in range(-1, 2):
            o = goc.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if i else goc
            anh.paste(o.transpose(Image.Transpose.FLIP_TOP_BOTTOM) if j else o, (i * goc.width - x, j * goc.height - y))
    anh.alpha_composite(nguoi, (canh // 2 - 128, canh // 2 - 120))
    return anh


def canh_xem(cap):
    """Cạnh vùng xem: gấp đôi khi có hình vượt ra ngoài khung thường, GIF thu lại một nửa."""
    xa = max((max(-dx, -dy, dx + a.width, dy + a.height) for doi in cap for ds in doi if ds for a, dx, dy in ds), default=0)
    return CANH if xa <= CANH // 2 + 24 else CANH * 2


def o_xem(khung, t, lap, giay, canh=CANH):
    """Một ô tại giây t. khung là danh sách của goi.mo, None khi không có hình."""
    anh = nen(canh).copy()
    if not khung or t >= giay and not lap:
        return anh
    hinh, dx, dy = khung[int(t % giay / giay * len(khung)) % len(khung)]
    lop = Image.new("RGBA", anh.size)
    lop.paste(hinh, (canh // 2 + dx, canh // 2 + dy))
    anh.alpha_composite(lop)
    return anh


def gif(cap, lap, giay):
    """cap là [(khung cột 1, khung cột 2, …)] cho từng hướng cần xem, mỗi hướng một hàng, mọi hàng cùng số cột."""
    canh, le, rong = CANH, 6, canh_xem(cap)
    ds = []
    for cham in (1, 4):
        n = round(giay * cham * 1000 / BUOC)
        for i in range(n + (0 if lap else 5)):
            t = i * BUOC / 1000 / cham
            tam = Image.new("RGB", ((canh + le) * len(cap[0]) - le, (canh + le) * len(cap) - le), (24, 26, 25))
            for hang, doi in enumerate(cap):
                for cot, khung in enumerate(doi):
                    o = o_xem(khung, t, lap, giay, rong).convert("RGB")
                    if rong != canh:
                        o = o.resize((canh, canh), Image.Resampling.LANCZOS)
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

