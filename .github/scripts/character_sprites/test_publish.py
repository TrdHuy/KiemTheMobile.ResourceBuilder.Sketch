import io
import json
import os
from contextlib import redirect_stdout
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import publish


class PublishTests(unittest.TestCase):
    marker = "<!-- sketch-sprite-build:yaml -->"

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.folder = Path(temp.name)
        self.sha = "a" * 40
        self.env = {
            "GITHUB_REPOSITORY": "example/sketch", "GITHUB_RUN_ID": "42",
            "PR_NUMBER": "130", "PR_SHA": self.sha, "SPRITE_FORMAT": "yaml",
            "SPRITES_DIR": str(self.folder), "BUILD_RESULT": "success",
            "BUILD_MODE": "benchmark", "EXPECTED_ACTIONS": "[]",
            "ARTIFACT_URL": "https://github.com/example/sketch/actions/runs/42#artifacts",
        }

    def pr(self, **changes):
        return {"state": "open", "head": {"sha": self.sha},
                "title": "[sprite-ci] Render workers", **changes}

    def run_publish(self, snapshots=None, comments=None, **env):
        snapshots = iter(snapshots or [self.pr(), self.pr()])
        writes = []

        def remote(path, *args, body=None):
            if body is not None:
                writes.append((path, args, body["body"]))
                return {"html_url": "https://github.com/example/sketch/pull/130#issuecomment-7"}
            if path.endswith("/pulls/130"):
                return next(snapshots)
            if path.endswith("/comments?per_page=100"):
                return [comments or []]
            raise AssertionError("Unexpected API request: " + path)

        with patch.dict(os.environ, self.env | env, clear=True), \
                patch.object(publish, "api", side_effect=remote), \
                patch.object(publish, "attachment", return_value="https://github.com/user-attachments/assets/test") as attach, \
                patch.object(publish, "previews", return_value=[("sprites/combined.png", b"png")]), \
                redirect_stdout(io.StringIO()):
            publish.main()
        return writes, attach

    def add_sprite(self):
        action = self.folder / "JumpFly"
        action.mkdir()
        with ZipFile(action / "armor00-JumpFly-8dir.zip", "w") as archive:
            archive.writestr("manifest.json", json.dumps({
                "client_action": "JumpFly", "frames": [0], "directions": ["S"], "roles": ["BODY"],
                "provenance": {"approved_blend_sha256": "approved", "rigged_glb_sha256": "rigged",
                               "rebuilt_blend_sha256": "rendered"},
            }))
        (action / "legacy.json").write_text(json.dumps({
            "status": "ok", "frames": 1, "equipment": ["armor00"], "commit": "legacy",
        }))
        (action / "compare.gif").write_bytes(b"gif")

    def test_current_sprite_ci_creates_or_updates_one_bot_comment(self):
        human = {"id": 6, "user": {"login": "reviewer"}, "body": self.marker}
        bot = {"id": 7, "user": {"login": "github-actions[bot]"}, "body": self.marker + " old"}
        for comments, method, endpoint in (([human], "POST", "/issues/130/comments"),
                                            ([human, bot], "PATCH", "/issues/comments/7")):
            with self.subTest(method=method):
                writes, _ = self.run_publish(comments=comments)
                self.assertEqual(len(writes), 1)
                path, args, body = writes[0]
                self.assertTrue(path.endswith(endpoint))
                self.assertEqual(args, ("-X", method))
                self.assertTrue(body.startswith(self.marker))
                self.assertIn(self.sha, body)

    def test_stale_closed_or_unrelated_pr_does_not_publish(self):
        for pr in (self.pr(head={"sha": "b" * 40}), self.pr(state="closed"),
                   self.pr(title="Unrelated change")):
            with self.subTest(pr=pr):
                writes, attach = self.run_publish([pr])
                self.assertEqual(writes, [])
                attach.assert_not_called()

    def test_changed_head_during_preview_does_not_update_comment(self):
        self.add_sprite()
        writes, attach = self.run_publish([self.pr(), self.pr(head={"sha": "b" * 40})])
        self.assertTrue(attach.called)
        self.assertEqual(writes, [])

    def test_normal_build_keeps_legacy_preview_and_sheet(self):
        self.add_sprite()
        normal = self.pr(title="[sprite-build] JumpFly")
        writes, attach = self.run_publish([normal, normal], BUILD_MODE="build",
                                         EXPECTED_ACTIONS='["JumpFly"]')
        self.assertEqual(len(writes), 1)
        self.assertIn("Legacy bên trái", writes[0][2])
        self.assertIn("combined.png", writes[0][2])
        self.assertNotIn("Blender render benchmark", writes[0][2])
        self.assertEqual(attach.call_count, 2)

    def test_benchmark_report_and_failure_are_both_visible(self):
        rows = [{"workers": n, "threads": threads, "render_seconds": seconds,
                 "total_seconds": seconds + 15, "pixel_identical": n != 4, "poses": 112}
                for n, threads, seconds in ((1, [4], 701.125), (2, [2, 2], 567.544), (4, [1] * 4, 610.875))]
        writes, _ = self.run_publish(BENCHMARK_REPORT=json.dumps(rows), BUILD_RESULT="failure",
                                     FAILED_STEP="benchmark comparison")
        body = writes[0][2]
        for seconds in ("701.125", "567.544", "610.875"):
            self.assertIn(seconds, body)
        self.assertIn("2 worker", body)
        self.assertIn("Build thất bại", body)
        self.assertIn("benchmark comparison", body)
        self.assertIn("Pixel output differs", body)

    def test_missing_benchmark_report_is_explicit(self):
        writes, _ = self.run_publish(BENCHMARK_REPORT="", BUILD_RESULT="failure",
                                     FAILED_STEP="benchmark report")
        body = writes[0][2]
        self.assertRegex(body.lower(), r"(?:chưa|không)[^\n]*benchmark")
        self.assertIn("Build thất bại", body)


if __name__ == "__main__":
    unittest.main()
