"""GIF đối chiếu một động tác: hình gốc, A3, A3 có người Legacy, A3 có người A3, đủ tám hướng."""
import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "character_sprites")]
import packs
from package import gif_delays

COLUMNS = "Hình gốc", "A3", "A3 + người Legacy", "A3 + người A3"
BACK = "#60665c"
HEAD = 22


def font():
    for name in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf"):
        if Path(name).is_file():
            return ImageFont.truetype(name, 13)
    return ImageFont.load_default(13)


def boards(meta, sets, orders):
    count = len(meta["frames"])
    tiles = [[[packs.compose(layers, orders[d][f], f, count, d) for layers in sets] for d in range(8)] for f in range(count)]
    boxes = [t.getchannel("A").getbbox() for row in tiles for line in row for t in line]
    boxes = [b for b in boxes if b]
    box = (min(b[0] for b in boxes) - 4, min(b[1] for b in boxes) - 4, max(b[2] for b in boxes) + 4, max(b[3] for b in boxes) + 4)
    w, h = box[2] - box[0], box[3] - box[1]
    text = font()
    for row in tiles:
        # Hai khối cạnh nhau, mỗi khối bốn hướng.
        board = Image.new("RGB", (w * 8 + 8, HEAD + h * 4), BACK)
        draw = ImageDraw.Draw(board)
        for d, line in enumerate(row):
            left, top = d // 4 * (w * 4 + 8), HEAD + d % 4 * h
            for c, tile in enumerate(line):
                if d % 4 == 0:
                    draw.text((left + c * w + 6, 3), COLUMNS[c], fill="white", font=text)
                part = tile.crop(box)
                board.paste(part, (left + c * w, top), part)
            draw.text((left + 4, top + 2), packs.DIRECTIONS[d], fill="white", font=text)
        draw.rectangle((w * 4, 0, w * 4 + 7, board.height), fill="#33343c")
        yield board


def save(archive, person, designer, out):
    """Trả các khung đã ghép để cắt ảnh lỗi khi cần."""
    meta, horse = packs.sprites(archive)
    action = meta["client_action"]
    _, a3 = packs.sprites(person)
    old = packs.legacy("Rider/" + meta["asset_id"], action)
    rider = {}
    for group in packs.CONFIG["legacy_rider"]:
        rider.update(packs.legacy(group, action))
    frames = list(boards(meta, [old, horse, {**horse, **rider}, {**horse, **a3}],
                         packs.orders(designer, action, len(meta["frames"]))))
    palette = frames[0].quantize(255, dither=Image.Dither.NONE)
    small = [f.quantize(palette=palette, dither=Image.Dither.NONE) for f in frames]
    small[0].save(out, save_all=True, append_images=small[1:], duration=gif_delays(len(small), meta["cell_duration_ms"]),
                  loop=0, optimize=False)
    return meta, frames


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    for name in ("archive", "person", "designer", "out"):
        p.add_argument(name, type=Path)
    save(**vars(p.parse_args()))
