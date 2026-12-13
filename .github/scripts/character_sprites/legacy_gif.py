"""Xuất GIF tám hướng từ cùng renderer Legacy với CI."""
import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image
from legacy import compose, index_bundles, local_index, resolve
from legacy_profile import CONFIG, DIRECTIONS, character, client_sorter, profiles
from package import gif_delays


def atlas(path, boards, duration, loop):
    images = []
    for row in boards:
        w, h = row["S"].size
        image = Image.new("RGB", (4*w, 2*h), (55, 58, 65))
        for i, name in enumerate(DIRECTIONS):
            tile = row[name]
            if not tile.getchannel("A").getbbox():
                raise ValueError(f"Ô trống {path.stem}/{name}/{len(images)}")
            image.paste(tile, (i%4*w, i//4*h), tile.getchannel("A"))
        images.append(image)
    delays = gif_delays(len(images), duration / len(images))
    images[0].save(path, save_all=True, append_images=images[1:], duration=delays,
                   disposal=2, optimize=False, **({"loop": 0} if loop else {}))
    with Image.open(path) as saved:
        if saved.n_frames != len(images) or saved.info.get("loop") != (0 if loop else None):
            raise ValueError(f"GIF sai số pose hoặc loop: {path}")
        for i, delay in enumerate(delays):
            saved.seek(i)
            if saved.info["duration"] != delay:
                raise ValueError(f"GIF sai timing: {path}/{i}")
    return delays


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("designer", type=Path)
    parser.add_argument("out", type=Path)
    parser.add_argument("actions", nargs="*")
    parser.add_argument("--sex", choices=["Male", "Female"], default="Male")
    parser.add_argument("--resources", type=Path)
    parser.add_argument("--duration-ms", type=int)
    parser.add_argument("--loop", action=argparse.BooleanOptionalAction)
    for key in ("armor", "helm", "weapon", "mantle", "horse"):
        parser.add_argument("--" + key)
    args = parser.parse_args()
    options = {k: None if v == "none" else v for k in
               ("armor", "helm", "weapon", "mantle", "horse") if (v := getattr(args,k))}
    sorter = client_sorter(args.designer, args.sex)
    commit = CONFIG["resource_commit"]
    index = local_index(args.resources) if args.resources else index_bundles(commit)
    args.out.mkdir(parents=True, exist_ok=True)
    for name in args.actions or profiles():
        meta = character(name, args.sex, options=options)
        entries = resolve(index, meta)
        boards, pad = compose(meta, entries, sorter, args.resources)
        duration = args.duration_ms
        if duration is None:
            duration = 500 if name.endswith("Die") else 520 if name.endswith(("Walk", "Run")) else 1000
        loop = args.loop if args.loop is not None else name.endswith(("Stand", "Walk", "Run"))
        path = args.out / (name + ".gif")
        delays = atlas(path, boards, duration, loop)
        report = dict(commit=commit, bundles=entries, padding=pad, delays=delays, loop=loop,
                      sha256=hashlib.sha256(path.read_bytes()).hexdigest())
        path.with_suffix(".json").write_text(json.dumps(report, indent=2))
        print(name, len(boards), pad, flush=True)


if __name__ == "__main__":
    main()
