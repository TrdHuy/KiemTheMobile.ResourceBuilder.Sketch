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
            migrate.main([group, "--repo", REPO, "--url", self.repo.as_uri(), "--work", str(self.root / f"work{self.runs}.git"),
                          "--out", str(self.root / f"out{self.runs}"), "--run", str(self.runs), "--jobs", "2", *extra])

    def test_old_packs_need_no_blender(self):
        before = {p: self.art(p) for p in self.tree() if p.endswith(".zip")}
        self.migrate("Male/Armor")
        self.assertEqual(self.changed("godot", "migrate/atlas-1"), self.packs(ARMOR, "FreeRun", "FreeWalk") | {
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
        self.assertEqual((self.pulls, self.refs()), ([], []))
        self.migrate("Female/Weapon", "--sets", "kiem dao*", "--actions", "*Walk")
        self.assertEqual(self.changed("godot", "migrate/atlas-2"),
                         self.packs(SWORD, "FreeWalk") | {"README.md", "index/layers-FreeWalk.astc4x4.json"})
        self.valid("migrate/atlas-2")
        # Mở rộng phạm vi khi PR còn mở: vẫn một PR, chỉ thêm phần mới.
        first = self.git("rev-parse", "migrate/atlas-2").decode().strip()
        self.migrate("Female/Weapon")
        self.assertEqual(len(self.pulls), 1)
        self.assertEqual(self.changed(first, "migrate/atlas-2"),
                         self.packs(SWORD, "FreeRun") | {"index/layers-FreeRun.astc4x4.json"})
        self.migrate("Female/Weapon")
        self.assertEqual(len(self.git("rev-list", "godot..migrate/atlas-2").split()), 2)
        with self.assertRaisesRegex(SystemExit, "Không có gói nào khớp"):
            self.migrate("Female/Weapon", "--sets", "sai")

    def test_scope_patterns(self):
        paths = [f"character/{g}/{a}_0.zip" for g, a in (("Male/Armor/armor00", "FreeRun"), ("Rider/horse05", "RideRun"))]
        tree = dict.fromkeys([*paths, "monster/a/b.zip"], "0")
        self.assertEqual(migrate.chosen(tree), paths)
        self.assertEqual(migrate.chosen(tree, "Rider Female/*"), paths[1:])
        self.assertEqual(migrate.chosen(tree, "*", "armor0*", "Free*"), paths[:1])

    def refs(self):
        return self.git("for-each-ref", "--format=%(refname:short)", "refs/heads/migrate", "refs/heads/migrate-dang-chay").decode().split()

    def commits(self, branch):
        return self.git("rev-list", "--first-parent", f"godot..{branch}").split()

    def everything(self):
        packs = {p for g in LAYERS for p in self.packs(g, "FreeRun", "FreeWalk")}
        return packs | {"README.md", "index/layers-FreeRun.astc4x4.json", "index/layers-FreeWalk.astc4x4.json"}

    def test_all_groups_in_one_pull(self):
        with mock.patch.object(migrate, "BATCH", 24):
            self.migrate("*")
            self.assertEqual((len(self.pulls), self.refs()), (1, ["migrate/atlas-1"]))
            self.assertEqual(self.changed("godot", "migrate/atlas-1"), self.everything())
            self.assertEqual(len(self.commits("migrate/atlas-1")), 3)  # 64 gói, mỗi đợt 24
            self.valid("migrate/atlas-1")
            self.assertIn("Chuyển 64 gói, 0 gói", self.texts[0])
            # PR còn mở và sau khi merge: chạy lại đều không sinh gì.
            refs = self.git("for-each-ref")
            self.migrate("*")
            self.assertEqual((self.git("for-each-ref"), len(self.texts)), (refs, 1))
            self.merge()
            self.migrate("*")
            self.assertEqual((self.pulls, self.refs()), ([], ["migrate/atlas-1"]))
            self.valid()

    def stop(self, at, group="*", *extra):
        """Lượt chạy chết khi bắt đầu đợt thứ at."""
        real = migrate.migrate

        def dying(target, args, paths, number, before):
            if number == at:
                raise KeyboardInterrupt
            return real(target, args, paths, number, before)

        with mock.patch.object(migrate, "migrate", dying), self.assertRaises(KeyboardInterrupt):
            self.migrate(group, *extra)

    def built(self, group="*", *extra):
        """Số gói phải nén trong một lượt chạy."""
        real, count = migrate.migrate, []

        def counting(*args):
            result = real(*args)
            count.append(result[1])
            return result

        with mock.patch.object(migrate, "migrate", counting):
            self.migrate(group, *extra)
        return count

    def test_stopped_run_continues(self):
        with mock.patch.object(migrate, "BATCH", 24):
            self.stop(3)
            self.assertEqual((self.pulls, self.refs()), ([], [migrate.WORK]))
            pushed = self.commits(migrate.WORK)
            self.assertEqual(len(pushed), 2)
            with self.assertRaisesRegex(SystemExit, "đang dở phạm vi"):
                self.migrate("Male/Helm")
            self.assertEqual(self.built(), [0, 0, 16])
            self.assertEqual((len(self.pulls), self.refs()), (1, ["migrate/atlas-3"]))
            self.assertEqual(self.commits("migrate/atlas-3")[1:], pushed)
        self.assertEqual(self.changed("godot", "migrate/atlas-3"), self.everything())
        self.assertIn("Chuyển 64 gói, 0 gói", self.texts[0])  # tính cả phần của lượt bị ngắt
        self.valid("migrate/atlas-3")

    def test_stopped_update_leaves_the_open_pull_alone(self):
        with mock.patch.object(migrate, "BATCH", 8):
            self.migrate("Male/Helm")
            tip = self.git("rev-parse", "migrate/atlas-1")
            self.stop(2)
            self.assertEqual(self.git("rev-parse", "migrate/atlas-1"), tip)
            self.migrate("*")
        self.assertEqual((len(self.pulls), self.refs()), (1, ["migrate/atlas-1"]))
        self.merge()
        self.valid()
        self.assertEqual(self.changed("godot~", "godot"), self.everything())

    def test_base_moves_while_stopped(self):
        """Lúc đang dở, nhánh gốc có hình mới ở một gói đã chuyển: lượt sau theo hình mới và vẫn đủ hai bản."""
        path = f"character/{SWORD}/FreeRun_3.zip"
        with mock.patch.object(migrate, "BATCH", 24):
            self.stop(3)
            self.commit({path: old_pack([[6 + f, 8, picture("lime", f), -6, -60] for f in range(2)])})
            want = self.art(path)
            self.assertEqual(self.built(), [1, 0, 16])
        self.merge()
        self.valid()
        self.assertEqual(self.art(path), want)

    def test_base_moves_after_the_last_batch(self):
        """Chết ngay trước khi tạo PR, rồi nhánh gốc đổi file khác: lượt sau không nén gì mà PR vẫn có đủ."""
        with mock.patch.object(migrate, "verify", side_effect=KeyboardInterrupt), self.assertRaises(KeyboardInterrupt):
            self.migrate("*")
        self.assertEqual(self.pulls, [])
        self.commit({"sound.txt": "moi"})
        self.assertEqual(self.built(), [0])
        self.merge()
        self.valid()
        self.assertEqual(self.read("sound.txt"), b"moi")

    def test_leftover_work_branch_is_ignored(self):
        """Chết giữa lúc tạo PR và lúc xóa nhánh tạm."""
        real = migrate.push
        with mock.patch.object(migrate, "push", lambda target, ref: None if ref.startswith(":") else real(target, ref)):
            self.migrate("Male/Helm")
        self.assertEqual(self.refs(), [migrate.WORK, "migrate/atlas-1"])
        self.migrate("Male/Weapon")
        self.assertEqual((len(self.pulls), self.refs()), (1, ["migrate/atlas-1"]))
        self.valid("migrate/atlas-1")

    def test_incomplete_branch_never_becomes_a_pull(self):
        def losing(target, paths):
            files = real(target, paths)
            name = "index/layers-FreeRun.astc4x4.json"
            table = json.loads(files[name])
            del table[HELM]["3"]
            return {**files, name: export.table_bytes(name, table)}

        real = migrate.index_files
        with mock.patch.object(migrate, "index_files", losing), self.assertRaisesRegex(SystemExit, "không trỏ tới gói đó"):
            self.migrate("Male/Helm")
        self.assertEqual((self.pulls, self.refs()), ([], [migrate.WORK]))
        self.migrate("Male/Helm")  # sửa xong thì chạy lại là đủ
        self.valid("migrate/atlas-2")

    def test_every_pack_is_converted_or_the_run_stops(self):
        """Unity có vài vũ khí với gói hướng 8 tới 15. Tên lạ hơn nữa thì dừng, không bỏ sót trong im lặng."""
        extra, name = f"character/{SWORD}/FreeRun_10.zip", "index/layers-FreeRun.json"
        table = json.loads(self.read(name))
        table[SWORD]["10"] = extra
        self.commit({extra: old_pack([[0, 8, picture("lime"), -6, -60]]), name: json.dumps(table, indent=1)})
        self.migrate("*")
        branch = "migrate/atlas-1"
        self.assertEqual(self.changed("godot", branch), self.everything() | {extra, "astc4x4/" + extra})
        self.assertEqual(json.loads(self.read("index/layers-FreeRun.astc4x4.json", branch))[SWORD]["10"], "astc4x4/" + extra)
        self.commit({f"character/{SWORD}/FreeRun.zip": b"la"})
        with self.assertRaisesRegex(SystemExit, "1 gói nhân vật có tên không nhận ra"):
            self.migrate("Male/Helm")

    def test_one_pull_grows_with_each_group(self):
        self.migrate("Male/Armor")
        self.migrate("Male/Helm")
        self.assertEqual((len(self.pulls), self.refs()), (1, ["migrate/atlas-1"]))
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
            with mock.patch.object(migrate, "BATCH", 8):
                # Bị ngắt thì lượt sau không nén lại đợt đã đẩy.
                self.stop(2, "Male/Helm", "--again")
                done = len(self.changed("godot", migrate.WORK))
                self.assertGreater(done, 0)
                self.assertEqual(self.built("Male/Helm", "--again"), [8 - done, 8])
        changed = self.changed("godot", self.pulls[0]["head"]["ref"])
        self.assertTrue(changed)
        self.assertLessEqual(changed, {p for p in self.packs(HELM, "FreeRun", "FreeWalk") if p.startswith("astc4x4/")})

    def test_one_broken_pack_stops_the_group(self):
        self.commit({f"character/{HELM}/FreeRun_4.zip": b"khong phai zip"})
        with self.assertRaisesRegex(SystemExit, "Không tạo PR"):
            self.migrate("Male/Helm")
        self.assertEqual((self.pulls, self.refs()), ([], []))
        manifest = json.loads((self.root / "out1/manifest-01.json").read_bytes())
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
