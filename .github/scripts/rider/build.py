"""Dựng một động tác của một con thú: kiểm động tác, render ba lớp, kiểm hình rồi đóng ZIP.

python build.py horse01 RideRun --sketch <checkout> --designer <checkout repo tổng> --glb A1.glb --out <thư mục>
"""
import argparse
import hashlib
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from ruamel.yaml import YAML

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "character_sprites")]
import packs

MARGIN = 2  # px
BLACK = 0.02  # tỉ lệ điểm đen tuyệt đối trong lòng hình. Hình lành là 0, hình dựng hỏng từng tới 0,3


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def hooves(folder, action, tools):
    """Chỗ bốn móng phải hiện, tính theo 240 hàng dưới cùng của ô: khung x hướng x chân x 2."""
    sys.path.insert(0, str(tools))
    import motion
    import mount

    model, spec, joints, frames, _ = motion.resolve(folder, action)
    view = model["scene_overrides"]["cameras"]["View_S"]
    camera = np.linalg.inv(np.array(view["matrix"]))
    unit = 320 / view["scale"]
    spin = [motion.turn(yaw=motion.YAW - 45 * j) for j in range(8)]
    result = np.zeros((len(frames), 8, 4, 2))
    for i, f in enumerate(frames):
        world = motion.pose(spec["bones"], joints, *f)
        for k, leg in enumerate(mount.LEGS):
            stem, side = leg.split(".")
            bone = f"{stem}Hoof.{side}"
            point = motion.at(world[bone], joints[bone] * [1, 1, 0.5])
            for j, r in enumerate(spin):
                x, y = (camera @ [*(r @ point), 1])[:2]
                result[i, j, k] = 160 + unit * x, 120 - unit * y
    return result, [leg for leg in mount.LEGS]


def check(render, points, legs, limits):
    meta = json.loads((render / "manifest.json").read_text())
    qa = {(r["direction"], r["pose"]): r for r in json.loads((render / "review/qa.json").read_text())}
    width, height = meta["canvas"]
    top = height - 240  # phần thêm phía trên ô
    worst = {"lớp": [], "mép": [], "hở": [], "chân": []}
    seam = 0
    for row in meta["frames"]:
        direction, pose = row["direction"], row["pose"]
        key = f"{direction}/{pose}"
        tile = np.zeros((height, width), bool)
        for role in packs.HORSE:
            alpha = np.asarray(Image.open(render / "parts" / direction / f"{pose:03}" / (role + ".png")).convert("RGBA"))[..., 3]
            if (alpha > 128).sum() < limits["layer_pixels"]:
                worst["lớp"].append(f"{key} {role}")
            tile |= alpha > 128
        y, x = np.nonzero(tile)
        if min(x.min(), y.min(), width - 1 - x.max(), height - 1 - y.max()) < MARGIN:
            worst["mép"].append(key)
        lost = qa[direction, pose]["alpha_pixels"]
        seam = max(seam, lost)
        if lost > limits["seam_pixels"]:
            worst["hở"].append(key)
        for leg, (u, v) in zip(legs, points[pose, packs.DIRECTIONS.index(direction)]):
            r = limits["hoof_pixels"]
            a, b = int(round(u)), int(round(v)) + top
            if not tile[max(b - r, 0):b + r + 1, max(a - r, 0):a + r + 1].any():
                worst["chân"].append(f"{key} {leg}")
    titles = {"lớp": "Đủ ba lớp", "mép": "Không chạm mép ô", "hở": "Không hở giữa ba lớp", "chân": "Đủ bốn chân"}
    good = {"lớp": "mọi khung", "mép": "mọi khung", "hở": f"lệch nhiều nhất {seam} px", "chân": "mọi khung"}
    return [dict(action=meta["client_action"], check=titles[k], ok=not bad,
                 detail=(f"{len(bad)} chỗ, ví dụ " + ", ".join(bad[:4])) if bad else good[k],
                 frames=sorted({b.split(" ")[0] for b in bad})[:4]) for k, bad in worst.items()]


