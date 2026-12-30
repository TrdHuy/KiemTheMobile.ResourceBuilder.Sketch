"""Bộ áo mặc định đi cùng PR đổi gói nguồn. Chạy script thật của ktmcli ở commit đã ghim, trên repo Resources giả."""
import hashlib
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from unittest import mock
import unittest
from zipfile import ZipFile

import godot_migrate as migrate
import godot_outfit as outfit
from test_godot_delivery import picture
from test_godot_export import ASTCENC, old_pack
from test_godot_migrate import MigrateTests as Migrate

BASE = {"base/actors.zip", "base/catalog.json"}
CLOTHES = {"Armor/armor00": (5, 6), "Helm/helm00": (0,), "Weapon/kongshou": (8,), "Weapon/danshoujian01": (8, 9)}


class OutfitTests(Migrate):
    """Thêm vào repo giả đủ gói của bộ áo mặc định, bản ghép sẵn và một bộ khác không liên quan."""

    @classmethod
    def setUpClass(cls):
        cls.scripts = outfit.scripts()
        code = "import json, bundled_outfit; print(json.dumps(bundled_outfit.used()))"
        cls.used = json.loads(outfit.python(cls.scripts, "-c", code))

    def setUp(self):
        super().setUp()
        packs = {path: self.old(path) for path in self.used}
        packs |= {f"character/Male/Armor/armor09/FreeRun_{d}.zip": self.old(f"character/Male/Armor/armor09/FreeRun_{d}.zip") for d in range(8)}
        order = {"DEFAULT": {"Dirs": {str(d): [5, 6, 0, 8, 9] for d in range(8)}}}
        files = {**packs, "index/layers.json": json.dumps({"actions": {}, "order": {"Male": order, "Female": order}})}
        for path in packs:
            group, name = path.removeprefix("character/").rsplit("/", 1)
            action, direction = name.removesuffix(".zip").rsplit("_", 1)
            files.setdefault(f"index/layers-{action}.json", {}).setdefault(group, {})[direction] = path
        for name, table in files.items():
            if isinstance(table, dict):
                old = json.loads(self.read(name)) if name in self.tree() else {}
                files[name] = json.dumps({**old, **table}, indent=1)
        # Bản ghép sẵn trên nhánh thật hiện không có sources.json.
        blank = io.BytesIO()
        with ZipFile(blank, "w") as package:
            package.writestr("index.json", "{}")
        packs = {"actors": blank.getvalue(), "world": b"the gioi"}
        files |= {f"base/{name}.zip": data for name, data in packs.items()} | {"base/loading.png": b"hinh"}
        row = lambda url: {"url": url, "size": 0, "sha256": ""}
        files["base/catalog.json"] = json.dumps({"schema": 1, "loading": {**row("loading.png"), "md5": ""},
                                                 "packs": {name: row(name + ".zip") for name in packs}})
        self.commit(files)

    def old(self, path, color="maroon"):
        clothes, name = "/".join(path.split("/")[2:4]), path.rsplit("_", 1)[1]
        d = int(name[0])
        return old_pack([[d * 2 + f, part, picture(color, d + f), -6, -60] for f in range(2) for part in CLOTHES.get(clothes, (5, 6))])

    def publish(self, ref="godot"):
        """Lệnh phát hành thật của ktmcli. Lệnh này từ chối khi bộ áo ghép sẵn cũ hơn gói nguồn."""
        with tempfile.TemporaryDirectory() as folder:
            tree = Path(folder, "tree")
            tree.mkdir()
            subprocess.run(["tar", "-x", "-C", tree], input=self.git("archive", ref), check=True)
            done = subprocess.run([sys.executable, "content_tree.py", "publish", tree, Path(folder, "cdn")], cwd=self.scripts,
                                  capture_output=True, text=True)
        return done.returncode == 0 and "CHÚ Ý" not in done.stdout, done.stdout + done.stderr

    def valid(self, ref="godot"):
        ok, text = self.publish(ref)
        self.assertTrue(ok, text)

    def test_outfit_travels_with_its_packs(self):
        self.migrate("Male/Armor", "--sets", "armor00")
        branch = "migrate/atlas-1"
        self.assertLessEqual(BASE, self.changed("godot", branch))
        self.assertIn("base/actors.zip", self.texts[0])
        self.valid(branch)
        catalog = json.loads(self.read("base/catalog.json", branch))
        self.assertEqual(catalog["packs"]["actors"]["size"], len(self.read("base/actors.zip", branch)))
        self.assertEqual(self.read("base/world.zip", branch), b"the gioi")
        self.merge()
        # Chạy lại: bộ áo cũng không đổi.
        self.migrate("Male/Armor", "--sets", "armor00")
        self.assertEqual(self.pulls, [])
        # Xuất hình mới từ Sketch đi cùng đường.
        actors = self.read("base/actors.zip")
        self.export(FreeRun="navy")
        self.assertLessEqual(BASE, self.changed("godot", self.pulls[0]["head"]["ref"]))
        self.merge()
        self.valid()
        self.assertNotEqual(self.read("base/actors.zip"), actors)

    def test_astc_outfit_follows_the_png_one(self):
        """Bản ASTC được làm lại cùng bản PNG, giữ mục của gói khác, và client không phải lùi về PNG."""
        table, path = outfit.ASTC_TABLE, outfit.ASTC[0]
        other = {"source": "cũ", "item": "astc4x4/base/outfit.zip"}
        self.commit({table: json.dumps({"actors": {"source": "cũ", "item": path}, "outfit": other}), path: b"cu", other["item"]: b"giu"})
        with mock.patch.dict(os.environ, ASTCENC=str(ASTCENC)):
            self.migrate("Male/Armor", "--sets", "armor00")
            self.assertLessEqual({table, path}, self.changed("godot", "migrate/atlas-1"))
            self.merge()
            self.migrate("Male/Armor", "--sets", "armor00")
            self.assertEqual(self.pulls, [])
            # Bản ASTC trên nhánh đích bị lệch: chạy lại thì sửa, dù không gói lớp nào đổi.
            good = self.read(path)
            stale = json.loads(self.read(table))
            stale["actors"]["source"] = "lệch"
            self.commit({table: json.dumps(stale), path: b"cu"})
            self.migrate("Male/Armor", "--sets", "armor00")
            self.assertEqual({table, path}, self.changed("godot", self.pulls[0]["head"]["ref"]))
            self.merge()
            self.assertEqual(self.read(path), good)
        raw = self.read("base/actors.zip")
        self.assertEqual(json.loads(self.read(table)),
                         {"actors": {"source": hashlib.sha256(raw).hexdigest(), "item": path}, "outfit": other})
        with ZipFile(io.BytesIO(raw)) as old, ZipFile(io.BytesIO(self.read(path))) as new:
            before, after, info = json.loads(old.read("index.json")), json.loads(new.read("index.json")), json.loads(new.read("texture.json"))
            self.assertEqual(set(new.namelist()), {"index.json", "texture.json", *(name + ".astc" for name in before)})
            for name, clip in before.items():
                shape = lambda c: [[row[2:] for row in pose] for pose in c["poses"]]
                self.assertEqual(shape(clip), shape(after[name]))
                width, height = info[name]["width"], info[name]["height"]
                self.assertEqual(len(new.read(name + ".astc")), 16 + (width + 3) // 4 * ((height + 3) // 4) * 16)
                self.assertTrue(all(x >= 0 and y >= 0 and x + w <= width and y + h <= height
                                    for pose in after[name]["poses"] for x, y, w, h, *_ in pose))

    def test_other_clothes_leave_the_outfit_alone(self):
        self.migrate("Male/Armor", "--sets", "armor09")
        self.assertFalse(BASE & self.changed("godot", "migrate/atlas-1"))
        self.assertNotIn("base/actors.zip", self.texts[0])

    def test_open_pull_rebuilds_on_the_new_base(self):
        """Hai PR cùng ghép lại bộ áo, và nhánh gốc còn đổi một gói chính khác: chạy lại thì có đủ phần của cả ba."""
        self.migrate("Male/Armor", "--sets", "armor00")
        first = self.pulls.pop()
        self.migrate("Male/Helm")
        self.merge()
        self.commit({"base/world.zip": b"the gioi moi"})
        self.pulls = [first]
        self.migrate("Male/Armor", "--sets", "armor00")
        self.merge()
        self.valid()
        self.assertEqual(json.loads(self.read("base/catalog.json"))["packs"]["world"]["size"], len(b"the gioi moi"))

    def test_missing_source_stops(self):
        subprocess.run(["git", "-C", self.disk, "rm", "-q", self.used[-1]], check=True)
        self.commit({})
        with self.assertRaisesRegex(SystemExit, "thiếu 1 gói để ghép"):
            self.migrate("Male/Armor", "--sets", "armor00")
        self.assertEqual(self.pulls, [])

    def test_outfit_is_built_once_from_the_final_tree(self):
        """Bộ áo dùng gói của nhiều đợt: chỉ commit cuối ghép lại, kể cả khi bị ngắt ngay trước đó."""
        with mock.patch.object(migrate, "BATCH", 100):
            with mock.patch.object(outfit, "rebuild", side_effect=KeyboardInterrupt), self.assertRaises(KeyboardInterrupt):
                self.migrate("*")
            self.assertEqual(self.pulls, [])
            self.assertFalse(BASE & self.changed("godot", migrate.WORK))
            self.migrate("*")
        branch = "migrate/atlas-2"
        self.assertGreater(len(self.git("rev-list", f"godot..{branch}").split()), 4)
        self.assertEqual(len(self.git("rev-list", f"godot..{branch}", "--", "base/actors.zip").split()), 1)
        self.assertIn("publish` của ktmcli: `PASS", self.texts[0])
        self.valid(branch)

    def test_branch_that_cannot_be_published_never_becomes_a_pull(self):
        """Nhánh có actors.zip cũ hơn gói nguồn: lệnh publish thật từ chối, không có PR."""
        self.migrate("Male/Armor", "--sets", "armor00")
        self.merge()
        with mock.patch.object(outfit, "rebuild", return_value={}), self.assertRaisesRegex(SystemExit, "publish: base/actors.zip cũ hơn"):
            self.migrate("Male/Helm")
        self.assertEqual(self.pulls, [])


# Chỉ chạy các test của riêng file này, không chạy lại test của lớp cha.
for name in [n for n in dir(Migrate) if n.startswith("test_")]:
    setattr(OutfitTests, name, None)
del Migrate

if __name__ == "__main__":
    unittest.main()
