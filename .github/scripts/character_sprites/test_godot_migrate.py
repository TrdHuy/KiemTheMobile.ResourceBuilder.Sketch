"""Chuyển gói cũ trên repo Resources giả, không cần Blender hay dữ liệu của Sketch."""
import json
import os
import subprocess
from unittest import mock
import unittest

import godot_export as export
import godot_migrate as migrate
from test_godot_delivery import ARMOR, HANDS, HELM, LAYERS, README, REPO, SWORD, Resources, picture
from test_godot_export import ASTCENC, old_pack


class MigrateTests(Resources):
    def migrate(self, group, *extra):
        self.runs += 1
        with mock.patch.object(migrate, "gh", self.gh), mock.patch.object(export, "gh", self.gh), \
                mock.patch.dict(os.environ, {"ASTCENC": ASTCENC}):
            migrate.main(["run", group, "--repo", REPO, "--url", self.repo.as_uri(), "--work", str(self.root / f"work{self.runs}.git"),
                          "--out", str(self.root / f"out{self.runs}"), "--run", str(self.runs), "--jobs", "2", *extra])

    def test_old_packs_need_no_blender(self):
        before = {p: self.art(p) for p in self.tree() if p.endswith(".zip")}
        self.migrate("Male/Armor")
        self.assertEqual(self.changed("godot", "migrate/male-armor-1"), self.packs(ARMOR, "FreeRun", "FreeWalk") | {
            "README.md", "index/layers-FreeRun.astc4x4.json", "index/layers-FreeWalk.astc4x4.json"})
        self.merge()
        self.valid()
        self.assertEqual({p: self.art(p) for p in before}, before)
        self.assertIn("Chuyển 16 gói, 0 gói", self.texts[0])
        # Chạy lại: không có commit, không có PR.
        self.migrate("Male/Armor")
        self.assertEqual(self.pulls, [])

    def test_scope_and_dry_run(self):
        self.migrate("Female/Weapon", "--dry-run")
        self.assertEqual((self.pulls, self.git("for-each-ref", "refs/heads/migrate")), ([], b""))
        self.migrate("Female/Weapon", "--sets", "kiem dao*", "--actions", "*Walk")
        self.assertEqual(self.changed("godot", "migrate/female-weapon-2"),
                         self.packs(SWORD, "FreeWalk") | {"README.md", "index/layers-FreeWalk.astc4x4.json"})
        self.valid("migrate/female-weapon-2")
        # Mở rộng phạm vi khi PR còn mở: vẫn một PR, chỉ thêm phần mới.
        first = self.git("rev-parse", "migrate/female-weapon-2").decode().strip()
        self.migrate("Female/Weapon")
        self.assertEqual(len(self.pulls), 1)
        self.assertEqual(self.changed(first, "migrate/female-weapon-2"),
                         self.packs(SWORD, "FreeRun") | {"index/layers-FreeRun.astc4x4.json"})
        self.migrate("Female/Weapon")
        self.assertEqual(len(self.git("rev-list", "godot..migrate/female-weapon-2").split()), 2)
        with self.assertRaisesRegex(SystemExit, "Không có gói nào khớp"):
            self.migrate("Female/Weapon", "--sets", "sai")

    def test_groups_come_from_the_branch(self):
        target = export.Target(self.root / "work.git", self.repo.as_uri(), "godot")
        target.fetch("godot")
        target.tree["character/Rider/horse05/RideRun_0.zip"] = target.tree["monster/a/b.zip"] = "0"
        every = ["Female/Weapon", "Male/Armor", "Male/Helm", "Male/Weapon", "Rider"]
        self.assertEqual(migrate.groups(target.tree, "*"), every)
        self.assertEqual(migrate.groups(target.tree, "Male/* Rider"), every[1:])
        self.assertEqual(migrate.chosen(target.tree, "Rider"), ["character/Rider/horse05/RideRun_0.zip"])

    def test_two_groups_share_the_index_files(self):
        """Hai PR cùng tạo chỉ mục ASTC: merge một PR, chạy lại PR kia thì merge được và đủ cả hai."""
        self.migrate("Male/Armor")
        first = self.pulls.pop()
        self.migrate("Male/Helm")
        self.merge()
        self.pulls = [first]
        with self.assertRaises(subprocess.CalledProcessError):
            self.merge()
        self.pulls = [first]
        self.migrate("Male/Armor")
        self.merge()
        self.valid()
        self.assertEqual(set(json.loads(self.read("index/layers-FreeRun.astc4x4.json"))), {ARMOR, HELM})

    def test_new_art_on_the_base_branch_wins(self):
        """Hình mới vào nhánh gốc khi PR chuyển đổi còn mở: không đưa hình cũ trở lại."""
        self.migrate("Male/Armor")
        path = f"character/{ARMOR}/FreeRun_3.zip"
        self.commit({path: old_pack([[6 + f, part, picture("lime", f), -6, -60] for f in range(2) for part in LAYERS[ARMOR].values()])})
        want = self.art(path)
        self.migrate("Male/Armor", "--actions", "FreeWalk")
        self.merge()
        self.valid()
        self.assertEqual(self.art(path), want)

    def test_export_after_migration_keeps_the_new_format(self):
        self.migrate("Male/Armor")
        self.merge()
        tree = self.tree()
        self.export(FreeRun="navy")
        self.assertEqual(self.changed("godot", "sketch/male-armor00-2"), self.packs(ARMOR, "FreeRun"))
        self.merge()
        self.valid()
        # Các gói còn lại không đổi, và chuyển lần nữa cũng không đổi gì.
        self.assertEqual({p for p, oid in self.tree().items() if tree.get(p) != oid}, self.packs(ARMOR, "FreeRun"))
        self.migrate("Male/Armor")
        self.assertEqual(self.pulls, [])

    def test_missing_astc_is_added_without_touching_png(self):
        self.migrate("Male/Weapon")
        self.merge()
        tree = self.tree()
        gone = [p for p in self.packs(HANDS, "FreeRun") if p.startswith("astc4x4/")]
        for path in gone:
            (self.disk / path).unlink(missing_ok=True)
        subprocess.run(["git", "-C", self.disk, "fetch", "-q", self.repo.as_uri(), "godot"], check=True)
        subprocess.run(["git", "-C", self.disk, "checkout", "-q", "--detach", "FETCH_HEAD"], check=True)
        subprocess.run(["git", "-C", self.disk, "rm", "-q", *gone], check=True)
        self.commit({"index/layers-FreeRun.astc4x4.json": "{}\n"})
        self.migrate("Male/Weapon")
        self.merge()
        self.assertEqual(self.tree(), tree)

    def test_encode_again_keeps_png(self):
        self.migrate("Male/Helm")
        self.merge()
        settings = json.loads((export.ATLAS / "profiles.json").read_bytes())
        tool = self.root / "atlas"
        tool.mkdir()
        for path in export.ATLAS.glob("*.*"):
            (tool / path.name).write_bytes(path.read_bytes())
        settings["astc4x4"]["astcenc"][0] = "-fastest"
        (tool / "profiles.json").write_text(json.dumps(settings))
        with mock.patch.object(migrate, "ATLAS", tool):
            self.migrate("Male/Helm")
            self.assertEqual(self.pulls, [])
            self.migrate("Male/Helm", "--again")
        changed = self.changed("godot", self.pulls[0]["head"]["ref"])
        self.assertTrue(changed)
        self.assertLessEqual(changed, {p for p in self.packs(HELM, "FreeRun", "FreeWalk") if p.startswith("astc4x4/")})

    def test_one_broken_pack_stops_the_group(self):
        self.commit({f"character/{HELM}/FreeRun_4.zip": b"khong phai zip"})
        with self.assertRaisesRegex(SystemExit, "Không tạo PR"):
            self.migrate("Male/Helm")
        self.assertEqual((self.pulls, self.git("for-each-ref", "refs/heads/migrate")), ([], b""))
        manifest = json.loads((self.root / "out1/result/manifest.json").read_bytes())
        self.assertEqual(list(manifest["failed"]), [f"character/{HELM}/FreeRun_4.zip"])

    def test_push_limit(self):
        with mock.patch.object(export, "PUSH_LIMIT", 1000), self.assertRaisesRegex(SystemExit, "chia nhỏ phạm vi"):
            self.migrate("Male/Helm")
        self.assertEqual(self.pulls, [])

    def test_readme_row_is_added_once(self):
        self.migrate("Male/Helm")
        self.merge()
        self.migrate("Male/Weapon")
        self.merge()
        self.assertEqual(self.read("README.md").decode(), README.replace("| `base/`", export.README_ROW + "| `base/`"))


if __name__ == "__main__":
    unittest.main()
