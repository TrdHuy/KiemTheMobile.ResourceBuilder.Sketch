"""Lớp vắng khai báo trong parts.json phải thành sheet trong suốt, lớp vắng ngoài ý muốn phải báo lỗi."""
import json
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

from PIL import Image

from godot_export import PART, rows_of
from recipe_build import pack_sheets

DIRECTIONS = "S SW W NW N NE E SE".split()
GROUPS = [{"path": "CharacterActionSet/Male/Armor/armor00", "layers": ["BODY"]},
          {"path": "CharacterActionSet/Male/Helm/helm00", "layers": ["HEAD", "HAIR"]}]


class AbsentLayerTests(unittest.TestCase):
    def build(self, root, absent):
        frames = []
        for i, direction in enumerate(DIRECTIONS):
            folder = root / "parts" / direction / "000"
            folder.mkdir(parents=True)
            for role in ("BODY", "HEAD"):
                Image.new("RGBA", (320, 320), (200, 100, 50, 255)).save(folder / (role + ".png"))
            frames.append(dict(direction=direction, pose=0, frame_id=i, blender_frame=1, order=["BODY", "HEAD"]))
        (root / "review").mkdir()
        (root / "review/qa.json").write_text(json.dumps([dict(direction=d, pose=0) for d in DIRECTIONS]))
        manifest = dict(client_action="FreeFightStand", duration_ms=[100], frames=frames, absent=absent, loop=True,
                        part_faces={"BODY": 1, "HEAD": 1}, canvas=[320, 320], pivot=[160, 180], style="A3")
        pack_sheets(root, "armor00", "Male", manifest, GROUPS, {}, root / "out")
        return next((root / "out").glob("*.zip"))

    def test_declared_layer_reaches_the_client_as_a_transparent_point(self):
        with tempfile.TemporaryDirectory() as tmp, ZipFile(self.build(Path(tmp), ["HAIR", "MANTLE"])) as package:
            meta = json.loads(package.read("manifest.json"))
            helm = [b for b in meta["bundles"] if "/Helm/" in b["path"]]
            self.assertEqual(len(helm), 8)
            for bundle in helm:
                rows = {row[1]: row[2] for row in rows_of(package, bundle, {})}
                self.assertEqual(set(rows), {PART["HEAD"], PART["HAIR"]})
                self.assertEqual(rows[PART["HAIR"]].size, (1, 1))
                self.assertIsNone(rows[PART["HAIR"]].getbbox())

    def test_undeclared_missing_layer_is_rejected(self):
        with tempfile.TemporaryDirectory() as tmp, self.assertRaises(ValueError):
            self.build(Path(tmp), ["MANTLE"])


if __name__ == "__main__":
    unittest.main()
