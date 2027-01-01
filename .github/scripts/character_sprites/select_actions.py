"""Chọn action phụ thuộc vào file thay đổi để build sprite từ YAML."""

import argparse
import re
import subprocess
from pathlib import Path

from variants import base_adapter


def pilot(title):
    # Giới hạn lượt nghiệm thu cấu hình chung cho các action chỉ định.
    # Bộ khác armor00 ghi kèm tên bộ, ví dụ armor01.FreeRun.
    name = r"(?:armor[0-9]+\.)?[A-Za-z0-9_]+"
    match = re.search(rf"(?:^|\s)\[pilot:({name}(?:,{name})*)\](?=\s|$)", title)
    if "[pilot:" in title and not match:
        raise ValueError("Tên action pilot không hợp lệ")
    return match[1].split(",") if match else []


def select(model, changed):
    model = model.resolve()
    scripts = Path.cwd() / ".github/scripts/character_sprites"
    workflow = scripts.parents[1] / "workflows/build-character-sprites.yml"
    shared = {model, workflow, *(model.with_name(name) for name in ("rig.yml", "parts.json", "bundle-groups.json", "legacy-adapter.yml"))}
    clips = {
        p.name.removesuffix(".action.yml"): {
            p,
            p.with_name(p.name.removesuffix(".action.yml") + ".legacy-adapter.yml"),
            p.with_name(p.name.removesuffix(".action.yml") + ".render.json"),
        }
        for p in sorted((model.parent / "actions").glob("*.action.yml"))
    }
    adapter = model.with_name("legacy-adapter.yml")
    base = base_adapter(adapter) if adapter.is_file() else None
    if base:
        # Đổi adapter của model gốc thì dựng lại cả các model kế thừa.
        shared.add(base)
        for name, paths in clips.items():
            # Action có tệp riêng không đổi theo model gốc.
            pose = model.parent / "actions" / f"{name}.legacy-adapter.yml"
            if not pose.is_file() or re.search(r"^source:", pose.read_text(encoding="utf-8"), re.M):
                paths.add(base.parent / "actions" / pose.name)
    if any(not re.fullmatch(r"[A-Za-z0-9_]+", name) for name in clips):
        raise ValueError("Tên action không hợp lệ")
    if not changed or changed & shared or any(p.is_relative_to(scripts) for p in changed):
        return list(clips)
    return [name for name, paths in clips.items() if changed & paths]


def select_armors(root, changed):
    from ruamel.yaml import YAML
    from action_refs import source_path

    chosen = []
    for model in sorted(root.glob("armor*/model.yml")):
        asset = model.parent.name
        if not re.fullmatch("armor[0-9]+", asset):
            continue
        names = set(select(model, changed))
        for path in (model.parent / "actions").glob("*.action.yml"):
            if path.stat().st_size > 65536:
                continue
            clip = YAML(typ="safe").load(path)
            if clip["schema_version"] == 1:
                continue
            source = source_path(path, clip)
            deps = {source, source.parents[1] / "model.yml", source.parents[1] / "rig.yml"}
            if deps & changed:
                names.add(clip["client_action"])
        for name in sorted(names):
            chosen.append(name if asset == "armor00" else f"{asset}.{name}")
    return chosen


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path)
    parser.add_argument("--base")
    parser.add_argument("--title", default="")
    parser.add_argument("--all-armors", action="store_true")
    args = parser.parse_args()
    changed = set()
    if args.base:
        diff = subprocess.check_output(["git", "diff", "--name-only", "-z", args.base + "...HEAD"])
        changed = {Path(p.decode()).resolve() for p in diff.split(b"\0") if p}
        if not changed:
            raise ValueError("Diff PR trống")
    names = select_armors(args.model.resolve().parents[1], changed) if args.all_armors else select(args.model, changed)
    pick = pilot(args.title)
    if pick:
        missing = set(pick) - set(names)
        if missing:
            raise ValueError("Action pilot nằm ngoài diff " + ", ".join(sorted(missing)))
        names = [name for name in names if name in pick]
    if not names:
        raise ValueError("Diff thiếu action hoặc cấu hình model để build")
    print("\n".join(names))
