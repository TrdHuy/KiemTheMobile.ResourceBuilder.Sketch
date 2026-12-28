"""Tạo ảnh đối chiếu #362 từ master và gói ktmcli đã ghim."""
import argparse
import hashlib
import json
from pathlib import Path
from zipfile import ZipFile

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent
CANVAS = (10240, 8192)
TILE = 2048
PLACES = {
    "Cổng nam": (653, 975),
    "NPC sân làng": (487, 524),
    "Cầu đá": (1136, 457),
    "Rừng trúc": (718, 218),
}


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def legacy_canvas(pack):
    canvas = Image.new("RGB", CANVAS)
    with ZipFile(pack) as tiles:
        expected = {f"t{i}.webp" for i in range(1, 21)}
        if len(tiles.namelist()) != 20 or set(tiles.namelist()) != expected:
            raise ValueError("Gói map 5 phải có đúng t1.webp đến t20.webp")
        for index in range(20):
            with Image.open(tiles.open(f"t{index + 1}.webp")) as tile:
                if tile.size != (TILE, TILE):
                    raise ValueError(f"Sai kích thước tile {index + 1}")
                canvas.paste(tile, (index % 5 * TILE, (3 - index // 5) * TILE))
    return canvas


def actor_frame(pack):
    with ZipFile(pack) as archive:
        clip = json.loads(archive.read("index.json"))["FreeNormalStand"]
        pose = clip["poses"][0]
        left = min(r[4] for r in pose)
        top = min(r[5] for r in pose)
        right = max(r[4] + r[2] for r in pose)
        bottom = max(r[5] + r[3] for r in pose)
        frame = Image.new("RGBA", (right - left, bottom - top))
        with Image.open(archive.open("FreeNormalStand.png")) as sheet:
            sheet = sheet.convert("RGBA")
            for x, y, w, h, dx, dy in pose:
                frame.alpha_composite(sheet.crop((x, y, x + w, y + h)), (dx - left, dy - top))
        x0, y0, x1, y1 = frame.getbbox()
        return frame.crop((x0, y0, x1, y1)), (left + x0, top + y0 - 20)


def crop_scene(image, center, frame, offset, zoom, native=False):
    size = (550, 340)
    left, top = (center[0] - 275 / zoom, center[1] - 214 / zoom)
    right, bottom = (left + size[0] / zoom, top + size[1] / zoom)
    if native:
        sx, sy = image.width / CANVAS[0], image.height / CANVAS[1]
        left, top, right, bottom = left * sx, top * sy, right * sx, bottom * sy
    panel = image.transform(
        size, Image.Transform.EXTENT, (left, top, right, bottom), Image.Resampling.BICUBIC
    )
    sprite = frame.resize((frame.width * zoom, frame.height * zoom), Image.Resampling.NEAREST)
    panel.paste(sprite, (275 + offset[0] * zoom, 214 + offset[1] * zoom), sprite)
    return panel


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("images", type=Path)
    parser.add_argument("actors", type=Path)
    parser.add_argument("--legacy-center", nargs=2, type=int, default=(4530, 5150))
    parser.add_argument("--upscaled", type=Path, help="Ghép trên master đã upscale, giữ ảnh concept")
    args = parser.parse_args()
    output = ROOT / "evidence"
    output.mkdir(exist_ok=True)
    master_path = ROOT / "master-native.png"
    master = Image.open(master_path).convert("RGB")
    legacy = legacy_canvas(args.images)
    frame, offset = actor_frame(args.actors)
    font = ImageFont.truetype("DejaVuSans.ttf", 19)

    if args.upscaled:
        upscaled = Image.open(args.upscaled).convert("RGB")
        if upscaled.size != CANVAS:
            parser.error(f"Ảnh upscale cần đúng {CANVAS[0]} × {CANVAS[1]}")
        save_scale_sheets(master, legacy, frame, offset, args.legacy_center, output, upscaled)
        return

    thumb = legacy.resize((1250, 1000), Image.Resampling.LANCZOS)
    draw = ImageDraw.Draw(thumb)
    for row in range(4):
        for col in range(5):
            x, y = col * 250, row * 250
            draw.rectangle((x, y, x + 249, y + 249), outline="white")
            draw.rectangle((x + 5, y + 5, x + 39, y + 31), fill="#172326")
            draw.text((x + 9, y + 6), str((3 - row) * 5 + col + 1), font=font, fill="white")
    thumb.save(output / "map5-orientation.jpg", quality=91)

    overlay = master.copy()
    draw = ImageDraw.Draw(overlay)
    route = [(653, 1018), (653, 975), (580, 745), (487, 524), (859, 497),
             (949, 467), (1136, 457), (1289, 510), (1346, 367), (1253, 222),
             (1120, 177), (958, 210), (718, 218), (577, 235), (485, 274),
             (501, 380), (487, 524)]
    draw.line(route, fill="#182729", width=10, joint="curve")
    draw.line(route, fill="#fff3a9", width=4, joint="curve")
    for name, (x, y) in PLACES.items():
        draw.ellipse((x - 8, y - 8, x + 8, y + 8), fill="#fff3a9", outline="#182729", width=3)
        draw.text((x + 12, y - 23), name, font=font, fill="white", stroke_width=2, stroke_fill="#182729")
    overlay.save(output / "layout.jpg", quality=91)

    save_scale_sheets(master, legacy, frame, offset, args.legacy_center, output)

    for path in (master_path, args.images, args.actors):
        print(f"{digest(path)}  {path.name}")
    print(f"Master {master.size}, map 5 {legacy.size}, sprite {frame.size}, offset {offset}")


def save_scale_sheets(master, legacy, frame, offset, legacy_center, output, upscaled=None):
    font = ImageFont.truetype("DejaVuSans.ttf", 19)
    for zoom in (1, 2):
        crops = [("Giang Tân Thôn", crop_scene(legacy, legacy_center, frame, offset, zoom))]
        for name in ("NPC sân làng", "Cầu đá", "Rừng trúc"):
            x, y = PLACES[name]
            center = (x * CANVAS[0] / master.width, y * CANVAS[1] / master.height)
            if upscaled is None:
                panel = crop_scene(master, center, frame, offset, zoom, native=True)
            else:
                # upscale.py fit theo chiều cao rồi lặp hai cột biên mỗi bên.
                width = round(master.width * CANVAS[1] / master.height)
                center = ((CANVAS[0] - width) // 2 + x * width / master.width, center[1])
                panel = crop_scene(upscaled, center, frame, offset, zoom)
            crops.append((name, panel))
        sheet = Image.new("RGB", (1120, 750), "#172326")
        draw = ImageDraw.Draw(sheet)
        for i, (label, panel) in enumerate(crops):
            x, y = (i % 2) * 560 + 5, (i // 2) * 375
            draw.text((x, y + 4), f"{label} · zoom {zoom}×", fill="white", font=font)
            sheet.paste(panel, (x, y + 29))
        if upscaled is None:
            sheet.save(output / f"scale-{zoom}x.jpg", quality=94, subsampling=0)
        else:
            sheet.save(output / f"upscaled-sprite-{zoom}x.png")


if __name__ == "__main__":
    main()
