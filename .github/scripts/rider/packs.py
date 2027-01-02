"""Đọc gói hình của client Godot và ZIP sprite thành mảng [khung, hướng, lớp] trên ô 320 x 320."""
import base64
import io
import json
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from zipfile import ZipFile

import numpy as np
from PIL import Image

CONFIG = json.loads(Path(__file__).with_name("config.json").read_text())
DIRECTIONS = "S SW W NW N NE E SE".split()
PART = {"HEAD": 0, "HAIR": 1, "BODY": 5, "LEFTHAND": 6, "RIGHTHAND": 7,
        "HORSEFONT": 12, "HORSEMID": 13, "HORSEBACK": 14}
HORSE = ("HORSEFONT", "HORSEMID", "HORSEBACK")
SIZE = 320
ORIGIN = 160, 180  # điểm neo của client trong ô


def gh(path):
    return json.loads(subprocess.check_output(["gh", "api", f"repos/{CONFIG['resource_repo']}/{path}"]))


def tree(sha, *names):
    for name in names:
        sha = next((e["sha"] for e in gh("git/trees/" + sha)["tree"] if e["path"] == name), None)
        if sha is None:
            raise ValueError("Nhánh tài nguyên thiếu " + "/".join(names))
    return {e["path"]: e["sha"] for e in gh("git/trees/" + sha)["tree"]}


def unpack(data):
    """[[khung, mã lớp, ảnh đã đặt vào ô]] của một gói <động tác>_<hướng>.zip."""
    with ZipFile(io.BytesIO(data)) as package:
        sheet = Image.open(io.BytesIO(package.read("clip.png"))).convert("RGBA")
        rows = json.loads(package.read("parts.json"))
    result = []
    for frame, part, x, y, w, h, dx, dy in rows:
        tile = Image.new("RGBA", (SIZE, SIZE))
        tile.paste(sheet.crop((x, y, x + w, y + h)), (ORIGIN[0] + dx, ORIGIN[1] + dy))
        result.append((frame, part, np.asarray(tile)))
    return result


def stack(packs):
    """{lớp: mảng khung x 8 x ô} từ tám gói theo thứ tự hướng."""
    result = {}
    for direction, rows in enumerate(packs):
        frames = sorted({r[0] for r in rows})
        for frame, part, tile in rows:
            shape = (len(frames), 8, SIZE, SIZE, 4)
            result.setdefault(part, np.zeros(shape, np.uint8))[frames.index(frame), direction] = tile
    return result


def legacy(group, action):
    """Hình gốc của một bộ, ví dụ Rider/horse01, ở commit tài nguyên đã ghim."""
    files = tree(CONFIG["resource_commit"], "character", *group.split("/"))
    names = [f"{action}_{i}.zip" for i in range(8)]
    if set(names) - files.keys():
        raise ValueError(f"Hình gốc {group} thiếu {action}")
    with ThreadPoolExecutor(8) as pool:
        blobs = pool.map(lambda n: base64.b64decode(gh("git/blobs/" + files[n])["content"]), names)
        return stack([unpack(b) for b in blobs])


def sprites(archive):
    """ZIP sprite 8 hướng của CI. Trả (manifest, {lớp: mảng})."""
    with ZipFile(archive) as package:
        meta = json.loads(package.read("manifest.json"))
        count = len(meta["frames"])
        width, height = meta["canvas"]
        if meta["directions"] != DIRECTIONS or width != SIZE or height > SIZE:
            raise ValueError("ZIP sai hướng hoặc cỡ ô")
        result = {}
        for role in meta["roles"]:
            if role not in PART:
                continue
            sheet = np.asarray(Image.open(io.BytesIO(package.read(meta["sheets"][role]))).convert("RGBA"))
            tiles = sheet.reshape(8, height, count, width, 4).transpose(2, 0, 1, 3, 4)
            box = np.zeros((count, 8, SIZE, SIZE, 4), np.uint8)
            # Client neo mép dưới ô. Dáng có ô cao hơn 240 được nâng lên theo cách này.
            box[:, :, SIZE - height:] = tiles
            result[PART[role]] = box
    return meta, result


def compose(layers, order, frame, count, direction):
    """Ghép các lớp có mặt theo thứ tự vẽ của client. Nguồn khác số khung thì lấy khung cùng thời điểm."""
    tile = Image.new("RGBA", (SIZE, SIZE))
    for part in order:
        if part in layers:
            source = layers[part]
            tile.alpha_composite(Image.fromarray(source[frame * len(source) // count, direction]))
    return tile


def orders(designer, action, count):
    """Thứ tự vẽ mọi lớp của client, kể cả thú, cho từng hướng và khung."""
    import sys

    sys.path.insert(0, str(Path(designer).resolve() / ".agents/skills/agent-designer/layers"))
    import client_sort

    client_sort.IDS.update({n: i for n, i in PART.items() if n.startswith("HORSE")})
    rules = client_sort.LayerSort(None, "Male")
    names = lambda d, f: [PART[n] for n in rules.order(action, d, d * count + f) if n in PART]
    return [[names(d, f) for f in range(count)] for d in range(8)]
