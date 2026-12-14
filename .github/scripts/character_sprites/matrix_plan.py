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


def matrix_plan(names, action=None, workers=None, benchmark=False):
    names = sorted(names)
    if not names or len(names) != len(set(names)) or any(
        not re.fullmatch(r"[A-Za-z0-9_]+", name) for name in names
    ):
        raise ValueError("Missing, invalid or duplicate action names")
    if action:
        if action not in names:
            raise ValueError("Unknown action: " + action)
        names = [action]
    if workers is not None and not 1 <= workers <= 8:
        raise ValueError("Invalid worker count")
    if benchmark:
        if len(names) != 1 or workers is not None:
            raise ValueError("Benchmark requires one action and automatic worker input")
        return {"mode": "benchmark", "expected": names, "matrix": {"include": [
            {"id": f"bench-{n}", "actions": names[0], "workers": str(n), "timeout": 90}
            for n in (1, 2, 4)
        ]}}
    # GitHub limits each matrix to 256 jobs. Only group actions beyond that
    # boundary; keep each action in its own runner for normal builds.
    size = math.ceil(len(names) / 256)
    if size > 4:
        raise ValueError("Over 1024 actions: split into separate workflow runs (360 minute job limit)")
    entries = []
    for i in range(0, len(names), size):
        batch = names[i:i+size]
        entries.append({"id": batch[0] if len(batch) == 1 else f"batch-{i//size+1:03}",
                        "actions": " ".join(batch), "workers": str(workers) if workers else "auto",
                        "timeout": 90 * len(batch)})
    return {"mode": "build", "expected": names, "matrix": {"include": entries}}


def check_artifacts(folder, expected):
    found, invalid = set(), []
    paths = sorted(folder.glob("*/*-8dir.zip"))
    for path in paths:
        name = path.parent.name
        try:
            with ZipFile(path) as archive:
                meta = json.loads(archive.read("manifest.json"))
            if (name in found or meta["client_action"] != name
                    or path.name != f"armor00-{name}-8dir.zip"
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
    make.add_argument("--workers", type=int)
    make.add_argument("--benchmark", action="store_true")
    check = sub.add_parser("check")
    check.add_argument("folder", type=Path)
    check.add_argument("expected")
    bench = sub.add_parser("benchmark")
    bench.add_argument("folder", type=Path)
    bench.add_argument("action")
    args = p.parse_args()
    if args.command == "plan":
        print(json.dumps(matrix_plan(sys.stdin.read().split(), args.action, args.workers, args.benchmark)))
    elif args.command == "check":
        report = check_artifacts(args.folder, json.loads(args.expected))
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

