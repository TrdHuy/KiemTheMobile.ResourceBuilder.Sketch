"""Tái dựng GLB rig và Action từ YAML, render theo mapping đã được S duyệt."""

import json
import os
import re
import shutil
import subprocess
import tempfile
import time
from pathlib import Path
import sys

from package import sha, write_package
from variants import ADAPTER_REVISION, adapter_files, config_key, variant
from parallel_render import execute, plan, resources
from PIL import Image
from ruamel.yaml import YAML


def run(*command):
    subprocess.run(command, check=True)


VERIFIER_SHA256 = "76b0ab3f7682a9a87b0d0d6142f6b2479430eae33e1c102964c0040d63dd03c3"


def render_skill(skill, verifier, temp):
    if verifier is None:
        return skill
    if sha(verifier) != VERIFIER_SHA256:
        raise ValueError("SHA verifier khác bản QA đã duyệt")
    # Giữ nguyên checkout Designer để kiểm SHA và tái dựng model từ YAML.
    stage = Path(temp) / "agent-designer"
    shutil.copytree(skill, stage, ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
    shutil.copyfile(verifier, stage / "qa/verify_sprites.py")
    return stage


def check_adapter_only(model, action, mode, adapter_only):
    """Trả về action có Legacy Adapter hay không. Dừng trước khi render nếu yêu cầu riêng bản này mà không có."""
    legacy = variant(model, action, mode) == "legacy"
    if adapter_only and not legacy:
        raise ValueError(f"{action} không có Legacy Adapter để render riêng")
    return legacy


def build_recipe(model, action, designer, out, glb, verifier=None, render_workers=None,
                 adapter_tools=None, mode="auto", adapter_only=False):
    legacy = check_adapter_only(model, action, mode, adapter_only)
    info = YAML(typ="safe").load(model)
    revision = subprocess.check_output(["git", "-C", designer, "rev-parse", "HEAD"], text=True).strip()
    if revision != info["rebuild"]["tools_commit"]:
        raise ValueError("Checkout Designer khác SHA trong model.yml")
    run("git", "-C", designer, "diff", "--quiet", "HEAD", "--", ".agents/skills/agent-designer")
    if not re.fullmatch(r"[A-Za-z0-9_]+", action):
        raise ValueError("Tên action không hợp lệ")
    action_dir = model.parent / "actions"
    clip = action_dir / (action + ".action.yml")
    rig = model.with_name("rig.yml")
    parts = model.with_name("parts.json")
    profile = action_dir / (action + ".render.json")
    if json.loads(profile.read_text())["client_action"] != action:
        raise ValueError("Tên action trong profile khác tên file")
    assets = info["assets"]
    source = assets["source_glb"]
    if (not re.fullmatch("armor[0-9]+", info["asset_id"]) or info["asset_id"] != model.parent.name
            or assets["release_repo"] != "TrdHuy/KiemTheMobile.ResourceBuilder.Sketch"
            or assets["release_tag"] != "models-3d"
            or not re.fullmatch(r"[A-Za-z0-9_-]+[.]glb", source["file"])
            or not re.fullmatch("[0-9a-f]{64}", source["sha256"])):
        raise ValueError("Nguồn GLB không hợp lệ")
    from action_refs import materialize
    recipe, resolved, dependencies = materialize(clip, out / "resolved")
    if glb is None:
        run(
            "gh",
            "release",
            "download",
            assets["release_tag"],
            "-R",
            assets["release_repo"],
            "-p",
            source["file"],
            "-D",
            out,
        )
        glb = out / source["file"]
    if sha(glb) != source["sha256"]:
        raise ValueError("SHA GLB khác nguồn trong model.yml")

    skill = designer / ".agents/skills/agent-designer"
    pm = skill / "kiemthe-animation-pm/scripts"
    rigged, blend, render = out / "rigged.glb", out / "rebuilt.blend", out / "render"

    run(sys.executable, pm / "rig_recipe.py", "import-rig", "--source", glb, "--rig", rig, "--out", rigged)
    if sha(rigged) != assets["rigged_glb"]["sha256"]:
        raise ValueError("SHA GLB đã skin khác model.yml")
    run(
        sys.executable, pm / "recipe.py", "rebuild", "--model", recipe, "--action", resolved, "--glb", rigged, "--out", blend
    )

    with tempfile.TemporaryDirectory() as temp:
        sprites = render_skill(skill, verifier, temp) / "kiemthe-render-sprite-parts/scripts"
        if not adapter_only:
            render_sprites(sprites, blend, render, parts, profile, render_workers)
            package_render(model, clip, parts, profile, out, verifier, resolved, dependencies)
        if legacy:
            build_adapter(model, action, adapter_tools, sprites, out, parts, profile, render_workers)
            package_render(model, clip, parts, profile, out / "legacy", verifier, resolved, dependencies,
                           adapted=True)


def build_adapter(model, action, tools, sprites, out, parts, profile, workers):
    from types import SimpleNamespace
    if tools is None or subprocess.check_output(
        ["git", "-C", tools, "rev-parse", "HEAD"], text=True
    ).strip() != ADAPTER_REVISION:
        raise ValueError("Cần checkout adapter đã ghim")
    scripts = tools.resolve() / ".agents/skills/agent-designer/kiemthe-render-sprite-parts/scripts"
    run("git", "-C", tools, "diff", "--quiet", "HEAD", "--", str(scripts))
    sys.path.insert(0, str(scripts))
    import legacy_adapter as adapter

    shared = adapter_files(model, action)[0]
    cfg = adapter.profile(shared, action)
    assets = YAML(typ="safe").load(model)["assets"]
    if (cfg["version"] != 3 or cfg["source_sha256"] != assets["source_glb"]["sha256"]
            or cfg["rig_sha256"] != assets["rigged_glb"]["sha256"] or cfg["parts_sha256"] != sha(parts)):
        raise ValueError("Adapter v3 phải khớp GLB, rig và parts.json")
    dest = out / "legacy"
    scene = dest / "scene"
    adapter.scene(SimpleNamespace(profile=shared, action=action, blend=out / "rebuilt.blend", out=scene))
    render = dest / "render"
    render_sprites(sprites, scene / "adapted.blend", render, parts, profile, workers)
    neck = adapter.neck_settings(cfg, None, parts)
    if neck:
        # Chỉ dùng BODY đã dựng lại từ mesh cổ cho ZIP tương thích.
        neck_dir = dest / "neck"
        hashes = adapter.render_neck(SimpleNamespace(out=neck_dir, render=render), neck)
        frames = json.loads((render / "manifest.json").read_text())["frames"]
        for row in frames:
            key = f"{row['direction']}/{row['pose']:03}"
            # Model có tóc A3 rủ trước vai lấy thêm hai lớp tay từ lượt vẽ không có tóc.
            for role in ("BODY", "LEFTHAND", "RIGHTHAND"):
                name = key if role == "BODY" else f"{key}/{role}"
                if role != "BODY" and name not in hashes:
                    continue
                src = neck_dir / "parts" / key / f"{role}.png"
                if sha(src) != hashes[name]:
                    raise ValueError(f"Sai SHA {role} tại {key}")
                shutil.copyfile(src, render / "parts" / key / f"{role}.png")


def render_sprites(sprites, blend, render, parts, profile, render_workers=None):
    cpus, memory = resources()
    config = plan(cpus, memory, render_workers)
    print("Render allocation:", json.dumps(config), flush=True)

    def blender(scene, *options, threads):
        env = dict(os.environ, OMP_NUM_THREADS=str(threads), OPENBLAS_NUM_THREADS="1",
                   MKL_NUM_THREADS="1", NUMEXPR_NUM_THREADS="1")
        subprocess.run([
            "blender", "-b", "-Y", scene, "-t", str(threads),
            "--python-exit-code", "1", "-P", sprites / "sprites.py", "--", *options,
        ], check=True, env=env)

    start = time.perf_counter()
    blender(blend, "prepare", render, "--parts", parts, "--profile", profile, threads=cpus)
    prepared = time.perf_counter()
    execute(blender, render, config)
    rendered = time.perf_counter()
    run(sys.executable, sprites / "layout.py", render)
    done = time.perf_counter()
    config.update(prepare_seconds=round(prepared-start, 3),
                  render_seconds=round(rendered-prepared, 3),
                  layout_seconds=round(done-rendered, 3),
                  total_seconds=round(done-start, 3))
    (render / "parallel.json").write_text(json.dumps(config, indent=2)+"\n")
    print("Render timing:", json.dumps(config), flush=True)


def package_render(model, clip, parts, profile, out, verifier=None, resolved=None, dependencies=(), *, adapted=False):
    info = YAML(typ="safe").load(model)
    assets = info["assets"]
    source = assets["source_glb"]
    action_info = YAML(typ="safe").load(resolved or clip)
    settings = json.loads(profile.read_text())
    render = out / "render"
    blend = out / "scene/adapted.blend" if adapted else out / "rebuilt.blend"
    manifest = json.loads((render / "manifest.json").read_text())
    if (
        manifest["action"] != action_info["client_action"]
        or action_info["client_action"] != settings["client_action"]
        or manifest["client_action"] != settings["client_action"]
        or manifest["duration_ms"] != action_info["playback"]["pose_durations_ms"]
        or manifest["loop"] != action_info["playback"]["loop"]
        or manifest["input_sha256"][:3] != [sha(blend), sha(parts), sha(profile)]
    ):
        raise ValueError("Manifest render khác Action, blend hoặc cấu hình đã giao")
    rig = model.with_name("rig.yml")
    config = model.with_name("bundle-groups.json")
    groups = json.loads(config.read_text())
    provenance = {
        "release_repo": assets["release_repo"],
        "release_tag": assets["release_tag"],
        "source_file": source["file"],
        "glb_sha256": source["sha256"],
        "rigged_glb_sha256": assets["rigged_glb"]["sha256"],
        "approved_blend_sha256": action_info["approved_source"]["blend_sha256"],
        "reference_gif_sha256": action_info["reference"]["sha256"],
        "rebuilt_blend_sha256": manifest["source_blend_sha256"],
        "designer_commit": info["rebuild"]["tools_commit"],
        "blender": "5.3.0",
        "config_sha256": {str(p.relative_to(model.parent)): sha(p) for p in (model, rig, clip, parts, profile, config)},
    }
    if adapted:
        provenance.update(variant="legacy", adapter_revision=ADAPTER_REVISION,
                          rebuilt_blend_sha256=sha(out.parent / "rebuilt.blend"),
                          adapted_blend_sha256=sha(blend))
        provenance["config_sha256"].update({
            config_key(p, model): sha(p) for p in adapter_files(model, settings["client_action"])
        })
        if (out / "neck/neck-hashes.json").is_file():
            provenance["neck_sha256"] = sha(out / "neck/neck-hashes.json")
            provenance["qa_scope"] = "before_neck"
    if dependencies:
        provenance["animation_inputs"] = {str(p.relative_to(model.parent.parent)): sha(p) for p in dependencies}
        provenance["resolved_sha256"] = sha(resolved)
    if verifier is not None:
        provenance["verifier_sha256"] = VERIFIER_SHA256
    pack_sheets(render, info["asset_id"], settings["sex"], manifest, groups, provenance, out)


def pack_sheets(render, asset, sex, manifest, groups, provenance, out):
    directions = ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]
    durations = manifest["duration_ms"]
    if len(set(durations)) != 1 or durations[0] <= 0:
        raise ValueError("Định dạng ZIP hiện tại cần các pose cùng thời lượng")
    count = len(durations)
    rows = manifest["frames"]
    if [(r["direction"], r["pose"]) for r in rows] != [(d, i) for d in directions for i in range(count)]:
        raise ValueError("Thiếu hoặc trùng frame")
    roles = [role for group in groups for role in group["layers"]]
    if set(roles) != set(manifest["part_faces"]):
        raise ValueError(f"Mapping phải cung cấp đủ các layer của Client: {roles}")
    width, height = manifest["canvas"]
    size = width * count, height * len(directions)
    if max(size) > 16384:
        raise ValueError("Sheet vượt giới hạn texture Unity")
    sheets = render / "sheets"
    sheets.mkdir()
    cells = []
    images = {key: Image.new("RGBA", size) for key in [*roles, "combined"]}
    for index, row in enumerate(rows):
        pose, direction = row["pose"], row["direction"]
        xy = pose * width, index // count * height
        tile = Image.new("RGBA", (width, height))
        for role in row["order"]:
            with Image.open(render / "parts" / direction / f"{pose:03}" / (role + ".png")) as part:
                images[role].paste(part, xy)
                tile.alpha_composite(part)
        if provenance.get("qa_scope") == "before_neck":
            # BODY đã dựng lại cổ cho đầu Legacy, xếp lên tóc A3 sẽ đè cổ áo lên mặt.
            # Ảnh tổng của adapter lấy từ lượt render nguyên khối, đã qua QA với các lớp gốc.
            with Image.open(render / "full" / direction / f"{pose:03}.png") as whole:
                tile = whole.convert("RGBA")
        images["combined"].paste(tile, xy)
        cells.append(
            {
                "direction": direction,
                "local_frame": pose,
                "client_frame": row["frame_id"],
                "source_frame": row["blender_frame"],
                "rect": [*xy, width, height],
                "order": row["order"],
            }
        )
    for name, sheet in images.items():
        if sheet.getchannel("A").getbbox() is None:
            raise ValueError(f"Sheet {name} trống ở tất cả các hướng")
        sheet.save(sheets / (name + ".png"))
    checks = json.loads((render / "review/qa.json").read_text())
    if {(c["direction"], c["pose"]) for c in checks} != {(r["direction"], r["pose"]) for r in rows}:
        raise ValueError("Thiếu QA ảnh nguyên khối và ảnh ghép")
    meta = {
        "asset_id": asset,
        "client_action": manifest["client_action"],
        "sex": sex,
        "frames": [r["blender_frame"] for r in rows[:count]],
        "fps": 1000 / durations[0],
        "direction_stride": count,
        "directions": directions,
        "roles": roles,
        "canvas": manifest["canvas"],
        "pivot_px_top_left": manifest["pivot"],
        "sheets": {k: k + ".png" for k in images},
        "rect_origin": "top-left",
        "cell_duration_ms": durations[0],
        "loop": manifest["loop"],
        "cells": cells,
        "style": manifest["style"],
        "full_vs_layers": checks,
    }
    write_package(sheets, meta, groups, provenance, out)
