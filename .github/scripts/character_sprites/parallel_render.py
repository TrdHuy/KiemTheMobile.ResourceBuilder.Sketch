"""Plan CPU-bounded Blender workers; never share a writable renderer directory."""

from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import shutil
import tempfile

DIRECTIONS = ("S", "SW", "W", "NW", "N", "NE", "E", "SE")
OUTPUTS = ("full", "parts", "passes", "frames")
GIB = 1024 ** 3
# Conservative starting budget, to be checked with real renders.
MEMORY_PER_WORKER = 3 * GIB
MEMORY_RESERVE = GIB


def read_int(path):
    try:
        return int(Path(path).read_text().strip())
    except (OSError, ValueError):
        return None


def resources():
    count = getattr(os, "process_cpu_count", os.cpu_count)() or 1
    if hasattr(os, "sched_getaffinity"):
        count = min(count, len(os.sched_getaffinity(0)))
    try:
        quota, period = Path("/sys/fs/cgroup/cpu.max").read_text().split()
        if quota != "max":
            count = min(count, max(1, int(quota) // int(period)))
    except (OSError, ValueError, ZeroDivisionError):
        quota = read_int("/sys/fs/cgroup/cpu/cpu.cfs_quota_us")
        period = read_int("/sys/fs/cgroup/cpu/cpu.cfs_period_us")
        if quota and quota > 0 and period and period > 0:
            count = min(count, max(1, quota // period))
    memory = None
    try:
        for line in Path("/proc/meminfo").read_text().splitlines():
            if line.startswith("MemAvailable:"):
                memory = int(line.split()[1]) * 1024
                break
    except (OSError, ValueError):
        pass
    for limit_path, used_path in (
        ("/sys/fs/cgroup/memory.max", "/sys/fs/cgroup/memory.current"),
        ("/sys/fs/cgroup/memory/memory.limit_in_bytes", "/sys/fs/cgroup/memory/memory.usage_in_bytes"),
    ):
        limit, used = read_int(limit_path), read_int(used_path)
        if limit is not None and used is not None and 0 < limit < 2**60:
            remaining = max(0, limit - used)
            memory = remaining if memory is None else min(memory, remaining)
    return max(1, count), memory


def plan(cpus, memory, requested=None):
    if cpus < 1:
        raise ValueError("Need at least one CPU")
    memory_workers = max(1, (memory - MEMORY_RESERVE) // MEMORY_PER_WORKER) if memory is not None else 1
    limit = min(len(DIRECTIONS), cpus, memory_workers)
    # Two threads per process is a provisional default, not a benchmark result.
    workers = min(limit, max(1, cpus // 2)) if requested is None else requested
    if not 1 <= workers <= limit:
        raise ValueError(f"Requested {workers} render workers, resource budget allows {limit}")
    base, extra = divmod(cpus, workers)
    return {
        "cpus": cpus, "available_memory_bytes": memory, "workers": workers,
        "threads": [base + (i < extra) for i in range(workers)],
        "directions": [list(DIRECTIONS[i::workers]) for i in range(workers)],
    }


def merge_shards(render, shards):
    """Validate disjoint direction ownership before moving any output."""
    all_directions = [d for _, dirs in shards for d in dirs]
    if sorted(all_directions) != sorted(DIRECTIONS):
        raise ValueError("Missing or duplicate render directions")
    for folder, directions in shards:
        for name in OUTPUTS:
            source = folder / name
            if not source.is_dir() or {p.name for p in source.iterdir()} != set(directions):
                raise ValueError(f"Incomplete or unexpected {name} in {folder}")
            for direction in directions:
                if not (source / direction).is_dir() or not any((source / direction).iterdir()):
                    raise ValueError(f"Empty output: {name}/{direction}")
                if (render / name / direction).exists():
                    raise ValueError(f"Refusing to overwrite {name}/{direction}")
    for name in OUTPUTS:
        (render / name).mkdir(exist_ok=True)
        for folder, directions in shards:
            for direction in directions:
                shutil.move(str(folder / name / direction), str(render / name / direction))


def execute(blender, render, config):
    prepared = render / "prepared.blend"
    if config["workers"] == 1:
        blender(prepared, "render", render, threads=config["threads"][0])
        return
    # Each invocation has its own .lock, pass receipts and frame markers.
    # The prepared scene and manifest are identical; scene is read-only.
    with tempfile.TemporaryDirectory(prefix="render-workers-", dir=render.parent) as tmp:
        shards = []
        for i, dirs in enumerate(config["directions"]):
            folder = Path(tmp) / str(i)
            folder.mkdir()
            shutil.copyfile(render / "manifest.json", folder / "manifest.json")
            shards.append((folder, dirs))
        def worker(i):
            folder, directions = shards[i]
            blender(prepared, "render", folder, "--direction", *directions,
                    threads=config["threads"][i])
        with ThreadPoolExecutor(max_workers=config["workers"]) as pool:
            # Wait for all processes before cleaning their directories.
            list(pool.map(worker, range(config["workers"])))
        merge_shards(render, shards)
    # Caller runs the original full layout/QA, including all frame SHA checks.
