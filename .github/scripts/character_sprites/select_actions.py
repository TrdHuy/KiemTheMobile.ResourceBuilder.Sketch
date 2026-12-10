"""Chọn action phụ thuộc vào file thay đổi để build sprite từ YAML."""

import argparse
import re
import subprocess
from pathlib import Path


def select(model, changed):
    model = model.resolve()
    scripts = Path.cwd() / ".github/scripts/character_sprites"
    workflow = scripts.parents[1] / "workflows/build-character-sprites.yml"
    shared = {model, workflow, *(model.with_name(name) for name in ("rig.yml", "parts.json", "bundle-groups.json"))}
    clips = {
        p.name.removesuffix(".action.yml"): {
            p,
            p.with_name(p.name.removesuffix(".action.yml") + ".render.json"),
        }
        for p in sorted((model.parent / "actions").glob("*.action.yml"))
    }
    if any(not re.fullmatch(r"[A-Za-z0-9_]+", name) for name in clips):
        raise ValueError("Tên action không hợp lệ")
    if not changed or changed & shared or any(p.is_relative_to(scripts) for p in changed):
        return list(clips)
    return [name for name, paths in clips.items() if changed & paths]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path)
    parser.add_argument("--base")
    args = parser.parse_args()
    changed = set()
    if args.base:
        diff = subprocess.check_output(["git", "diff", "--name-only", "-z", args.base + "...HEAD"])
        changed = {Path(p.decode()).resolve() for p in diff.split(b"\0") if p}
        if not changed:
            raise ValueError("Diff PR trống")
    names = select(args.model, changed)
    if not names:
        raise ValueError("Diff thiếu action hoặc cấu hình Armor00 để build")
    print("\n".join(names))
