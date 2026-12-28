import hashlib
import io
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from zipfile import ZipFile

from PIL import Image

import godot_export as export
import texture_compress

ASTCENC = os.environ.get("ASTCENC") or texture_compress.install(Path(tempfile.gettempdir()) / f"astcenc-{texture_compress.PIN['version']}")

GROUPS = [{"path": "CharacterActionSet/Male/Armor/armor00", "layers": ["BODY", "LEFTHAND"]},
          {"path": "CharacterActionSet/Male/Weapon/kongshou", "layers": ["WEPLEFT"]}]
ROLES = ["BODY", "LEFTHAND", "WEPLEFT"]
INPUTS = ("model.yml", "rig.yml", "parts.json", "bundle-groups.json", "actions/FreeRun.action.yml", "actions/FreeRun.render.json")


def block(width, height, x, y, frame, part):
    return [frame, part, Image.new("RGBA", (width, height), "red"), x, y]


def old_pack(rows):
    """Gói định dạng cũ: các ô đều nhau, chưa có texture.json."""
    width, height = (max(r[2].size[i] for r in rows) + 2 for i in (0, 1))
    atlas, table = Image.new("RGBA", (width * len(rows), height)), []
    for i, (frame, part, image, dx, dy) in enumerate(rows):
        atlas.paste(image, (i * width + 1, 1))
        table.append([frame, part, i * width + 1, 1, *image.size, dx, dy])
    stream = io.BytesIO()
    atlas.save(stream, "PNG")
    return export.stored((("clip.png", stream.getvalue()), ("parts.json", json.dumps(table).encode())))


class ExportTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.model = self.root / "CharacterActionSet/Male/Armor/armor00/model.yml"
        (self.model.parent / "actions").mkdir(parents=True)
        for name in INPUTS:
            (self.model.parent / name).write_text(json.dumps(GROUPS) if name == "bundle-groups.json" else name)

    def archive(self):
        """Hai hàng layer, mỗi hướng hai frame, hình nằm ở cùng chỗ trong ô 320 × 240."""
        directions = "S SW W NW N NE E SE".split()
        sheet = Image.new("RGBA", (320 * 16, 240))
        for i in range(16):
            sheet.paste("blue", (320 * i + 150, 90, 320 * i + 170, 110))
        stream = io.BytesIO()
        sheet.save(stream, "PNG")
        cells = [{"direction": d, "local_frame": f, "client_frame": i * 2 + f, "rect": [320 * (i * 2 + f), 0, 320, 240],
                  "order": ROLES} for i, d in enumerate(directions) for f in range(2)]
        bundles = [{"path": f"{g['path']}/FreeRun_{i}.unity3d", "direction_id": i, "sprites": [
            {"name": f"{role}_{c['client_frame']:04d}", "sheet": f"sprites/{role}.png", "source_rect": c["rect"]}
            for role in g["layers"] for c in cells if c["direction"] == d]}
            for g in GROUPS for i, d in enumerate(directions)]
        meta = {"client_action": "FreeRun", "frames": [1, 2], "directions": directions, "cells": cells, "bundles": bundles,
                "cell_duration_ms": 100, "provenance": {"config_sha256": {
                    n: hashlib.sha256((self.model.parent / n).read_bytes()).hexdigest() for n in INPUTS}}}
        path = self.root / "armor00-FreeRun-8dir.zip"
        with ZipFile(path, "w") as package:
            package.writestr("manifest.json", json.dumps(meta))
            for role in ROLES:
                package.writestr(f"sprites/{role}.png", stream.getvalue())
        return path, meta

    def test_request(self):
        for name in ("JumpFly", "RideRun", "RideWalk"):
            (self.model.parent / f"actions/{name}.action.yml").write_text(name)
        asset = "CharacterActionSet/Male/Armor/armor00"
        every = ["FreeRun", "JumpFly", "RideRun", "RideWalk"]
        for text, names in ((asset, every), (asset + "/", every), (asset + "/actions", every), ("all", every),
                            (asset + "/actions/RideRun", ["RideRun"]),
                            (asset + "/actions/RideRun.action.yml", ["RideRun"]),
                            (f"{asset}/actions/Ride*, {asset}/actions/JumpFly", ["JumpFly", "RideRun", "RideWalk"])):
            with self.subTest(text):
                self.assertEqual(export.requested(text, self.root), (self.model, names, [asset]))
        for text in ("", "RideRun", asset + "/actions/Sai", "CharacterActionSet/Male/Armor/armor99", asset + "/../armor00"):
            with self.subTest(text), self.assertRaises(SystemExit):
                export.requested(text, self.root)

    def test_reuse_needs_identical_inputs(self):
        _, meta = self.archive()
        self.assertTrue(export.matches(meta, self.model))
        (self.model.parent / "rig.yml").write_text("đổi")
        self.assertFalse(export.matches(meta, self.model))

    def test_detached_hand(self):
        hand = block(4, 4, 0, 10, 0, 8)
        old, short = [block(4, 10, 0, 0, 0, 6), hand], [block(4, 5, 0, 0, 0, 6), hand]
        self.assertEqual(export.detached(old, old), (0, 0))
        self.assertEqual(export.detached(old, short), (1, 6))
        # Bản cũ cũng hở thì không tính là lỗi của animation mới.
        self.assertEqual(export.detached(short, short), (0, 0))

    def test_linked_asset_follows_its_source(self):
        asset, hands = "CharacterActionSet/Male/Armor/armor00", "CharacterActionSet/Male/Weapon/kongshou"
        link = self.root / hands / "asset.yml"
        link.parent.mkdir(parents=True)
        link.write_text(f"# ghi chú\nsource: {asset}\n")
        self.assertEqual(export.requested(hands, self.root), (self.model, ["FreeRun"], [hands]))
        self.assertEqual(export.requested(hands + "/actions/FreeRun", self.root), (self.model, ["FreeRun"], [hands]))
        self.assertEqual(export.requested(asset, self.root), (self.model, ["FreeRun"], [asset, hands]))
        for text in ("", f"source: {asset}/../armor00", "source: CharacterActionSet/Male/Armor/armor99", f"source: {asset}\nx: 1"):
            link.write_text(text)
            with self.subTest(text), self.assertRaises(SystemExit):
                export.requested(hands, self.root)
        link.unlink()
        other = self.root / "CharacterActionSet/Male/Helm/helm09/asset.yml"
        other.parent.mkdir(parents=True)
        other.write_text(f"source: {asset}\n")
        with self.assertRaisesRegex(SystemExit, "bundle-groups"):
            export.requested("CharacterActionSet/Male/Helm/helm09", self.root)
        other.write_text(f"source: {asset}\nlayers: WEPLEFT HEAD\n")
        with self.assertRaisesRegex(SystemExit, "bundle-groups"):
            export.requested("CharacterActionSet/Male/Helm/helm09", self.root)
        other.write_text(f"source: {asset}\nlayers: WEPLEFT\n")
        self.assertEqual(export.linked_group(other), (self.model, hands))

    def test_only_own_layers_reach_the_branch(self):
        repo = self.root / "repo"
        git = lambda *a: subprocess.run(["git", "-C", repo, "-c", "user.name=t", "-c", "user.email=t@example.invalid", *a],
                                        check=True, stdout=subprocess.PIPE, text=True).stdout
        subprocess.run(["git", "init", "-q", "-b", "godot", repo], check=True)
        git("config", "uploadpack.allowFilter", "true")
        git("config", "uploadpack.allowAnySHA1InWant", "true")
        hands = "character/Male/Weapon/kongshou"
        helm = "character/Male/Helm/helm00"
        (repo / hands).mkdir(parents=True)
        (repo / helm).mkdir(parents=True)
        for i in range(8):
            (repo / hands / f"FreeRun_{i}.zip").write_bytes(old_pack(
                [block(4, 4, -10, -10, i * 2 + f, 8) for f in range(2)]))
            (repo / helm / f"FreeRun_{i}.zip").write_bytes(old_pack(
                [block(4, 4, -2, -40, i * 2 + f, 0) for f in range(2)]))
        (repo / "index").mkdir()
        (repo / "index/layers-FreeRun.json").write_text(json.dumps({"Male/Weapon/kongshou": {"0": hands + "/FreeRun_0.zip"}}))
        git("add", "-A")
        git("commit", "-qm", "gốc")
        target = export.Target(self.root / "work.git", repo.as_uri(), "godot")
        target.fetch("godot")
        own, folder = ["CharacterActionSet/Male/Armor/armor00"], "character/Male/Armor/armor00"
        files, warnings, images = export.convert(target, self.model, own, [self.archive()[0]], ASTCENC)
        packs = {f"{folder}/FreeRun_{i}.zip" for i in range(8)}
        self.assertEqual(set(files), packs | {"astc4x4/" + p for p in packs} |
                         {"index/layers-FreeRun.json", "index/layers-FreeRun.astc4x4.json"})
        self.assertEqual(json.loads(files["index/layers-FreeRun.astc4x4.json"]),
                         {"Male/Armor/armor00": {str(i): f"astc4x4/{folder}/FreeRun_{i}.zip" for i in range(8)}})
        index = json.loads(files["index/layers-FreeRun.json"])
        self.assertEqual(index["Male/Armor/armor00"]["7"], f"{folder}/FreeRun_7.zip")
        self.assertIn("Male/Weapon/kongshou", index)
        self.assertEqual(([r[:2] + r[3:] for r in export.decode(files[f"{folder}/FreeRun_1.zip"])]),
                         [[2, 5, -10, -10], [2, 6, -10, -10], [3, 5, -10, -10], [3, 6, -10, -10]])
        self.assertEqual((warnings, list(images)), ({}, ["FreeRun"]))
        commit = target.commit(files, "mới")
        target.git("push", "-q", "origin", commit + ":refs/heads/sketch/thu")
        self.assertEqual(len(git("diff", "--name-only", "godot", "sketch/thu").split()), 18)
        target.fetch("sketch/thu")
        again = export.convert(target, self.model, own, [self.root / "armor00-FreeRun-8dir.zip"], ASTCENC)
        self.assertIsNone(target.commit(again[0], "không đổi"))
        self.assertEqual(again[2], {})
        both = export.convert(target, self.model, [*own, "CharacterActionSet/Male/Weapon/kongshou"],
                              [self.root / "armor00-FreeRun-8dir.zip"], ASTCENC)
        self.assertEqual({path.rsplit("/", 1)[0] for path in both[0]},
                         {folder, hands, "astc4x4/" + folder, "astc4x4/" + hands, "index"})
        # Vũ khí có ở nhánh đích mà thiếu action này thì action đó không thuộc về nó.
        sword = "CharacterActionSet/Male/Weapon/anqi"
        (self.root / sword).mkdir(parents=True)
        (self.root / sword / "asset.yml").write_text(f"source: {own[0]}\nlayers: WEPLEFT\n")
        for pack, exported in (("SitDown", set()), ("FreeRun", {"character/Male/Weapon/anqi", "astc4x4/character/Male/Weapon/anqi"})):
            target.tree[f"character/Male/Weapon/anqi/{pack}_0.zip"] = target.tree[hands + "/FreeRun_0.zip"]
            result = export.convert(target, self.model, [sword], [self.root / "armor00-FreeRun-8dir.zip"], ASTCENC)[0]
            self.assertEqual({path.rsplit("/", 1)[0] for path in result} - {"index"}, exported)


if __name__ == "__main__":
    unittest.main()
