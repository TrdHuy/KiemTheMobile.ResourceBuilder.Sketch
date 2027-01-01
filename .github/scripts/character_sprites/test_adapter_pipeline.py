"""Kiểm tra tách cấu hình, ZIP từng loại và ghép theo thứ tự Client."""
from pathlib import Path
import hashlib
import io
import json
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

from PIL import Image

from godot_export import collect, matches
from matrix_plan import check_artifacts, matrix_plan, with_models, PINS
from select_actions import pilot, select
from recipe_build import pack_sheets
from variants import ADAPTER_REVISION, adapter_files, config_key, variant
from compare_preview import save_comparison


class AdapterTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)
        self.asset = self.folder / "armor00"
        self.model = self.asset / "model.yml"
        self.shared = self.asset / "legacy-adapter.yml"
        self.pose = self.asset / "actions/FreeRun.legacy-adapter.yml"
        self.pose.parent.mkdir(parents=True)
        self.paths = ["model.yml", "rig.yml", "parts.json", "bundle-groups.json",
                      "actions/FreeRun.action.yml", "actions/FreeRun.render.json"]
        for name in [*self.paths, "actions/JumpFly.action.yml"]:
            (self.asset / name).write_text(name)
        self.model.write_text("rebuild: {tools_commit: " + next(iter(PINS)) + "}")
        self.shared.write_text("version: 3")
        self.pose.write_text("version: 3")

    def meta(self, kind):
        files = [self.asset / name for name in self.paths]
        source = {}
        if kind == "legacy":
            files.extend(adapter_files(self.model, "FreeRun"))
            source.update(variant=kind, adapter_revision=ADAPTER_REVISION)
        source["config_sha256"] = {
            p.relative_to(self.asset).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest() for p in files
        }
        return dict(asset_id="armor00", client_action="FreeRun", frames=[1], directions=["S"], cells=[1],
                    provenance=source)

    def test_select_and_plan(self):
        self.assertEqual(select(self.model, {self.pose}), ["FreeRun"])
        self.assertEqual(select(self.model, {self.shared}), ["FreeRun", "JumpFly"])
        self.assertEqual(pilot("[sprite-build] [pilot:FreeRun] Armor"), ["FreeRun"])
        self.assertEqual(pilot("[pilot:FreeRun,armor01.JumpFly]"), ["FreeRun", "armor01.JumpFly"])
        self.assertEqual(pilot("[sprite-build] Armor"), [])
        for title in ("[pilot:../]", "[pilot:]", "[pilot:FreeRun,]", "[pilot:FreeRun, JumpFly]"):
            with self.subTest(title=title), self.assertRaises(ValueError):
                pilot(title)
        for mode, expected in (("a3", []), ("legacy", ["FreeRun"]), ("auto", ["FreeRun"])):
            self.assertEqual(with_models(matrix_plan(["FreeRun"]), self.folder, mode)["adapted"], expected)

    def test_model_inherits_adapter(self):
        model = self.folder / "armor01/model.yml"
        (model.parent / "actions").mkdir(parents=True)
        for name in [*self.paths, "actions/JumpFly.action.yml"]:
            (model.parent / name).write_text(name)
        own = model.with_name("legacy-adapter.yml")
        own.write_text("version: 3\nbase: armor00  # dùng lại dáng\n")
        with self.assertRaisesRegex(ValueError, "armor01 thiếu actions/FreeRun"):
            adapter_files(model, "FreeRun")
        link = model.parent / "actions/FreeRun.legacy-adapter.yml"
        link.write_text("version: 3\naction: FreeRun\nsource: ../../armor00/actions/FreeRun.legacy-adapter.yml\n")
        self.assertEqual(adapter_files(model, "FreeRun"), [own, self.shared, link, self.pose])
        jump = link.with_name("JumpFly.legacy-adapter.yml")
        jump.write_text(link.read_text().replace("FreeRun", "JumpFly"))
        with self.assertRaisesRegex(ValueError, "không có ở armor00"):
            adapter_files(model, "JumpFly")
        # Tệp riêng dùng thẳng, không kéo theo tệp của model gốc.
        jump.write_text("version: 3\naction: JumpFly\nfk: {}\n")
        self.assertEqual(adapter_files(model, "JumpFly"), [own, self.shared, jump])
        self.assertEqual(select(model, {self.pose.with_name(jump.name)}), [])
        self.assertEqual(select(model, {link}), ["FreeRun"])
        self.assertEqual(variant(model, "FreeRun"), "legacy")
        # Sửa adapter gốc thì model kế thừa cũng phải dựng lại.
        self.assertEqual(select(model, {self.pose}), ["FreeRun"])
        self.assertEqual(select(model, {self.shared}), ["FreeRun", "JumpFly"])
        files = [*(model.parent / name for name in self.paths), *adapter_files(model, "FreeRun")]
        meta = dict(asset_id="armor01", client_action="FreeRun", provenance=dict(
            variant="legacy", adapter_revision=ADAPTER_REVISION,
            config_sha256={config_key(p, model): hashlib.sha256(p.read_bytes()).hexdigest() for p in files}))
        self.assertIn("../armor00/actions/FreeRun.legacy-adapter.yml", meta["provenance"]["config_sha256"])
        self.assertTrue(matches(meta, model))
        self.pose.write_text("version: 3\naction: FreeRun")
        self.assertFalse(matches(meta, model))
        own.write_text("base: armor09")
        with self.assertRaisesRegex(ValueError, "Thiếu"):
            adapter_files(model, "FreeRun")

    def test_split_jobs(self):
        (self.asset / "legacy-adapter.yml").unlink()
        self.pose.unlink()
        jobs = with_models(matrix_plan(["FreeRun"]), self.folder)["matrix"]["include"]
        self.assertEqual([(j["part"], j["adapted"], j["timeout"]) for j in jobs], [("a3", False, 90)])
        self.shared.write_text("version: 3")
        jobs = with_models(matrix_plan(["FreeRun"], workers=2), self.folder)["matrix"]["include"]
        self.assertEqual([(j["id"], j["actions"], j["part"], j["adapted"], j["timeout"], j["workers"]) for j in jobs],
                         [("FreeRun", "FreeRun", "a3", False, 90, "2"), ("FreeRun", "FreeRun", "legacy", True, 90, "2")])
        self.assertEqual(jobs[0].keys(), jobs[1].keys())
        plan = with_models(matrix_plan(["FreeRun"], benchmark=True), self.folder)
        self.assertEqual({j["part"] for j in plan["matrix"]["include"]}, {"a3"})

    def test_split_keeps_github_limit(self):
        for count, total, part in ((128, 256, {"a3", "legacy"}), (129, 129, {"both"})):
            with self.subTest(count=count):
                jobs = with_models(matrix_plan([f"A{i}" for i in range(count)]), self.folder)["matrix"]["include"]
                self.assertEqual((len(jobs), {j["part"] for j in jobs}), (total, part))

    def test_adapter_only_skips_a3(self):
        import recipe_build as rb
        with patch.object(rb, "variant", return_value="a3"), self.assertRaisesRegex(ValueError, "render riêng"):
            rb.check_adapter_only(self.model, "FreeRun", "auto", True)
        self.assertTrue(rb.check_adapter_only(self.model, "FreeRun", "auto", True))

    def test_no_cross_variant_reuse(self):
        a3, legacy = self.meta("a3"), self.meta("legacy")
        self.assertTrue(matches(a3, self.model, "a3"))
        self.assertTrue(matches(legacy, self.model))
        self.assertFalse(matches(a3, self.model))
        self.assertFalse(matches(legacy, self.model, "a3"))
        legacy["provenance"]["adapter_revision"] = "old"
        self.assertFalse(matches(legacy, self.model))

    def test_change_add_remove(self):
        a3 = self.meta("a3")
        for file in (self.pose, self.shared):
            before = self.meta("legacy")
            file.write_text("changed")
            self.assertFalse(matches(before, self.model))
            self.assertTrue(matches(a3, self.model, "a3"))
        before = self.meta("legacy")
        self.pose.unlink()
        self.assertFalse(matches(before, self.model))
        before = self.meta("legacy")
        self.pose.write_text("added")
        self.assertFalse(matches(before, self.model))
        self.shared.unlink()
        with self.assertRaises(ValueError):
            variant(self.model, "FreeRun")
        self.pose.unlink()
        self.assertTrue(matches(a3, self.model))
        with self.assertRaises(ValueError):
            variant(self.model, "FreeRun", "legacy")

    def test_collect_and_forced_rebuild(self):
        root = self.folder / "FreeRun"
        root.mkdir()
        path = root / "armor00-FreeRun-8dir.zip"
        with ZipFile(path, "w") as z:
            z.writestr("manifest.json", json.dumps(self.meta("legacy")))
        self.assertFalse(check_artifacts(self.folder, ["FreeRun"], "legacy")["invalid"])
        self.assertTrue(check_artifacts(self.folder, ["FreeRun"])["invalid"])
        outer = io.BytesIO()
        with ZipFile(outer, "w") as z:
            z.write(path, "FreeRun/" + path.name)
        listing = json.dumps({"artifacts": [dict(
            id=12, name="armor00-sprites-legacy-FreeRun", expired=False, created_at="now",
            workflow_run=dict(id=5, head_repository_id=1, repository_id=1))]})
        with patch("godot_export.gh", side_effect=[listing, listing, outer.getvalue()]) as api:
            self.assertEqual(collect("r", self.model, ["FreeRun"], self.folder, run_id="6"), ["FreeRun"])
            self.assertEqual(collect("r", self.model, ["FreeRun"], self.folder, run_id="5"), [])
            self.assertIn("name=armor00-sprites-legacy-FreeRun", api.call_args_list[0].args[0])
        self.assertEqual((self.folder / path.name).read_bytes(), path.read_bytes())

    def test_four_columns_and_timing(self):
        dirs = "S SW W NW N NE E SE".split()
        cells = [dict(direction=d, local_frame=i, rect=[0, 0, 8, 8]) for d in dirs for i in range(2)]
        meta = dict(asset_id="armor00", client_action="FreeRun", frames=[1, 2], directions=dirs,
                    cells=cells, canvas=[8, 8], cell_duration_ms=100)
        tile = lambda color: Image.new("RGBA", (8, 8), color)
        legacy, mixed = [[{d: tile(color) for d in dirs} for _ in range(2)] for color in ("red", "blue")]
        dest = self.folder / "check.gif"
        save_comparison(dest, meta, legacy, tile("green"), (0, 0), tile("yellow"), mixed)
        with Image.open(dest) as im:
            self.assertEqual(im.n_frames, 2)
            self.assertEqual(im.info["duration"], 100)
            pixels = {rgb for _, rgb in im.convert("RGB").getcolors()}
            for color in ("red", "green", "yellow", "blue"):
                self.assertIn(tile(color).getpixel((0, 0))[:3], pixels)

    def test_adapter_sheet_shows_whole_render_after_neck_rebuild(self):
        dirs = ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]
        rows = [dict(direction=d, pose=0, frame_id=i, blender_frame=1, order=["BODY"]) for i, d in enumerate(dirs)]
        manifest = dict(duration_ms=[100], frames=rows, part_faces={"BODY": 1}, canvas=[8, 8], pivot=[4, 4],
                        client_action="FreeRun", loop=True, style={})
        for provenance, color in (({}, "red"), ({"qa_scope": "before_neck"}, "green")):
            render = self.folder / color
            for row in rows:
                part, whole = render / f"parts/{row['direction']}/000/BODY.png", render / f"full/{row['direction']}/000.png"
                for path, fill in ((part, "red"), (whole, "green")):
                    path.parent.mkdir(parents=True, exist_ok=True)
                    Image.new("RGBA", (8, 8), fill).save(path)
            (render / "review").mkdir()
            (render / "review/qa.json").write_text(json.dumps([dict(direction=d, pose=0) for d in dirs]))
            with self.subTest(color=color), patch("recipe_build.write_package"):
                pack_sheets(render, "armor01", 0, manifest, [{"layers": ["BODY"]}], provenance, self.folder)
                for name, want in (("combined", color), ("BODY", "red")):
                    with Image.open(render / f"sheets/{name}.png") as sheet:
                        self.assertEqual(sheet.getpixel((0, 0)), Image.new("RGBA", (1, 1), want).getpixel((0, 0)))
