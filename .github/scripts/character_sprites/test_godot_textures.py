"""Bật và tắt khóa textures trên repo Resources giả."""
import json
from unittest import mock
import unittest

import godot_textures as textures
from test_godot_delivery import REPO, Resources


class TexturesTests(Resources):
    def switch(self, state):
        self.runs += 1
        with mock.patch.object(textures, "gh", self.gh):
            textures.main([state, "--repo", REPO, "--url", self.repo.as_uri(), "--work", str(self.root / f"work{self.runs}.git"),
                           "--run", str(self.runs)])

    def add_astc(self):
        """Chỉ mục và tên gói ASTC, nội dung gói không quan trọng ở đây."""
        files = {}
        for action in ("FreeRun", "FreeWalk"):
            table = json.loads(self.read(f"index/layers-{action}.json"))
            table = {g: {d: "astc4x4/" + p for d, p in row.items()} for g, row in table.items()}
            files[f"index/layers-{action}.astc4x4.json"] = json.dumps(table)
            files.update((p, b"goi") for row in table.values() for p in row.values())
        self.commit(files)

    def test_on_then_off(self):
        self.add_astc()
        before = json.loads(self.read("index/layers.json"))
        self.switch("off")
        self.assertEqual(self.pulls, [])
        self.switch("on")
        self.assertEqual(self.changed("godot", "textures/astc-2"), {"index/layers.json"})
        self.assertIn("Đã kiểm 64 gói", self.texts[0])
        with self.assertRaisesRegex(SystemExit, "Đang có PR"):
            self.switch("on")
        self.merge()
        self.assertEqual(json.loads(self.read("index/layers.json")), before | {"textures": {"astc4x4": 1}})
        self.switch("on")
        self.assertEqual(self.pulls, [])
        self.switch("off")
        self.merge()
        self.assertEqual(json.loads(self.read("index/layers.json")), before)

    def test_missing_astc_stops(self):
        with self.assertRaisesRegex(SystemExit, "64 trên 64 gói"):
            self.switch("on")
        self.add_astc()
        table = json.loads(self.read("index/layers-FreeRun.astc4x4.json"))
        next(iter(table.values())).pop("3")
        self.commit({"index/layers-FreeRun.astc4x4.json": json.dumps(table)})
        with self.assertRaisesRegex(SystemExit, "1 trên 64 gói"):
            self.switch("on")
        self.assertEqual(self.pulls, [])


if __name__ == "__main__":
    unittest.main()
