"""Xếp các phần sprite của một gói vào atlas nhỏ nhất.

Xếp không xoay, không cắt viền, giữ nguyên thứ tự hàng, số hiệu frame, part, dx và dy. Quanh mỗi hình luôn có viền trong
suốt rộng `padding` điểm ảnh, kể cả sát mép atlas, nên lọc tuyến tính không lấy phải hình bên cạnh.

Vị trí của hình so với lưới block nén 4x4 do `align` quyết định:
  character  x - dx và y - dy chia cho 4 luôn dư cùng một số. Một điểm trên người nhân vật rơi vào cùng chỗ trong block ở
             mọi frame, nên phần đứng yên nén ra giống nhau và ít nháy màu. Dùng cho hình render mới.
  source     đặt lại đúng lưới ETC2 mà hình đã nén một lần trong bundle Unity, nên nén lần hai mất ít hơn. Dùng khi
             chuyển gói đang có, vì các frame của gói đó vốn đã nén lệch lưới nhau.
"""
from typing import NamedTuple

import numpy as np

ORDERS = (lambda w, h: (-h, -w), lambda w, h: (-w, -h), lambda w, h: (-w * h, -h), lambda w, h: (-max(w, h), -h))


class Sprite(NamedTuple):
    frame: int
    part: int
    pixels: np.ndarray  # cao x rộng x 4, RGBA 8 bit
    dx: int
    dy: int


def skyline(cells, phases, order, width, block, ceiling):
    """Đặt lần lượt từng ô vào chỗ thấp nhất rồi trái nhất. Trả (chiều cao, vị trí), hoặc None khi cao quá ceiling."""
    edge, places, top = [(0, 0, width)], [None] * len(cells), 0  # đoạn (x, y, rộng) của mép trên phần đã xếp
    for i in order:
        (w, h), (left, up) = cells[i], phases[i]
        best = None
        for start, _, _ in edge:
            x = start + (left - start) % block
            if x + w <= width:
                y = max(high for at, high, span in edge if at < x + w and at + span > x)
                y += (up - y) % block
                if best is None or (y, x) < best:
                    best = y, x
        if best is None or best[0] + h > ceiling:
            return None
        y, x = best
        places[i], top = (x, y), max(top, y + h)
        rest = [(x, y + h, w)]
        for at, high, span in edge:
            if at < x:
                rest.append((at, high, min(span, x - at)))
            if at + span > x + w:
                start = max(at, x + w)
                rest.append((start, high, at + span - start))
        edge = sorted(rest)
    return top, places


def old_grid(pixels):
    """Tìm (cột, dòng) bắt đầu lưới ETC2 cũ: trong nửa block 2x4 hoặc 4x2, ETC2 chỉ đổi độ sáng nên R-G và G-B đứng yên."""
    color = pixels[..., :3].astype(np.int16)
    chroma = color[..., :2] - color[..., 1:]
    best = -1, (0, 0)
    for y in range(4):
        for x in range(4):
            rows, columns = (chroma.shape[0] - y) // 4, (chroma.shape[1] - x) // 4
            if rows < 1 or columns < 1:
                continue
            blocks = chroma[y:y + rows * 4, x:x + columns * 4].reshape(rows, 4, columns, 4, 2).transpose(0, 2, 1, 3, 4)
            flat = lambda part: np.ptp(part.reshape(rows, columns, 8, 2), axis=2).max(-1) == 0
            tall = flat(blocks[:, :, :, :2]) & flat(blocks[:, :, :, 2:])
            wide = flat(blocks[:, :, :2]) & flat(blocks[:, :, 2:])
            share = float((tall | wide).mean())
            if share > best[0]:
                best = share, (x, y)
    return best[1]


def layout(sizes, phases, padding, block, limit):
    """Thử mọi bề rộng và mọi cách đặt trong phases, chọn atlas ít điểm ảnh nhất. Trả (rộng, cao, vị trí hình).

    Mỗi phần tử của phases cho số dư của (x, y) chia cho block mà từng hình phải giữ.
    """
    cells = [(w + padding, h + padding) for w, h in sizes]
    up = lambda n: (n + block - 1) // block * block
    orders = list(dict.fromkeys(tuple(sorted(range(len(cells)), key=lambda i: (*rule(*cells[i]), i))) for rule in ORDERS))
    area, best = sum(w * h for w, h in cells), None
    first = up(max(w for w, _ in cells) + padding)
    last = min(limit, max(first + block, up(int((area * 2) ** 0.5))))
    for phase in phases:
        corners = [(x - padding, y - padding) for x, y in phase]
        for width in range(first, last + 1, block):
            for order in orders:
                tallest = limit if best is None else min(limit, (best[0] - 1) // width)
                found = skyline(cells, corners, order, width - padding, block, tallest // block * block - padding)
                if found:
                    height = up(found[0] + padding)
                    best = width * height, width, height, found[1]
    if best is None:
        raise ValueError(f"{len(sizes)} hình không vừa atlas {limit} x {limit}")
    _, width, height, places = best
    return width, height, [(x + padding, y + padding) for x, y in places]


def pack(sprites, padding, block, max_size, align):
    """Trả (điểm ảnh của atlas, các hàng parts.json)."""
    if align == "character":
        phases = [[(s.dx + x, s.dy + y) for s in sprites] for y in range(block) for x in range(block)]
    elif align == "source":
        phases = [[(-x, -y) for x, y in (old_grid(s.pixels) for s in sprites)]]
    else:
        raise ValueError(f"align phải là character hoặc source, đang là {align}")
    width, height, places = layout([s.pixels.shape[1::-1] for s in sprites], phases, padding, block, max_size)
    atlas = np.zeros((height, width, 4), np.uint8)
    rows = []
    for sprite, (x, y) in zip(sprites, places):
        h, w = sprite.pixels.shape[:2]
        atlas[y:y + h, x:x + w] = sprite.pixels
        rows.append([sprite.frame, sprite.part, x, y, w, h, sprite.dx, sprite.dy])
    return atlas, rows
