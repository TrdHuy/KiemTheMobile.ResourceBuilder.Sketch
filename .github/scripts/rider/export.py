"""Đưa sprite thú cưỡi đã merge sang nhánh godot của Client.Resources_001, mỗi con một PR.

python export.py horse01 --work <repo git tạm> --out <thư mục tải ZIP> --sha <commit> --origin <link PR> --run <mã lượt>
"""
import argparse
import io
import json
import os
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "character_sprites")]
import packs  # noqa: E402
from build import inputs  # noqa: E402
from godot_export import PART, VARIANTS, Target, blob_id, deliver, encode, gh, index_files, rows_of  # noqa: E402

RIDER = Path("CharacterActionSet/Rider")


def collect(repo, folder, actions, out):
    """Tải ZIP của CI2 còn khớp với mọi file trên master. Thiếu một động tác là dừng."""
    found = []
    for action in actions:
        name = f"rider-sprites-{folder.name}-{action}"
        want = inputs(folder, action)
        rows = json.loads(gh(f"repos/{repo}/actions/artifacts?per_page=30&name={name}"))["artifacts"]
        rows = [r for r in rows if not r["expired"]
                and r["workflow_run"]["head_repository_id"] == r["workflow_run"]["repository_id"]]
        for row in sorted(rows, key=lambda r: r["created_at"], reverse=True):
            with ZipFile(io.BytesIO(gh(f"repos/{repo}/actions/artifacts/{row['id']}/zip"))) as outer:
                inner = [n for n in outer.namelist() if n.endswith("-8dir.zip")]
                checks = [n for n in outer.namelist() if n.endswith("checks.json")]
                if len(inner) != 1 or len(checks) != 1 or not all(r["ok"] for r in json.loads(outer.read(checks[0]))):
                    continue
                data = outer.read(inner[0])
            with ZipFile(io.BytesIO(data)) as package:
                meta = json.loads(package.read("manifest.json"))
            if meta["provenance"]["config_sha256"] == want:
                path = out / f"{folder.name}-{action}-8dir.zip"
                path.write_bytes(data)
                found.append(path)
                break
        else:
            raise SystemExit(f"{folder.name} · {action}: không có ZIP đạt khớp với master. Chạy lại CI2 của con này.")
    return found


def convert(target, horse, archives, astcenc, jobs=4):
    files, own, work = {}, [], []
    for archive in archives:
        with ZipFile(archive) as package:
            meta, sheets = json.loads(package.read("manifest.json")), {}
            count = len(meta["frames"])
            bundles = sorted(meta["bundles"], key=lambda b: b["direction_id"])
            if [b["direction_id"] for b in bundles] != list(range(8)):
                raise SystemExit(f"{archive.name}: thiếu hướng")
            for i, bundle in enumerate(bundles):
                rows = rows_of(package, bundle, sheets)
                if {(r[0], r[1]) for r in rows} != {(i * count + f, PART[n]) for f in range(count) for n in packs.HORSE}:
                    raise SystemExit(f"{archive.name}, hướng {i}: thiếu khung hoặc lớp")
                own.append(f"character/Rider/{horse}/{meta['client_action']}_{i}.zip")
                work.append(rows)
    target.load([folder + path for path in own for folder, _ in VARIANTS.values()])
    jobs_list = [(rows, {n: target.read(f + path) for n, (f, _) in VARIANTS.items()}, astcenc) for path, rows in zip(own, work)]
    with ProcessPoolExecutor(jobs) as pool:
        for path, made in zip(own, pool.map(encode, jobs_list)):
            files.update((VARIANTS[name][0] + path, data) for name, data in made.items())
    files.update(index_files(target, own))
    changed = sorted({p.split("/")[-1].rsplit("_", 1)[0] for p in own if target.tree.get(p) != blob_id(files[p])})
    return files, changed


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("horse")
    p.add_argument("--work", type=Path, required=True)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--repo", default=packs.CONFIG["resource_repo"])
    p.add_argument("--url")
    p.add_argument("--base", default="godot")
    p.add_argument("--sprites", type=Path, help="dùng ZIP có sẵn thay vì tải artifact")
    p.add_argument("--dry-run", action="store_true", help="chỉ tạo commit ở repo tạm")
    for name in ("sha", "origin", "run"):
        p.add_argument("--" + name, required=True)
    args = p.parse_args()
    from texture_compress import verify

    astcenc = verify(os.environ.get("ASTCENC"))
    args.out.mkdir(parents=True, exist_ok=True)
    actions = list(json.loads((RIDER / "Baseline3D/actions.json").read_text())["actions"])
    if args.sprites:
        archives = sorted(args.sprites.glob(f"{args.horse}-*-8dir.zip"))
    else:
        archives = collect(os.environ["GITHUB_REPOSITORY"], (RIDER / "Horse" / args.horse).resolve(), actions, args.out)
    target = Target(args.work, args.url or f"https://github.com/{args.repo}.git", args.base)
    title = f"[sketch] Cập nhật Rider/{args.horse}"
    message = f"{title} từ Sketch {args.sha[:12]}\n\nNguồn: {args.origin}\n"
    if args.dry_run:
        target.fetch(args.base)
        files, changed = convert(target, args.horse, archives, astcenc)
        print("Commit thử", target.commit(files, message), "·", len(files), "file ·", ", ".join(changed))
        return
    opened, branch, commit, (changed,) = deliver(
        target, args.repo, f"sketch/rider-{args.horse}-", args.run,
        lambda _: convert(target, args.horse, archives, astcenc), message)
    if not commit:
        print("Không có gì mới so với", branch if opened else args.base)
        return
    text = "\n".join([
        f"Thay hình `character/Rider/{args.horse}` từ [Sketch]({args.origin}), commit nguồn `{args.sha[:12]}`.", "",
        "Động tác đổi hình: " + ", ".join(f"`{n}`" for n in changed) + ".", "",
        "Giữ nguyên tên gói, ba lớp, tám hướng và điểm neo nên client không phải sửa. Mỗi gói có bản PNG và ASTC 4x4. "
        "GIF so với hình gốc nằm ở PR nguồn.", "", "Sau khi merge, chạy `./qa sync` trên server QA để lấy asset mới."])
    if opened:
        pull = json.loads(gh(f"repos/{args.repo}/pulls/{opened[0]['number']}", "-X", "PATCH", body={"title": title, "body": text}))
    else:
        pull = json.loads(gh(f"repos/{args.repo}/pulls", "-X", "POST",
                             body={"title": title, "head": branch, "base": args.base, "body": text}))
    print(pull["html_url"])


if __name__ == "__main__":
    main()
