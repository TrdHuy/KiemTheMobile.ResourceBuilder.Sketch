"""Tóm tắt trên cùng một comment, chỉ cập nhật đúng HEAD."""

import json
import os
from pathlib import Path
import subprocess
from ruamel.yaml import YAML


def gh(path, *args, body=None):
    command = ["gh", "api", path, *args]
    if body is not None:
        command.extend(["--input", "-"])
    return json.loads(
        subprocess.check_output(
            command, text=True, input=json.dumps({"body": body}) if body else None
        )
    )


def cell(value):
    if isinstance(value, float):
        return f"{value:.6g}"
    return (
        str(value)
        .replace("|", "/")
        .replace("\n", " ")
        .replace("@", "＠")
        .replace("<", "&lt;")
        .replace("‘", "")[:90]
    )


def main():
    env = os.environ
    path = "repos/" + env["GITHUB_REPOSITORY"]
    pr = env["PR_NUMBER"]
    marker = "<!-- sketch-3d-model-qa -->"

    def current():
        return gh(path + "/pulls/" + pr)["head"]["sha"] == env["PR_SHA"]

    if not current():
        return
    rows = [
        marker,
        "## 3D Model QA · " + env["PR_SHA"][:8],
        f"[Run và log]({env['RUN_URL']}) · [Report HTML, GIF, ảnh và YAML]({env['ARTIFACT'] or env['RUN_URL']})",
    ]
    reports = sorted(
        (Path(env["RUNNER_TEMP"]) / "gate").glob("*/model-qa-report/diagnostics.yml")
    )
    if not reports:
        rows.append("Không có báo cáo. Xem lỗi đầu vào hoặc môi trường trong log.")
    for file in reports:
        data = YAML(typ="safe").load(file)
        rows.extend(
            [
                "",
                f"### {cell(data['asset'])} · {data['status']} · {data['seconds']} s",
                f"{len(data['errors'])} phát hiện. Mở index.html trong ZIP để xem từng vùng.",
            ]
        )
        if data["errors"]:
            rows += [
                "",
                "|Mức|Mã|Vùng|Chuẩn|Đo|Δ|Ngưỡng|",
                "|---|---|---|---|---|---|---|",
            ]
            for e in data["errors"][:12]:
                rows.append(
                    "|"
                    + "|".join(
                        cell(e.get(k))
                        for k in (
                            "severity",
                            "id",
                            "region",
                            "expected",
                            "actual",
                            "delta",
                            "tolerance",
                        )
                    )
                    + "|"
                )
    text = "\n".join(rows)
    Path(env["GITHUB_STEP_SUMMARY"]).write_text(text)
    endpoint = path + "/issues/" + pr + "/comments"
    previous = next(
        (
            c
            for page in gh(endpoint + "?per_page=100", "--paginate", "--slurp")
            for c in page
            if c["user"]["login"] == "github-actions[bot]"
            and c["body"].startswith(marker)
        ),
        None,
    )
    if current():
        if previous:
            gh(
                path + "/issues/comments/" + str(previous["id"]),
                "-X",
                "PATCH",
                body=text,
            )
        else:
            gh(endpoint, "-X", "POST", body=text)


if __name__ == "__main__":
    main()
