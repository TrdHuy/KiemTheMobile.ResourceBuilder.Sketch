"""Chọn action phụ thuộc vào file thay đổi cho mỗi kiểu build."""

import argparse
import json
import re
import subprocess
from pathlib import Path


def select(model, changed):
    model = model.resolve()
    scripts = Path.cwd() / ".github/scripts/character_sprites"
    workflow = scripts.parents[1] / "workflows/build-character-sprites.yml"
    shared = {model, workflow, model.with_name("render.model.json")}
    if model.suffix == ".yml":
        shared.update({model.with_name("rig.yml"), model.with_name("parts.json")})
        clips = {
            p.name.removesuffix(".action.yml"): {
                p,
                p.with_name(p.name.replace(".action.yml", ".render.json")),
            }
            for p in sorted((model.parent / "actions").glob("*.action.yml"))
        }
    else:
        config = json.loads(model.read_text())["render"]
        shared.add(model.parent / config["config"])
        clips = {}
        for action, relative in config["actions"].items():
            clip = (model.parent / relative).resolve()
            if json.loads(clip.read_text())["client_action"] != action:
                raise ValueError(f"Action trong {clip.name} khác {action}")
            clips[action] = {clip}
    if any(not re.fullmatch(r"[A-Za-z0-9_]+", name) for name in clips):
        raise ValueError("Tên action không hợp lệ")
    if not changed or changed & shared or any(p.is_relative_to(scripts) for p in changed):
        return list(clips)
    return [name for name, paths in clips.items() if changed & paths]


def matrix(model, changed):
    builds = []
    for kind, path in [("yaml", model.with_suffix(".yml")), ("bang", model)]:
        if not path.is_file():
            continue
        actions = select(path, changed)
        if not actions:
            continue
        builds.append({"kind": kind, "model": str(path), "actions": " ".join(actions)})
    if not builds:
        raise ValueError("Diff thiếu action hoặc cấu hình Armor00 để build")
    return {"include": builds}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path)
    parser.add_argument("--base")
    parser.add_argument("--matrix", action="store_true")
    args = parser.parse_args()
    changed = set()
    if args.base:
        diff = subprocess.check_output(["git", "diff", "--name-only", "-z", args.base + "...HEAD"])
        changed = {Path(p.decode()).resolve() for p in diff.split(b"\0") if p}
        if not changed:
            raise ValueError("Diff PR trống")
    if args.matrix:
        print(json.dumps(matrix(args.model, changed)))
    else:
        names = select(args.model, changed)
        if not names:
            raise ValueError("Diff thiếu action hoặc cấu hình Armor00 để build")
        print("\n".join(names))