def black(layers, order):
    """Khung bị mảng đen: máy dựng thỉnh thoảng trả vùng đen đặc dù đầu vào không đổi."""
    bad, worst = [], 0.0
    count = len(next(iter(layers.values())))
    for i in range(count):
        for j, direction in enumerate(packs.DIRECTIONS):
            tile = np.asarray(packs.compose(layers, order[j][i], i, count, j))
            inside = tile[..., 3] > 200
            for axis in (0, 1):  # bỏ 2 px viền vẽ
                for step in (-2, -1, 1, 2):
                    inside = inside & np.roll(tile[..., 3] > 200, step, axis)
            part = (inside & (tile[..., :3].max(axis=-1) == 0)).sum() / max(inside.sum(), 1)
            worst = max(worst, float(part))
            if part > BLACK:
                bad.append(f"{direction}/{i}")
    detail = f"{len(bad)} khung, nhiều nhất {worst:.0%}, ví dụ " + ", ".join(bad[:4]) + ". Chạy lại job này" if bad else "mọi khung"
    return dict(check="Không có mảng đen", ok=not bad, detail=detail, frames=bad[:4])


def inputs(folder, action):
    """Mọi file YAML, JSON quyết định hình của một động tác. Khóa là đường dẫn tính từ Rider/."""
    base = folder.parents[1]
    species = YAML(typ="safe").load(folder / "model.yml")["species"]
    files = [folder / n for n in ("model.yml", "rig.yml", "parts.json", "bundle-groups.json",
                                  f"actions/{action}.action.yml", f"actions/{action}.render.json")]
    files += [base / "Baseline3D" / species / n for n in ("skeleton.yml", f"actions/{action}.action.yml")]
    return {p.relative_to(base).as_posix(): sha(p) for p in files}


def archive(folder, action, out):
    from recipe_build import pack_sheets

    model = YAML(typ="safe").load(folder / "model.yml")
    manifest = json.loads((out / "render/manifest.json").read_text())
    if manifest["input_sha256"][1:3] != [sha(out / "parts.json"), sha(out / "profile.json")]:
        raise ValueError("Bản render khác cấu hình đã giao")
    provenance = dict(release_repo=model["assets"]["release_repo"], release_tag=model["assets"]["release_tag"],
                      source_file=model["assets"]["source_glb"]["file"], glb_sha256=model["assets"]["source_glb"]["sha256"],
                      rebuilt_blend_sha256=manifest["source_blend_sha256"], blender="5.3.0",
                      config_sha256=inputs(folder, action))
    pack_sheets(out / "render", model["asset_id"], "Male", manifest, json.loads((folder / "bundle-groups.json").read_text()),
                provenance, out)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("horse")
    p.add_argument("action")
    for name in ("sketch", "designer", "glb", "out"):
        p.add_argument("--" + name, type=Path, required=True)
    args = p.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    folder = args.sketch.resolve() / "CharacterActionSet/Rider/Horse" / args.horse
    tools = args.designer.resolve() / ".agents/skills/agent-designer/kiemthe-rider/scripts"
    first = subprocess.run([sys.executable, tools / "thu_action.py", args.horse, "--sketch", args.sketch,
                            "--out", args.out / "motion", "--action", args.action, "--kiem"])
    report = args.out / "motion/report.json"
    rows = json.loads(report.read_text())["checks"] if report.is_file() else []
    if not rows:
        raise SystemExit("thu-action dừng trước khi kiểm xong")
    subprocess.run([sys.executable, tools / "build_mount.py", folder, args.action, "--glb", args.glb, "--out", args.out], check=True)
    points, legs = hooves(folder, args.action, tools)
    limits = YAML(typ="safe").load(args.sketch / "CharacterActionSet/Rider/Baseline3D/tolerances.yml")["sprite"]
    rows += check(args.out / "render", points, legs, limits)

    archive(folder, args.action, args.out)
    _, layers = packs.sprites(next(args.out.glob("*-8dir.zip")))
    count = len(next(iter(layers.values())))
    rows.append(dict(action=args.action, **black(layers, packs.orders(args.designer, args.action, count))))
    (args.out / "checks.json").write_text(json.dumps(rows, ensure_ascii=False, indent=2) + "\n")
    for r in rows:
        print("ĐẠT  " if r["ok"] else "TRƯỢT", r["check"], "·", r["detail"])
    return 0 if all(r["ok"] for r in rows) and not first.returncode else 1


if __name__ == "__main__":
    sys.exit(main())
