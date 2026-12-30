"""Cắt lan can trước của cầu đá thành vật "lan-can" trong lay/, để che chân người đứng trên cầu.

Hình lấy nguyên điểm ảnh của nền đã bỏ cây (tranh gốc thu một lần, dán nen-tach.webp), chỉ thêm độ trong suốt.
Nền vẫn giữ lan can, nên không có người thì cảnh không đổi. Chạy lại: python Terrain/LangBenTruc/nguon/lan_can.py
Tọa độ là pixel map, gốc ở góc trên bên trái, đo trên tranh.
"""
import json
from pathlib import Path
import sys

from PIL import Image, ImageDraw

FOLDER = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(FOLDER.parents[1] / ".github/scripts/character_sprites"))
from map_godot_export import painting  # noqa: E402

# Mỗi mảnh: cột đầu, cột cuối (không gồm), chỗ chân. Đường cắt nằm cạnh trụ, ở cột mà hai điểm ảnh kề nhau gần cùng màu
# để chỗ nối không lộ vạch; trụ đi với nhịp thấp hơn.
# Chỗ chân phải thấp hơn mọi ô đi được trên cầu quanh mảnh (y tới 1740) và cao hơn ô đi được phía trước cầu (y từ 1780).
PIECES = [(3072, 3237, 1785), (3237, 3339, 1745), (3339, 3405, 1722), (3405, 3505, 1745), (3505, 3654, 1778)]
# Thân: mép trên tay vịn từ trái sang phải, rồi mép dưới của hàng đá chân lan can từ phải sang trái.
BODY = [
    (3104, 1739), (3110, 1736.3), (3120, 1731.8), (3130, 1727.4), (3140, 1723.2), (3150, 1718.3), (3160, 1714.2), (3170, 1710.2),
    (3180, 1706.8), (3190, 1703.4), (3202, 1699.8), (3230, 1690.6), (3240, 1688.2), (3250, 1685.6), (3260, 1682.9),
    (3270, 1680.6), (3280, 1678.6), (3290, 1676.7), (3302, 1674.8), (3329, 1671.2), (3340, 1670.3), (3350, 1669.7),
    (3370, 1669.2), (3390, 1669.9), (3400, 1670.7), (3411, 1671.8), (3437, 1674), (3450, 1676.3), (3460, 1678.2),
    (3470, 1680), (3480, 1682.3), (3490, 1684.8), (3500, 1687.2), (3512, 1690.2), (3536, 1697), (3545, 1699.8),
    (3555, 1703.3), (3565, 1706.8), (3575, 1710.2), (3585, 1713.8), (3595, 1717.9), (3605, 1722.2), (3622, 1729),
    (3649, 1766), (3652, 1770), (3646, 1783),
    (3624, 1783.5), (3605, 1776), (3590, 1769.5), (3575, 1764), (3555, 1757), (3530, 1749.5), (3513, 1745), (3500, 1741),
    (3490, 1738.5), (3470, 1734), (3455, 1731), (3440, 1729), (3425, 1726), (3410, 1723.5), (3395, 1722), (3375, 1721.5),
    (3355, 1722), (3340, 1723), (3320, 1725), (3293, 1729), (3262, 1736.5), (3245, 1741), (3230, 1746), (3215, 1750),
    (3200, 1754), (3180, 1761), (3160, 1769.5), (3140, 1778.5), (3125, 1785), (3104, 1794)]
# Trụ: mép trái và phải của quả cầu, mép trên quả cầu; mép trái, phải và tâm của vành đỡ; chân thân trụ.
POSTS = [(3082, 3107.5, 1718.7, 3077, 3111, 1740.5, 1787), (3203, 3227.6, 1675.2, 3200, 3230.5, 1695, 1731),
         (3303, 3327.7, 1651.2, 3300, 3329.6, 1671, 1708), (3412, 3436.6, 1651.2, 3409, 3438.6, 1671, 1709),
         (3512, 3535.8, 1673.7, 3509, 3538, 1692.5, 1730), (3622.5, 3647, 1709.2, 3619.5, 3649, 1728.5, 1771)]
