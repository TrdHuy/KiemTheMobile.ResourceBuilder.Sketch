import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

from matrix_plan import check_artifacts, main, matrix_plan


class MatrixPlanTests(unittest.TestCase):
    def test_dynamic_jobs(self):
        for n in (1, 40, 256, 257, 1024):
            names = [f"Action{i:04}" for i in range(n)]
            result = matrix_plan(names)
            jobs = result["matrix"]["include"]
            self.assertLessEqual(len(jobs), 256)
            self.assertEqual(sorted(a for j in jobs for a in j["actions"].split()), names)
            self.assertEqual(len({j["id"] for j in jobs}), len(jobs))
            self.assertTrue(all(j["timeout"] <= 360 for j in jobs))
            if n <= 256:
                self.assertEqual(len(jobs), n)
                self.assertTrue(all(j["timeout"] == 90 for j in jobs))

    def test_benchmark(self):
        result = matrix_plan(["JumpFly", "FreeRun"], "JumpFly", benchmark=True)
        self.assertEqual(result["mode"], "benchmark")
        self.assertEqual([j["workers"] for j in result["matrix"]["include"]], ["1", "2", "4"])
        self.assertTrue(all(j["actions"] == "JumpFly" for j in result["matrix"]["include"]))

    def test_invalid_selection(self):
        for names in ([], ["A", "A"], ["A;rm"]):
            with self.assertRaises(ValueError):
                matrix_plan(names)
        with self.assertRaises(ValueError):
            matrix_plan(["A"], "B")
        with self.assertRaises(ValueError):
            matrix_plan([f"A{i}" for i in range(1025)])

    def test_benchmark_report_is_forwarded_without_claiming_pixel_parity(self):
        rows = [{"workers": n, "threads": [4 // n] * n,
                 "render_seconds": 10 + n, "total_seconds": 20 + n,
                 "pixel_identical": n == 1, "poses": 112} for n in (1, 2, 4)]
        with tempfile.TemporaryDirectory() as temp:
            output, summary = Path(temp) / "output", Path(temp) / "summary"
            with patch.dict(os.environ, {"GITHUB_OUTPUT": str(output), "GITHUB_STEP_SUMMARY": str(summary)}), \
                    patch("sys.argv", ["matrix_plan.py", "benchmark", temp, "JumpFly"]), \
                    patch("matrix_plan.benchmark_report", return_value=rows):
                main()
            key, report = output.read_text().strip().split("=", 1)
            self.assertEqual(key, "report")
            self.assertEqual(json.loads(report), rows)
            self.assertIn("Pixel output differs", summary.read_text())
            self.assertIn("One sample per configuration", summary.read_text())

    def test_artifact_completeness(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "A").mkdir()
            with ZipFile(root / "A/armor00-A-8dir.zip", "w") as archive:
                archive.writestr("manifest.json", json.dumps(
                    {"client_action": "A", "frames": [1], "directions": list(range(8)),
                     "cells": [0]*8}))
            report = check_artifacts(root, ["A", "B"])
            self.assertEqual(report["missing"], ["B"])
            self.assertEqual(report["found"], ["A"])
            self.assertTrue(report["has_zips"])
            self.assertEqual(check_artifacts(root, ["B"])["unexpected"], ["A"])
            (root / "A/armor00-A-8dir.zip").write_bytes(b"broken")
            self.assertTrue(check_artifacts(root, ["A"])["invalid"])

