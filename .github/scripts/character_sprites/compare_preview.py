"""Ghép Legacy bên trái và A3 bên phải trên cùng mốc thời gian và pivot."""

from bisect import bisect_right
from itertools import accumulate

from PIL import Image, ImageDraw, ImageFont

from package import gif_delays


def comparison_tiles(meta, legacy, sheet, padding):
    """Trả ảnh và pivot pixel góc trên trái của từng bản, không dịch theo silhouette."""
    width, height = meta["canvas"]
    dx, dy = padding
    lw, lh = legacy[0][meta["directions"][0]].size
    px, py = meta["import_settings"]["pivot_normalized"]
    anchors = [(dx, lh - dy), (round(px * width), height - round(py * height))]
    a3 = [{} for _ in meta["frames"]]
    for cell in meta["cells"]:
        x, y, w, h = cell["rect"]
        a3[cell["local_frame"]][cell["direction"]] = sheet.crop((x, y, x + w, y + h))
    return (legacy, a3), anchors


def relative_box(box, anchor):
    ax, ay = anchor
    x0, y0, x1, y1 = box
    return x0 - ax, y0 - ay, x1 - ax, y1 - ay


def save_comparison(dest, meta, legacy, sheet, padding):
    dirs = meta["directions"]
    (legacy, a3), anchors = comparison_tiles(meta, legacy, sheet, padding)
    bounds = []
    for frames, anchor in zip((legacy, a3), anchors):
        for row in frames:
            for image in row.values():
                box = image.getchannel("A").getbbox()
                if box:
                    bounds.append(relative_box(box, anchor))
    if not bounds:
        raise ValueError("Hai bản đều thiếu silhouette")
    # Dùng một vùng cắt cho cả hai bản, tất cả hướng và mọi frame.
    crop = (
        min(b[0] for b in bounds) - 8,
        min(b[1] for b in bounds) - 8,
        max(b[2] for b in bounds) + 8,
        max(b[3] for b in bounds) + 8,
    )
    tw, th = crop[2] - crop[0], crop[3] - crop[1]
    cw, ch = 2 * tw + 20, th + 52
    cols = 4 if cw * 4 <= 1080 else 2
    total = len(a3) * meta["cell_duration_ms"]
    ends_a = list(accumulate(gif_delays(len(a3), total / len(a3))))
    ends_l = list(accumulate(gif_delays(len(legacy), total / len(legacy))))
    times = sorted({0, *ends_a, *ends_l})
    frames, delays = [], []
    font = ImageFont.load_default(size=14)
    for start, end in zip(times, times[1:]):
        ai, li = bisect_right(ends_a, start), bisect_right(ends_l, start)
        board = Image.new("RGB", (cols * cw, (8 // cols) * ch + 35), "#33343c")
        draw = ImageDraw.Draw(board)
        draw.text(
            (12, 8),
            f"{meta['asset_id']}  /  {meta['client_action']}     {start} ms",
            font=font,
        )
        for i, direction in enumerate(dirs):
            x, y = i % cols * cw, 35 + i // cols * ch
            draw.rectangle((x + 2, y + 2, x + cw - 3, y + ch - 3), outline="#686975")
            draw.text((x + cw // 2, y + 4), direction, anchor="mt", font=font)
            for j, (tile, label) in enumerate(
                ((legacy[li][direction], "Legacy"), (a3[ai][direction], "A3"))
            ):
                ax, ay = anchors[j]
                patch = tile.crop(relative_box(crop, (-ax, -ay)))
                ox = x + 8 + j * (tw + 4)
                board.paste(patch, (ox, y + 23), patch)
                draw.text((ox + tw // 2, y + th + 27), label, anchor="mt", font=font)
        frames.append(board)
        delays.append(end - start)
    frames[0].save(
        dest,
        save_all=True,
        append_images=frames[1:],
        duration=delays,
        loop=0,
        disposal=2,
    )
    with Image.open(dest) as saved:
        if saved.n_frames != len(delays):
            raise ValueError("GIF đối chiếu thiếu frame")
        for i, delay in enumerate(delays):
            saved.seek(i)
            if saved.info["duration"] != delay:
                raise ValueError("GIF đối chiếu sai timing")