# Đế tròn của trụ đầu cầu phía tây: mép trái, phải, tâm mặt trên, đáy.
BASE = (3073, 3114, 1785, 1799)
# Khe nhìn xuyên thấy mặt cầu.
GAPS = [[(3115.5, 1750), (3152.5, 1733.7), (3152.5, 1742), (3115.5, 1758)],
        [(3166, 1728.7), (3199.5, 1717), (3199.5, 1723.7), (3166, 1735.5)],
        [(3233, 1707.3), (3262.2, 1699.3), (3262.2, 1705.5), (3233, 1712.5)],
        [(3270.7, 1697), (3298.8, 1691.8), (3298.8, 1698.5), (3270.7, 1702.7)],
        [(3333, 1687.5), (3365, 1686.2), (3365, 1692.7), (3333, 1692.7)],
        [(3374, 1686.2), (3408, 1687.8), (3408, 1693.7), (3374, 1692.3)],
        [(3440.5, 1691.2), (3468, 1696.5), (3468, 1702), (3440.5, 1696.5)],
        [(3477.5, 1699.2), (3507.3, 1706), (3507.3, 1711.5), (3477.5, 1704)],
        [(3539, 1715.2), (3569.8, 1725.7), (3569.8, 1732.7), (3539, 1720.8)],
        [(3581, 1730), (3616.5, 1744.5), (3616.5, 1750), (3581, 1736)]]
TOP, BOTTOM, FINE = 1640, 1800, 8


def coverage():
    """Độ phủ của lan can trong khung từ mảnh đầu tới mảnh cuối, vẽ to FINE lần rồi thu lại cho mép mịn."""
    left, right = PIECES[0][0], PIECES[-1][1]
    mask = Image.new("L", ((right - left) * FINE, (BOTTOM - TOP) * FINE))
    pen = ImageDraw.Draw(mask)
    at = lambda points: [((x - left) * FINE, (y - TOP) * FINE) for x, y in points]
    pen.polygon(at(BODY), 255)
    for gap in GAPS:
        pen.polygon(at(gap), 0)
    for west, east, top, ring_west, ring_east, ring, foot in POSTS:
        pen.ellipse(at([(west, top), (east, top + 22)]), 255)
        pen.ellipse(at([(ring_west, ring - 10.5), (ring_east, ring + 10.5)]), 255)
        pen.rectangle(at([(ring_west + 3, ring), (ring_east - 3, foot)]), 255)
    west, east, middle, foot = BASE
    pen.ellipse(at([(west, middle - 9), (east, middle + 9)]), 255)
    pen.rectangle(at([(west, middle), (east, foot - 8)]), 255)
    pen.ellipse(at([(west, foot - 16), (east, foot)]), 255)
    return mask.resize((right - left, BOTTOM - TOP), Image.BOX)


def main():
    info = json.loads((FOLDER / "map.json").read_bytes())
    ground = painting(FOLDER, tuple(info["xuat"]), info["ty_le"])
    cover = Image.open(FOLDER / "lay/nen-tach.webp")
    ground.paste(cover, (0, 0), cover.getchannel("A").point(lambda v: 255 * (v > 0)))
    mask, path = coverage(), FOLDER / "lay/lay.json"
    rows = [row for row in json.loads(path.read_bytes()) if row["loai"] != "lan-can"]
    for number, (left, right, foot) in enumerate(PIECES):
        part = mask.crop((left - PIECES[0][0], 0, right - PIECES[0][0], mask.height))
        x0, y0, x1, y1 = part.getbbox()
        box = left + x0, TOP + y0, left + x1, TOP + y1
        image = Image.new("RGBA", (x1 - x0, y1 - y0))
        alpha = part.crop((x0, y0, x1, y1))
        image.paste(ground.crop(box), (0, 0), alpha.point(lambda v: 255 * (v > 0)))
        image.putalpha(alpha)
        name = f"lan-can-{number}"
        image.save(FOLDER / f"lay/{name}.webp", "WEBP", lossless=True, quality=100, method=6)
        rows.append({"f": name, "x": box[0], "y": box[1], "w": image.width, "h": image.height,
                     "cx": (box[0] + box[2]) // 2, "cy": foot, "loai": "lan-can"})
    path.write_text("[\n" + ",\n".join(json.dumps(row, ensure_ascii=False) for row in rows) + "\n]\n", encoding="utf-8")


if __name__ == "__main__":
    main()
