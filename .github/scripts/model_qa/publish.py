"""Tóm tắt trên cùng một comment, chỉ cập nhật đúng HEAD."""

import json
import os
from pathlib import Path
import subprocess
from ruamel.yaml import YAML
from review import summary
from send_review import upload


def gh(path, *args, body=None):
    command = ["gh", "api", path, *args]
    if body is not None:
        command.extend(["--input", "-"])
    return json.loads(
        subprocess.check_output(
            command, text=True, input=json.dumps({"body": body}) if body else None
        )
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
        f"[Run và log]({env['RUN_URL']}) · [Report HTML, ảnh, GIF và YAML]({env['ARTIFACT'] or env['RUN_URL']})",
    ]
    reports = sorted(
        (Path(env["RUNNER_TEMP"]) / "gate").glob("*/model-qa-report/diagnostics.yml")
    )
    if not reports:
        rows.append("Không có báo cáo. Xem lỗi đầu vào hoặc môi trường trong log.")
    failures = []
    for file in reports:
        data = YAML(typ="safe").load(file)

        def image(name, folder=file.parent):
            try:
                url = upload(folder, name)
            except Exception as exc:
                if name not in ("skeleton", "stand"):
                    failures.append(name)
                filename = name + (".gif" if name == "stand" else ".png")
                print(f"::warning::Không đính được {filename} ({type(exc).__name__})")
                return (
                    f"Ảnh `{filename}` nằm trong ZIP."
                    if env["ARTIFACT"]
                    else "Chưa tải được ảnh."
                )
            return f"![QA-{name}]({url})"

        section = summary(data, image)
        if len("\n".join(rows + section)) > 64000:
            rows.append("Các model còn lại nằm trong artifact.")
            break
        rows += ["", *section]
    if failures:
        rows.insert(2, "⚠️ Thiếu ảnh đính kèm. Kiểm tra bước đăng báo cáo.")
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
        if failures or not reports or not env["ARTIFACT"]:
            raise RuntimeError("Báo cáo chưa đủ bằng chứng")


if __name__ == "__main__":
    main()
