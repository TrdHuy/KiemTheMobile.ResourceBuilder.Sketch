"""Generate a bounded dynamic Actions matrix and validate downloaded outputs."""

import argparse
import hashlib
import io
import json
import math
import os
from pathlib import Path
import re
import sys
from zipfile import ZipFile


# Chỉ chạy mã Designer đã duyệt, không checkout SHA tùy ý từ dữ liệu PR.
PINS = {
    "5aa0a4076cfda52db12c6733c3364c72665af67a",
    "1be58ed600ed515a6dc68c06a2903e9793890cbb",
    "fcf53e664d0a2ab998e25020aa5e85745cdaa052",
    "efce238fbd0b0f535eb53c9b8b6215b1aacd72d4",
    "6863f8259ae4865e4401dc7e83151da7e0be9a60",
    "d6191e4d9dd503d545d9957a55b3d18b2b9f406c",
    "9629379c2ae2fb94a6d461e08c8b907b7c33ad79",
    "3f7eea13b48ca72bd117245204a0089ed530b416",
}


def with_models(plan, root, mode="auto"):
    from ruamel.yaml import YAML
    from variants import variant
    plan["adapted"] = []
    for job in plan["matrix"]["include"]:
        keys = job["actions"].split()
        assets = {k.partition(".")[0] if "." in k else "armor00" for k in keys}
        if len(assets) != 1:
            raise ValueError("Không ghép nhiều model trong cùng job")
        asset = assets.pop()
        pin = YAML(typ="safe").load(root / asset / "model.yml")["rebuild"]["tools_commit"]
        if pin not in PINS:
            raise ValueError(f"{asset}: SHA Designer chưa được duyệt")
        adapted = [k for k in keys if plan["mode"] != "benchmark" and
                   variant(root / asset / "model.yml", k.split(".")[-1], mode) == "legacy"]
        plan["adapted"].extend(adapted)
        job.update(asset=asset, designer=pin, adapted=bool(adapted), adapted_keys=adapted)
        if adapted:
            job["timeout"] = min(360, job["timeout"] + len(adapted) * 90)
    split_adapted(plan["matrix"]["include"])
    return plan


def split_adapted(jobs):
    """Tách A3 và Legacy Adapter thành hai job song song khi còn chỗ trong giới hạn 256 job của GitHub."""
    pairs = [job for job in jobs if job["adapted"]]
    fits = len(jobs) + len(pairs) <= 256
    for job in list(jobs):
        # both: một job dựng cả hai ZIP, như trước khi tách.
        job["part"] = "both" if job["adapted"] and not fits else "a3"
        if job["adapted"] and fits:
            # Job Legacy chỉ nhận action có adapter. Job A3 vẫn dựng đủ mọi action.
            keys = job["adapted_keys"]
            job["timeout"] = min(360, 90 * len(job["actions"].split()))
            jobs.append(dict(job, part="legacy", actions=" ".join(keys), timeout=min(360, 90 * len(keys))))
            job["adapted"] = False
    for job in jobs:
        job.pop("adapted_keys")


def matrix_plan(names, action=None, workers=None, benchmark=False):
    names = sorted(names)
    if not names or len(names) != len(set(names)) or any(
        not re.fullmatch(r"(?:armor[0-9]+[.])?[A-Za-z0-9_]+", name) for name in names
    ):
        raise ValueError("Missing, invalid or duplicate action names")
    if action:
        if action not in names:
            raise ValueError("Unknown action: " + action)
        names = [action]
    if workers is not None and not 1 <= workers <= 8:
        raise ValueError("Invalid worker count")
    if benchmark:
        if len(names) != 1 or workers is not None or "." in names[0]:
            raise ValueError("Benchmark requires one action and automatic worker input")
        return {"mode": "benchmark", "expected": names, "matrix": {"include": [
            {"id": f"bench-{n}", "actions": names[0], "workers": str(n), "timeout": 90}
            for n in (1, 2, 4)
        ]}}
    # GitHub limits each matrix to 256 jobs. Only group actions beyond that
    # boundary; keep each action in its own runner for normal builds.
    size = math.ceil(len(names) / 256)
    if size > 1 and any("." in n for n in names):
        groups = {}
        for n in names:
            groups.setdefault(n.partition(".")[0] if "." in n else "armor00", []).append(n)
        while size <= 4 and sum(math.ceil(len(g) / size) for g in groups.values()) > 256:
            size += 1
    else:
        groups = {"armor00": names}
    if size > 4:
        raise ValueError("Over 1024 actions: split into separate workflow runs (360 minute job limit)")
    entries = []
    batches = (g[i:i+size] for g in groups.values() for i in range(0, len(g), size))
    for batch in batches:
        entries.append({"id": batch[0] if len(batch) == 1 else f"batch-{len(entries)+1:03}",
                        "actions": " ".join(batch), "workers": str(workers) if workers else "auto",
                        "timeout": 90 * len(batch)})
    return {"mode": "build", "expected": names, "matrix": {"include": entries}}


