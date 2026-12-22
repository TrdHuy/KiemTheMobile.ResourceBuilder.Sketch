import json
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

from matrix_plan import matrix_plan, check_artifacts, with_models, PINS


class Armors(unittest.TestCase):
    def test_mixed_jobs(self):
        names = [f"armor{i:02}.A{j}" for i in range(7) for j in range(45)]
        plan = matrix_plan(names)
        jobs = plan["matrix"]["include"]
        self.assertLessEqual(len(jobs), 256)
        for job in jobs:
            self.assertEqual(len({s.split('.')[0] for s in job["actions"].split()}), 1)
        self.assertEqual(sorted(names), sorted(k for j in jobs for k in j["actions"].split()))

    def test_asset_and_tool(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            folder = root / "armor01"
            folder.mkdir()
            model = folder / "model.yml"
            model.write_text('rebuild: {tools_commit: unknown}')
            plan = matrix_plan(["A", "armor01.A"])
            with self.assertRaises(ValueError):
                with_models(matrix_plan(["armor01.A"]), root)
            pin = next(iter(PINS))
            model.write_text('rebuild: {tools_commit: '+pin+'}')
            self.assertEqual(with_models(matrix_plan(["armor01.A"]), root)["matrix"]["include"][0]["designer"], pin)
            for asset, key in [("armor00", "A"), ("armor01", "armor01.A")]:
                (root / key).mkdir()
                with ZipFile(root / key / (asset+"-A-8dir.zip"), "w") as z:
                    z.writestr("manifest.json", json.dumps(dict(asset_id=asset, client_action="A", frames=[1],
                                                                directions=[0], cells=[1])))
            self.assertEqual(check_artifacts(root, plan["expected"])["found"], ["A", "armor01.A"])
