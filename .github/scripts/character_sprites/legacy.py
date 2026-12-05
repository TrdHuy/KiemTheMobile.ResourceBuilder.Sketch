"""Tìm bundle theo đường dẫn logic ở revision đã ghim và ghép sprite Legacy."""

import argparse
import base64
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
from zipfile import ZipFile

from PIL import Image, ImageDraw
import UnityPy

from package import gif_delays

REPO = "TrdHuy/KiemTheMobile.Client.Resources_001"


class Missing(Exception):
    """Thiếu dữ liệu sau khi đã đọc thành công nguồn."""


def api(path):
    return json.loads(
        subprocess.check_output(["gh", "api", f"repos/{REPO}/git/{path}"])
    )


def index_bundles(commit):
    root = api("trees/" + commit)
    shards = [
        e for e in root["tree"] if re.fullmatch(r"CharacterActionSet_\d+", e["path"])
    ]
    if not shards or root.get("truncated"):
        raise ValueError("Không đọc được danh sách shard ResourceSource")

    def read(shard):
        tree = api("trees/" + shard["sha"] + "?recursive=1")
        if tree["truncated"]:
            raise ValueError("GitHub trả cây chưa đủ cho " + shard["path"])
        prefix = "Data/Resources/"
        return [
            (e["path"][len(prefix) :], shard["path"] + "/" + e["path"], e["sha"])
            for e in tree["tree"]
            if e["path"].startswith(prefix) and e["path"].endswith(".unity3d")
        ]

    index = defaultdict(list)
    with ThreadPoolExecutor(4) as pool:
        for entries in pool.map(read, shards):
            for logical, path, sha in entries:
                index[logical].append((path, sha))
    return index


def load_bundle(entry):
    blob = api("blobs/" + entry["sha"])
    data = base64.b64decode(blob["content"])
    if hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest() != entry["sha"]:
        raise ValueError("Sai SHA blob " + entry["path"])
    return data


def resolve(index, meta, weapon):
    chosen = []
    missing = []
    for i, direction in enumerate(meta["directions"]):
        for group in meta["groups"]:
            folder = Path(group["path"])
            if weapon and folder.parent.name == "Weapon":
                folder = folder.with_name(weapon)
            logical = f"{folder}/{meta['client_action']}_{i}.unity3d"
            matches = index.get(logical, [])
            if len(matches) > 1:
                raise ValueError(
                    "Trùng đường dẫn " + ", ".join(path for path, _ in matches)
                )
            if not matches:
                missing.append(logical)
                continue
            path, sha = matches[0]
            chosen.append(
                dict(direction=direction, layers=group["layers"], path=path, sha=sha)
            )
    if missing:
        raise Missing(", ".join(missing))
    return chosen


def render(meta, entries, sorter, dest):
    sprites = defaultdict(dict)
    width, height = meta["canvas"]
    bounds = [0, 0, width, height]
    with ThreadPoolExecutor(4) as pool:
        for entry, data in zip(entries, pool.map(load_bundle, entries)):
            for obj in UnityPy.load(data).objects:
                if obj.type.name != "Sprite":
                    continue
                sprite = obj.read()
                role, number = sprite.m_Name.rsplit("_", 1)
                frame = sprites[entry["direction"], int(number)]
                if (
                    role not in entry["layers"]
                    or role in frame
                    or sprite.m_PixelsToUnits != 100
                ):
                    raise ValueError(
                        "Sprite sai layer, trùng ID hoặc sai PPU: " + sprite.m_Name
                    )
                im = sprite.image.convert("RGBA")
                x = round(-sprite.m_Pivot.x * im.width)
                y = height - round((1 - sprite.m_Pivot.y) * im.height)
                frame[role] = (im, x, y)
                box = im.getchannel("A").getbbox()
                if box:
                    bounds = [
                        min(bounds[0], x + box[0]),
                        min(bounds[1], y + box[1]),
                        max(bounds[2], x + box[2]),
                        max(bounds[3], y + box[3]),
                    ]
    directions = meta["directions"]
    ids = [sorted(n for d, n in sprites if d == direction) for direction in directions]
    count = len(ids[0])
    if not count or any(len(seq) != count for seq in ids):
        raise Missing("Số frame Legacy không đủ hoặc khác nhau giữa các hướng")
    if any(seq != list(range(seq[0], seq[0] + count)) for seq in ids):
        raise Missing("Thiếu frame giữa clip Legacy")
    pad_x = max(-bounds[0], bounds[2] - width)
    pad_y = max(-bounds[1], bounds[3] - height)
    w, h = width + 2 * pad_x, height + 2 * pad_y
    boards = []
    for t in range(count):
        board = Image.new("RGB", (4 * w, 2 * (h + 22)), "#33343c")
        draw = ImageDraw.Draw(board)
        for i, direction in enumerate(directions):
            frame_id = ids[i][t]
            parts = sprites[direction, frame_id]
            absent = set(meta["roles"]) - parts.keys()
            if absent:
                raise Missing(
                    f"{direction}, frame {frame_id}, thiếu " + ", ".join(sorted(absent))
                )
            tile = Image.new("RGBA", (w, h))
            for role in sorter.order(meta["client_action"], i, frame_id):
                if role in parts:
                    im, x, y = parts[role]
                    tile.alpha_composite(im, (x + pad_x, y + pad_y))
            left, top = i % 4 * w, i // 4 * (h + 22)
            board.paste(tile, (left, top), tile)
            draw.text(
                (left + w // 2 - 20, top + h),
                f"{direction} {t + 1}/{count}",
                fill="white",
            )
        boards.append(board)
    duration = len(meta["frames"]) * meta["cell_duration_ms"]
    boards[0].save(
        dest,
        save_all=True,
        append_images=boards[1:],
        loop=0,
        disposal=2,
        duration=gif_delays(count, duration / count),
    )
    return count


def run(folder, designer):
    config = json.loads(Path(__file__).with_name("legacy.json").read_text())
    commit = config["resource_commit"]
    sys.path.insert(0, str(designer.resolve() / ".agents/skills/agent-designer/layers"))
    from client_sort import LayerSort

    archives = sorted(folder.glob("*/*.zip"))
    if not archives:
        raise ValueError("Thiếu ZIP A3")
    index = index_bundles(commit)
    failed = False
    for archive in archives:
        report = {"commit": commit}
        try:
            with ZipFile(archive) as package:
                meta = json.loads(package.read("manifest.json"))
            action = meta["client_action"]
            entries = resolve(index, meta, config["weapon_overrides"].get(action))
            report["bundles"] = entries
            report["frames"] = render(
                meta,
                entries,
                LayerSort(None, meta["sex"]),
                archive.parent / "legacy.gif",
            )
            report["status"] = "ok"
        except Missing as exc:
            report.update(status="missing", detail=str(exc))
        except Exception as exc:
            report.update(status="error", detail=str(exc))
            failed = True
        (archive.parent / "legacy.json").write_text(
            json.dumps(report, ensure_ascii=False) + "\n"
        )
    return int(failed)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("folder", type=Path)
    p.add_argument("designer", type=Path)
    args = p.parse_args()
    sys.exit(run(args.folder, args.designer))
