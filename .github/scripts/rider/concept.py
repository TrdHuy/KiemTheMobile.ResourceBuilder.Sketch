"""CI1: kiểm bốn góc concept của một con thú trước khi dựng 3D.

python concept.py <Rider/Horse/horseNN/concept> --tolerances <tolerances.yml> --out <thư mục>
"""
import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from ruamel.yaml import YAML
from scipy import ndimage

VIEWS = "front", "back", "left", "right"
SIZE = 1024


def silhouette(path):
    """Bóng con thú: nền trong suốt, hoặc nền trơn lấy theo bốn góc ảnh."""
    with Image.open(path) as image:
        if image.format != "PNG":
            raise ValueError(f"{path.name} không phải PNG")
        if image.width != image.height or image.width < SIZE:
            raise ValueError(f"{path.name} phải vuông, từ {SIZE} px, đang là {image.width} × {image.height}")
        image = image.convert("RGBA").resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    pixels = np.asarray(image).astype(int)
    if pixels[..., 3].min() < 32:
        mask = pixels[..., 3] > 128
    else:
        corner = np.concatenate([pixels[a, b, :3].reshape(-1, 3) for a in (slice(0, 24), slice(-24, None))
                                 for b in (slice(0, 24), slice(-24, None))])
        ground = np.median(corner, axis=0)
        if np.abs(corner - ground).max() > 24:
            raise ValueError(f"{path.name}: nền không trơn")
        mask = np.abs(pixels[..., :3] - ground).max(axis=2) > 26
    mask = ndimage.binary_opening(mask, iterations=1)
    labels, count = ndimage.label(mask)
    if not count:
        raise ValueError(f"{path.name}: không thấy con thú")
    sizes = np.bincount(labels.ravel())[1:]
    # Giữ khe giữa chân, chỉ lấp lỗ kim do hoa văn trùng màu nền.
    mask = labels == sizes.argmax() + 1
    holes, count = ndimage.label(~mask)
    small = np.flatnonzero(np.bincount(holes.ravel()) < 400)
    return image, mask | np.isin(holes, small[small > 0])


def bounds(mask):
    y, x = np.nonzero(mask)
    return x.min(), y.min(), x.max() + 1, y.max() + 1


def runs(row):
    """Các đoạn liền nhau trong một hàng điểm."""
    edge = np.diff(np.r_[0, row.astype(int), 0])
    return list(zip(np.flatnonzero(edge == 1), np.flatnonzero(edge == -1)))


def legs(mask, box, low=0.06, high=0.22):
    """Các đoạn cẳng chân trên từng hàng ở phần dưới, tính theo chiều cao con thú."""
    height = box[3] - box[1]
    rows = range(int(box[3] - high * height), int(box[3] - low * height))
    return [[r for r in runs(mask[y]) if r[1] - r[0] > 0.01 * height] for y in rows]


