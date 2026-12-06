"""Chọn action đã đăng ký cho Armor00 từ diff PR."""

import argparse
import json
from pathlib import Path
import re
import subprocess


def select(model, changed):
    actions = json.loads(model.read_text())["render"]
    clips = {}
    for name, relative in actions["actions"].items():
        if not re.fullmatch(r"[A-Za-z0-9_]+", name):
            raise ValueError(f"Tên action không hợp lệ: {name}")
        clip = (model.parent / relative).resolve()
        spec = json.loads(clip.read_text())
        if spec["client_action"] != name:
            raise ValueError(f"Action trong {clip.name} khác {name}")
        inputs = {clip}
        if name in actions.get("action_configs", {}):
            inputs.add((model.parent / actions["action_configs"][name]).resolve())
        if spec.get("weapon"):
            weapon = (clip.parent / spec["weapon"]).resolve()
            asset = json.loads(weapon.read_text())["asset"]
            inputs.update((weapon, (weapon.parent / asset).resolve()))
        clips[name] = inputs
    edited = [name for name, inputs in clips.items() if inputs & changed]
    if edited:
        return edited
    if (
        not changed
        or model.resolve() in changed
        or (model.parent / actions["config"]).resolve() in changed
    ):
        return list(clips)
    scripts = Path(__file__).resolve().parent
    workflow = scripts.parents[1] / "workflows/build-character-sprites.yml"
    if all(p.is_relative_to(scripts) or p == workflow for p in changed):
        return list(clips)
    raise ValueError("Diff thiếu action hoặc cấu hình Armor00 để build")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path)
    parser.add_argument("--base")
    args = parser.parse_args()
    changed = set()
    if args.base:
        diff = subprocess.check_output(
            ["git", "diff", "--name-only", "-z", args.base + "...HEAD"]
        )
        changed = {Path(p.decode()).resolve() for p in diff.split(b"\0") if p}
        if not changed:
            raise ValueError("Diff PR trống")
    names = select(args.model, changed)
    if not names:
        raise ValueError("Không có action đã đăng ký")
    print("\n".join(names))