def check_artifacts(folder, expected, kind="a3"):
    found, invalid = set(), []
    paths = sorted(folder.glob("*/*-8dir.zip"))
    for path in paths:
        name = path.parent.name
        try:
            with ZipFile(path) as archive:
                meta = json.loads(archive.read("manifest.json"))
            asset, _, action = name.rpartition(".")
            asset = asset or "armor00"
            if meta.get("provenance", {}).get("variant", "a3") != kind:
                raise ValueError("Sai loại artifact")
            if (name in found or meta["client_action"] != action or meta.get("asset_id", "armor00") != asset
                    or path.name != f"{asset}-{action}-8dir.zip"
                    or len(meta["cells"]) != len(meta["frames"]) * len(meta["directions"])):
                raise ValueError("duplicate or inconsistent artifact")
            found.add(name)
        except Exception as exc:
            invalid.append(f"{path.parent.name}/{path.name}: {exc}")
    return {"expected": sorted(expected), "found": sorted(found),
            "missing": sorted(set(expected)-found), "unexpected": sorted(found-set(expected)),
            "invalid": invalid, "has_zips": bool(paths)}


def benchmark_report(folder, action):
    from PIL import Image

    rows, baseline = [], None
    for n in (1, 2, 4):
        root = folder / f"armor00-sprites-yaml-bench-{n}" / action
        timing = json.loads((root / "render/parallel.json").read_text())
        if timing["workers"] != n:
            raise ValueError(f"Benchmark worker count differs: {n}")
        with ZipFile(root / f"armor00-{action}-8dir.zip") as z:
            meta = json.loads(z.read("manifest.json"))
            if meta["client_action"] != action or len(meta["cells"]) != len(meta["frames"]) * 8:
                raise ValueError("Benchmark artifact has missing frames")
            if len(meta.get("full_vs_layers", [])) != len(meta["cells"]):
                raise ValueError("Benchmark artifact has missing QA")
            layout = {k: meta[k] for k in ("canvas", "cells", "roles", "import_settings")}
            pixels = {}
            for key, name in meta["sheets"].items():
                with Image.open(io.BytesIO(z.read(name))) as img:
                    pixels[key] = hashlib.sha256(img.convert("RGBA").tobytes()).hexdigest()
        if baseline is None:
            baseline = layout, pixels
        if layout != baseline[0]:
            raise ValueError(f"Benchmark layout changed with {n} workers")
        rows.append({"workers": n, "threads": timing["threads"],
                     "render_seconds": timing["render_seconds"], "total_seconds": timing["total_seconds"],
                     "pixel_identical": pixels == baseline[1], "poses": len(meta["cells"])})
    return rows


def benchmark_summary(rows):
    lines = ["## Blender render benchmark",
             "| Workers | Threads | Render (s) | Prepare + render + QA (s) | Pixel-identical to 1 worker |",
             "|---:|---|---:|---:|---|"]
    for row in rows:
        lines.append(f"| {row['workers']} | {row['threads']} | {row['render_seconds']} | {row['total_seconds']} | {row['pixel_identical']} |")
    fastest = min(rows, key=lambda row: row["total_seconds"])
    lines.append(f"\nFastest measured configuration: {fastest['workers']} workers. "
                 "One sample per configuration; rerun to confirm before changing auto policy.")
    if not all(row["pixel_identical"] for row in rows):
        lines.append("\n**Pixel output differs from the 1-worker baseline.** "
                     "A completed benchmark does not establish pixel equivalence.")
    return "\n".join(lines) + "\n"


def main():
    p = argparse.ArgumentParser(description=__doc__)
    sub = p.add_subparsers(dest="command", required=True)
    make = sub.add_parser("plan")
    make.add_argument("--action")
    make.add_argument("--models", type=Path)
    make.add_argument("--workers", type=int)
    make.add_argument("--benchmark", action="store_true")
    make.add_argument("--variant", default="auto", choices=["auto","a3","legacy"])
    check = sub.add_parser("check")
    check.add_argument("folder", type=Path)
    check.add_argument("expected")
    check.add_argument("--adapted", default="[]")
    bench = sub.add_parser("benchmark")
    bench.add_argument("folder", type=Path)
    bench.add_argument("action")
    args = p.parse_args()
    if args.command == "plan":
        plan = matrix_plan(sys.stdin.read().split(), args.action, args.workers, args.benchmark)
        print(json.dumps(with_models(plan, args.models, args.variant) if args.models else plan))
    elif args.command == "check":
        report = check_artifacts(args.folder, json.loads(args.expected))
        extra = check_artifacts(args.folder / "legacy", json.loads(args.adapted), "legacy")
        for field in ("found", "expected", "missing", "unexpected", "invalid"):
            report[field].extend("legacy/" + key for key in extra[field])
        print(json.dumps(report, indent=2))
        with open(os.environ["GITHUB_OUTPUT"], "a") as f:
            f.write("has_zips=" + str(report["has_zips"]).lower() + "\n")
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as f:
            f.write(f"## Sprite artifacts: {len(report['found'])}/{len(report['expected'])}\n")
            for field in ("missing", "unexpected", "invalid"):
                if report[field]:
                    f.write(f"- {field}: " + ", ".join(report[field]) + "\n")
        if report["missing"] or report["unexpected"] or report["invalid"]:
            sys.exit(1)
    else:
        rows = benchmark_report(args.folder, args.action)
        print(json.dumps(rows, indent=2))
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as f:
            f.write(benchmark_summary(rows))
        if os.environ.get("GITHUB_OUTPUT"):
            with open(os.environ["GITHUB_OUTPUT"], "a") as f:
                f.write("report=" + json.dumps(rows) + "\n")


if __name__ == "__main__":
    main()

