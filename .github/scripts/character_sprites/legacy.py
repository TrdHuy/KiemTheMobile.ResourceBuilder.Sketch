"""Tìm bundle theo đường dẫn logic ở revision đã ghim và ghép sprite Legacy."""

import argparse
import base64
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
import hashlib
import io
import math
import json
from pathlib import Path
import re
import subprocess
import sys
from zipfile import ZipFile

from PIL import Image
import UnityPy

from compare_preview import save_comparison
from legacy_profile import CONFIG, DIRECTIONS, character, client_sorter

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


def local_index(root):
    raw = subprocess.check_output(["git", "-C", root, "ls-tree", "-r", CONFIG["resource_commit"]])
    index = defaultdict(list)
    for line in raw.decode().splitlines():
        info, path = line.split("\t", 1)
        match = re.fullmatch(r"CharacterActionSet_\d+/Data/Resources/(CharacterActionSet/.*\.unity3d)", path)
        if match:
            index[match[1]].append((path, info.split()[2]))
    return index


def load_bundle(entry, root=None):
    if root:
        data = (root / entry["path"]).read_bytes()
    else:
        data = base64.b64decode(api("blobs/" + entry["sha"])["content"])
    if hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest() != entry["sha"]:
        raise ValueError("Sai SHA blob " + entry["path"])
    return data


def resolve(index, meta):
    chosen = []
    missing = []
    for i, direction in enumerate(meta["directions"]):
        for group in meta["groups"]:
            folder = Path(group["path"])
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


def compose(meta, entries, sorter, root=None, *, armor=None):
    if list(meta["directions"]) != DIRECTIONS:
        raise ValueError("Sai thứ tự tám hướng Legacy")
    sprites = defaultdict(dict)
    width, height = meta["canvas"]
    bounds = [0, 0, width, height]
    with ThreadPoolExecutor(4) as pool:
        for entry, data in zip(entries, pool.map(lambda e: load_bundle(e, root), entries)):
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
                pivot = sprite.m_Pivot
                if not all(math.isfinite(v) for v in (pivot.x, pivot.y)):
                    raise ValueError("Pivot không hữu hạn: " + sprite.m_Name)
                x = round(-pivot.x * im.width)
                y = height - round((1 - sprite.m_Pivot.y) * im.height)
                if abs(x) > 2 * width or abs(y) > 2 * height:
                    raise ValueError("Pivot ngoài vùng render: " + sprite.m_Name)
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
    mixed = []
    for t in range(count):
        row, hybrid = {}, {}
        for i, direction in enumerate(directions):
            frame_id = ids[i][t]
            parts = sprites[direction, frame_id]
            if "HEAD" in parts and "HAIR" in meta["roles"]:
                # Mũ kín của Legacy (ví dụ helm09) không có lớp tóc, coi như trống.
                parts.setdefault("HAIR", (Image.new("RGBA", (1, 1)), 0, 0))
            absent = set(meta["roles"]) - parts.keys()
            if absent:
                raise Missing(
                    f"{direction}, frame {frame_id}, thiếu " + ", ".join(sorted(absent))
                )
            tile = Image.new("RGBA", (w, h))
            assembled = Image.new("RGBA", (w, h)) if armor else None
            if armor:
                pose = t * len(meta["frames"]) // count
                cell = meta["cells"][i * len(meta["frames"]) + pose]
                if cell["direction"] != direction or cell["local_frame"] != pose:
                    raise ValueError("Sai thứ tự ô trong ZIP adapter")
                left, top, cw, ch = cell["rect"]
            for role in sorter.order(meta["client_action"], i, frame_id):
                if role in parts:
                    im, x, y = parts[role]
                    tile.alpha_composite(im, (x + pad_x, y + pad_y))
                if armor and role in armor:
                    patch = armor[role].crop((left, top, left + cw, top + ch))
                    assembled.alpha_composite(patch, (pad_x, pad_y))
                elif armor and role in parts:
                    assembled.alpha_composite(im, (x + pad_x, y + pad_y))
            if armor:
                hybrid[direction] = assembled
            row[direction] = tile
        boards.append(row)
        mixed.append(hybrid)
    if armor:
        return boards, (pad_x, pad_y), mixed
    return boards, (pad_x, pad_y)


def render(meta, entries, sorter, sheet, dest, root=None, adapted=None):
    if adapted:
        with ZipFile(adapted) as package:
            other = json.loads(package.read("manifest.json"))
            for key in ("asset_id", "client_action", "directions", "cells", "canvas", "pivot_px_top_left",
                        "frames", "cell_duration_ms", "loop"):
                if other[key] != meta[key]:
                    raise ValueError(f"ZIP Legacy Adapter khác A3 tại {key}")
            if other["provenance"]["variant"] != "legacy":
                raise ValueError("Sai loại ZIP Legacy Adapter")
            def layer(role):
                return Image.open(io.BytesIO(package.read(other["sheets"][role]))).convert("RGBA")
            armor = {k: layer(k) for k in ("BODY", "LEFTHAND", "RIGHTHAND")}
            boards, padding, mixed = compose(meta, entries, sorter, root, armor=armor)
            save_comparison(dest, meta, boards, sheet, padding, layer("combined"), mixed)
    else:
        boards, padding = compose(meta, entries, sorter, root)
        save_comparison(dest, meta, boards, sheet, padding)
    return len(boards)


def run(folder, designer, root=None):
    commit = CONFIG["resource_commit"]
    archives = sorted(folder.glob("*/*.zip"))
    if not archives:
        raise ValueError("Thiếu ZIP A3")
    index = local_index(root) if root else index_bundles(commit)
    failed = False
    for archive in archives:
        report = {"commit": commit}
        try:
            with ZipFile(archive) as package:
                meta = json.loads(package.read("manifest.json"))
                sheet = Image.open(io.BytesIO(package.read(meta["sheets"]["combined"]))).convert("RGBA")
            action = meta["client_action"]
            profile = character(action, meta["sex"], manifest=meta)
            meta.update(groups=profile["groups"], roles=profile["roles"])
            entries = resolve(index, meta)
            report["equipment"] = [item["path"].split("/")[-1] for item in profile["groups"]]
            report["bundles"] = entries
            adapted = folder / "legacy" / archive.relative_to(folder)
            report["adapter"] = adapted.is_file()
            report["frames"] = render(
                meta,
                entries,
                client_sorter(designer, meta["sex"]),
                sheet,
                archive.parent / "compare.gif", root, adapted if report["adapter"] else None,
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
    p.add_argument("--resources", type=Path)
    args = p.parse_args()
    sys.exit(run(args.folder, args.designer, args.resources))
