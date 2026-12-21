"""Chỉ đọc metadata. Không chạy script từ thư mục của model."""

import json
import os
from pathlib import Path
import subprocess
import sys
from select_models import PREFIX


def main():
    script = Path(
        "tools/.agents/skills/agent-designer/kiemthe-model-qa/scripts/model_qa.py"
    ).resolve()
    baseline = Path("trusted/CharacterActionSet/Male/Baseline3D").resolve()
    ref = Path("canonical", PREFIX, "armor00").resolve()
    work = Path(os.environ["RUNNER_TEMP"]) / "gate"
    work.mkdir(exist_ok=True)
    failed = False
    for asset, item in json.loads(Path("plan.json").read_text()).items():
        folder = Path(PREFIX) / asset
        if any(p.is_symlink() for p in [folder, *folder.parents, *folder.rglob("*")]):
            raise ValueError("Không đọc symlink trong dữ liệu model")
        command = [
            sys.executable,
            str(script),
            "check",
            "--model",
            str(folder.resolve() / "model.yml"),
            "--baseline",
            str(baseline),
            "--reference",
            str(ref),
            "--scope",
            item["scope"],
            "--out",
            str(work / asset / "model-qa-report"),
        ]
        if item["scope"] in ("parts", "full"):
            command.append("--preview")
        failed |= subprocess.run(command, cwd=work).returncode != 0
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
