"""Kiểm QA từ artifact mới và áp quyết định duyệt từng ô trên đúng commit của PR."""

import argparse
import json
import os
from pathlib import Path
import re
import sys
from zipfile import ZipFile

from publish import api


def calibrated(meta):
    return (meta["sex"], meta["asset_id"], meta["client_action"]) == ("Male", "armor00", "MeleeWCut")


def approved_cells(repo, pr, sha):
    if not pr:
        return {}
    root = f"repos/{repo}"
    pages = api(f"{root}/pulls/{pr}/reviews?per_page=100", "--paginate", "--slurp")
    latest = {}
    for page in pages:
        for review in page:
            if review["commit_id"] == sha and review["state"] in ("APPROVED", "CHANGES_REQUESTED", "DISMISSED"):
                latest[review["user"]["login"]] = review
    decisions = {}
    for user, review in latest.items():
        if review["state"] != "APPROVED":
            continue
        pattern = r"^\[silhouette-ok\] (\w+) ((?:[SNWE]{1,2}/\d+)(?: [SNWE]{1,2}/\d+)*) \| (\S[^\r\n]*)$"
        lines = re.findall(pattern, "\n".join((review["body"] or "").splitlines()), flags=re.MULTILINE)
        if not lines:
            continue
        permission = api(f"{root}/collaborators/{user}/permission")["permission"]
        if permission not in ("write", "maintain", "admin"):
            continue
        for action, cells, reason in lines:
            if reason.strip() == "<lý do>":
                continue
            for cell in cells.split():
                decisions[action, cell] = dict(reviewer=user, reason=reason.strip(), url=review["html_url"])
    return decisions


def check(folder, action, decisions):
    directory = folder / action
    archive, = directory.glob("*-8dir.zip")
    with ZipFile(archive) as z:
        meta = json.loads(z.read("manifest.json"))
    if meta["client_action"] != action:
        raise ValueError("Tên Action trong artifact khác action được chọn")
    legacy = json.loads((directory / "legacy.json").read_text())
    if legacy["status"] == "missing" and not calibrated(meta):
        return dict(status="UNMEASURED", detail=legacy["detail"])
    if legacy["status"] != "ok":
        raise ValueError(legacy.get("detail", "Thiếu nguồn Legacy"))
    if legacy.get("silhouette_detail"):
        if calibrated(meta):
            raise ValueError(legacy["silhouette_detail"])
        return dict(status="UNMEASURED", detail=legacy["silhouette_detail"])
    qa = json.loads((directory / "silhouette/qa.json").read_text())
    col, = qa["columns"]
    expected = {(d, f) for d in meta["directions"] for f in range(len(meta["frames"]))}
    cells = col["cells"]
    if (qa["action"] != action or len(cells) != len(expected)
            or {(c["direction"], c["frame"]) for c in cells} != expected):
        raise ValueError("Thiếu hoặc trùng frame–hướng trong QA")
    required = calibrated(meta)
    if required and (len(expected) != 104 or col["thresholds"] != {"coverage": 0.75, "iou": 0.55}):
        raise ValueError("Sai số ô hoặc ngưỡng hiệu chuẩn của MeleeWCut")
    flags = []
    for cell in cells:
        if cell["status"] == "NEEDS_REVIEW":
            key = f"{cell['direction']}/{cell['frame']}"
            flags.append(dict(cell, key=key, approval=decisions.get((action, key))))
        elif cell["status"] != ("PASS" if required else "MEASURED"):
            raise ValueError("Trạng thái ô QA khác phạm vi hiệu chuẩn")
    pending = sum(row["approval"] is None for row in flags)
    status = "MEASURED"
    if required:
        status = "NEEDS_REVIEW" if pending else "PASS"
    return dict(status=status, total=len(cells), thresholds=col["thresholds"], flagged=flags, pending=pending)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("folder", type=Path)
    p.add_argument("actions", type=Path)
    args = p.parse_args()
    decisions = approved_cells(os.getenv("GITHUB_REPOSITORY"), os.getenv("PR_NUMBER"), os.getenv("PR_SHA"))
    failed = False
    for action in args.actions.read_text().splitlines():
        try:
            result = check(args.folder, action, decisions)
        except (OSError, ValueError, KeyError) as exc:
            result = dict(status="ERROR", detail=str(exc))
        (args.folder / action / "silhouette-gate.json").write_text(json.dumps(result, ensure_ascii=False, indent=2))
        print(action, result["status"], result.get("detail", ""), "ô chờ duyệt:", result.get("pending", 0))
        failed |= result["status"] in ("ERROR", "NEEDS_REVIEW")
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
