"""Phân luồng theo cả tên cũ và mới, không dựa vào title PR."""

import json
import os
from pathlib import Path
import re
import subprocess
import sys

PREFIX = "CharacterActionSet/Male/Armor/"
MODEL = re.compile(
    r"CharacterActionSet/Male/Armor/([\w-]+)/(model\.yml|rig\.yml|parts\.json|bundle-groups\.json|actions/(\w+)\.(?:action\.yml|render\.json))",
    re.ASCII,
)


def select(paths):
    scopes = ["bundles", "action", "parts", "full"]
    models = {}
    for path in paths:
        match = MODEL.fullmatch(path)
        if not match:
            continue
        name, file, action = match.groups()
        item = models.setdefault(name, dict(scope="bundles", actions=[]))
        scope = {"bundle-groups.json": "bundles", "parts.json": "parts"}.get(
            file, "action" if action else "full"
        )
        item["scope"] = max(item["scope"], scope, key=scopes.index)
        if action and action not in item["actions"]:
            item["actions"].append(action)
    if models and any(
        x.startswith(
            ("CharacterActionSet/Male/Baseline/", "CharacterActionSet/Male/Baseline3D/")
        )
        for x in paths
    ):
        raise ValueError("Không đổi chuẩn trong PR model")
    if not models and any(
        x.startswith((".github/scripts/model_qa/", ".github/workflows/model-qa.yml"))
        for x in paths
    ):
        models["armor00"] = dict(scope="full", actions=[])
    return models


if __name__ == "__main__":
    diff = subprocess.check_output(
        ["git", "diff", "--no-renames", "--name-only", "-z", sys.argv[1] + "...HEAD"]
    )
    models = select(diff.decode().strip("\0").split("\0"))
    Path("plan.json").write_text(json.dumps(models))
    with open(os.environ["GITHUB_OUTPUT"], "a") as out:
        print("active=" + str(bool(models)).lower(), file=out)