def check(masks, limits):
    rows = []

    def row(title, ok, detail):
        rows.append(dict(check=title, ok=bool(ok), detail=detail))

    boxes = {v: bounds(m) for v, m in masks.items()}
    edge = [v for v, b in boxes.items() if min(b[0], b[1], SIZE - b[2], SIZE - b[3]) < 4]
    row("Không chạm mép", not edge, ", ".join(edge) or "đủ bốn góc")

    # Góc nhìn thẳng đứng bỏ qua đuôi và bờm bay, nên so chiều cao và đường chân đất.
    tall = {v: b[3] - b[1] for v, b in boxes.items()}
    feet = {v: b[3] for v, b in boxes.items()}
    spread = (max(tall.values()) - min(tall.values())) / max(tall.values())
    ground = (max(feet.values()) - min(feet.values())) / SIZE
    row("Cùng tỉ lệ", spread <= limits["height"] and ground <= limits["ground"],
        f"chiều cao lệch {spread:.1%}, đường chân đất lệch {ground:.1%}")

    def frame(mask, box):
        part = Image.fromarray(mask[box[1]:box[3], box[0]:box[2]])
        return np.asarray(part.resize((512, 512)))

    left, right = frame(masks["left"], boxes["left"]), frame(masks["right"], boxes["right"])[:, ::-1]
    same = (left & right).sum() / (left | right).sum()
    row("Hai bên đối xứng", same >= limits["mirror"], f"bóng trái và phải trùng {same:.1%}")

    share = {}
    for view, want in (("front", 2), ("back", 2), ("left", 2), ("right", 2)):
        found = legs(masks[view], boxes[view])
        share[view] = np.mean([len(r) >= want for r in found])
    bad = [v for v, s in share.items() if s < limits["leg_gap"]]
    row("Khe chân", not bad, ", ".join(f"{v} {s:.0%}" for v, s in share.items()) + " số hàng thấy khe")

    tail = {}
    for view in ("left", "right"):
        mask, (x0, y0, x1, y1) = masks[view], boxes[view]
        if head_right(mask, boxes[view]):
            mask, x0, x1 = mask[:, ::-1], SIZE - x1, SIZE - x0
        # Đầu ở bên trái. Cắt ngang dưới mông: mảnh ngoài cùng bên phải là đuôi, nếu nó chạm đất thì đã dính chân.
        h = y1 - y0
        part, _ = ndimage.label(mask[int(y0 + 0.68 * h):y1])
        reach = part[:, int(x1 - 0.06 * (x1 - x0)):]
        ground = set(part[-max(1, int(0.03 * h)):].ravel()) - {0}
        tail[view] = not (set(reach.ravel()) - {0}) & ground
    row("Đuôi rời chân", all(tail.values()), ", ".join(f"{v} {'rời' if ok else 'dính'}" for v, ok in tail.items()))

    seat = {}
    for view in ("left", "right"):
        mask, (x0, y0, x1, y1) = masks[view], boxes[view]
        if head_right(mask, boxes[view]):
            mask, x0, x1 = mask[:, ::-1], SIZE - x1, SIZE - x0
        h = y1 - y0
        # Chỗ ngồi nằm giữa chân trước cùng và chân sau cùng, đoạn sát mép sau là đuôi.
        low = [[q for q in r if q[1] < x1 - 0.03 * (x1 - x0)] for r in legs(mask, (x0, y0, x1, y1))]
        low = [r for r in low if len(r) >= 2]
        if not low:
            seat[view] = 0, 0
            continue
        front = np.median([np.mean(r[0]) for r in low])
        rear = np.median([np.mean(r[-1]) for r in low])
        a, b = int(front + 0.35 * (rear - front)), int(front + 0.65 * (rear - front))
        top = np.array([np.flatnonzero(mask[:, x])[0] for x in range(a, b)])
        seat[view] = (y1 - np.median(top)) / h, np.ptp(top) / h
    low, high = limits["seat_height"]
    ok = all(low <= s <= high and p <= limits["seat_flat"] for s, p in seat.values())
    row("Chỗ ngồi", ok, ", ".join(f"{v}: cao {s:.0%} chiều cao thú, gồ ghề {p:.1%}" for v, (s, p) in seat.items()))
    return rows


def head_right(mask, box):
    """Đầu là phía có điểm cao nhất của bóng."""
    x0, y0, x1, y1 = box
    top = mask[y0:y0 + max(1, int(0.12 * (y1 - y0)))]
    return np.nonzero(top)[1].mean() > (x0 + x1) / 2


def board(images, masks, rows, out):
    path = Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")
    text = ImageFont.truetype(path, 22) if path.is_file() else ImageFont.load_default(22)
    sheet = Image.new("RGB", (4 * 480, 2 * 480 + 34), "#60665c")
    draw = ImageDraw.Draw(sheet)
    for i, view in enumerate(VIEWS):
        image = images[view].resize((480, 480))
        sheet.paste(image, (i * 480, 34), image)
        sheet.paste(Image.fromarray(masks[view]).convert("L").resize((480, 480)), (i * 480, 514))
        draw.text((i * 480 + 8, 4), view, fill="white", font=text)
    sheet.save(out)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("folder", type=Path)
    p.add_argument("--tolerances", type=Path, required=True)
    p.add_argument("--out", type=Path, required=True)
    args = p.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    rows = []
    missing = [v for v in VIEWS if not (args.folder / (v + ".png")).is_file()]
    try:
        if missing:
            raise ValueError("Thiếu " + ", ".join(v + ".png" for v in missing))
        pairs = {v: silhouette(args.folder / (v + ".png")) for v in VIEWS}
        masks = {v: m for v, (_, m) in pairs.items()}
        rows.append(dict(check="Đủ góc", ok=True, detail="bốn ảnh PNG vuông, nền trơn"))
        rows += check(masks, YAML(typ="safe").load(args.tolerances)["concept"])
        board({v: i for v, (i, _) in pairs.items()}, masks, rows, args.out / "concept.png")
    except ValueError as error:
        rows.append(dict(check="Đủ góc", ok=False, detail=str(error)))
    (args.out / "checks.json").write_text(json.dumps(rows, ensure_ascii=False, indent=2) + "\n")
    for r in rows:
        print("ĐẠT  " if r["ok"] else "TRƯỢT", r["check"], "·", r["detail"])
    return 0 if all(r["ok"] for r in rows) else 1


if __name__ == "__main__":
    sys.exit(main())
