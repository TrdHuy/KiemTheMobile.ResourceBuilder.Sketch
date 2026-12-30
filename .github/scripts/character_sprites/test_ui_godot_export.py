import io
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from unittest import mock
from zipfile import ZipFile

from PIL import Image

import godot_export
import ui_godot_export as ui

REAL = Path(__file__).resolve().parents[3] / "UI"
README = "# Gói\n\n| Thư mục | Nội dung | Unity |\n|---|---|---|\n| `sound/` | Nhạc | |\n| `base/` | Gói chính | |\n"
REPO = "o/r"


class UiExportTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.style, self.repo, self.calls, self.pulls = self.root / "UI/Moi", self.root / "repo", [], []
        self.source = self.style / "asset"
        shutil.copytree(REAL / "ThuyMac/asset/font", self.source / "font")
        (self.style / "cau-hinh").mkdir()
        (self.root / "UI/quy-uoc").mkdir()
        self.items = {"chung": {"nut": {"lat": [4, 4, 4, 4], "quang": [1, 1, 1, 1]}, "nen": {}}, "hud": {"o": {}, "vien": {}}}
        for group, items in self.items.items():
            (self.source / group / "mon").mkdir(parents=True)
            for name in items:
                self.draw(group, name, "red")
        self.write()
        self.git("init", "-q", "-b", "godot", self.repo, plain=True)
        for key in ("allowFilter", "allowAnySHA1InWant"):
            self.git("config", "uploadpack." + key, "true")
        for path, text in (("README.md", README), ("base/catalog.json", "{}"), ("index/units.json", "{}")):
            (self.repo / path).parent.mkdir(exist_ok=True)
            (self.repo / path).write_text(text)
        self.git("add", "-A")
        self.git("commit", "-qm", "gốc")

    def git(self, *args, plain=False):
        where = [] if plain else ["-C", self.repo, "-c", "user.name=t", "-c", "user.email=t@example.invalid"]
        return subprocess.run(["git", *where, *args], check=True, stdout=subprocess.PIPE, text=True).stdout

    def draw(self, group, name, color):
        """nen là ảnh không alpha, món khác có viền trong suốt còn mang màu."""
        image = Image.new("RGB" if name == "nen" else "RGBA", (20, 16), color)
        if name != "nen":
            image.paste((9, 8, 7, 0), (0, 0, 20, 2))
        image.save(self.source / group / "mon" / f"{name}.png")

    def write(self):
        """Ghi ui.json cùng quy ước và cấu hình mà kiem.py đối chiếu."""
        for group, items in self.items.items():
            rows = {n: {"tam": "t", "rong": 20, "cao": 16, **row} for n, row in items.items()}
            (self.source / group / "ui.json").write_text(json.dumps({"schema": "s", "nhom": group, "mon": rows, "man": {}}))
        config = json.loads((REAL / "ThuyMac/cau-hinh/bo.json").read_bytes())
        for path, data in {
                "Moi/cau-hinh/bo.json": {**config, "nhom": list(self.items)},
                "Moi/cau-hinh/lap.json": {"co": [], "lat": {"nut": [.2, .25, .2, .25]}, "quang": ["nut"]},
                "quy-uoc/mon.json": {"nhom": {group: list(items) for group, items in self.items.items()},
                                     "nen_dac": ["chung/nen"], "long_trong": [], "dia_tron": []},
                "quy-uoc/man.json": {"ten": {"1": "Màn"}, "cum": {}, "mon": [["1", ["chung/*"]]]}}.items():
            (self.root / "UI" / path).write_text(json.dumps(data))

    def gh(self, path, *args, body=None):
        self.calls.append((path, body))
        if path.startswith(f"repos/{REPO}/pulls?"):
            return json.dumps(self.pulls).encode()
        if path == "graphql":
            self.pulls[0]["draft"] = False
        elif path == f"repos/{REPO}/pulls":
            self.pulls.append({"number": 1, "node_id": "n", "html_url": "u", "draft": body["draft"],
                               "head": {"ref": body["head"], "repo": {"full_name": REPO}}})
        return json.dumps(self.pulls[0] if "/pulls" in path else {"id": 1}).encode()

    def export(self, *flags, run="1"):
        self.calls = []
        with mock.patch.object(ui, "gh", self.gh), mock.patch.object(godot_export, "gh", self.gh), \
                mock.patch.object(ui, "attachment", lambda name, data: "https://anh/" + name):
            ui.main(["--source", str(self.style), "--repo", REPO, "--url", self.repo.as_uri(), "--sha", "a" * 40,
                     "--origin", "https://ci", "--run", run, "--work", str(self.root / f"work{run}.git"), *flags])
        return next((body["body"] for path, body in reversed(self.calls) if body and "body" in body), None)

    def changed(self, old, new="sketch/ui-1"):
        return self.git("diff", "--name-only", old, new).split()

    def test_draft_then_master(self):
        text = self.export("--draft")
        self.assertEqual(set(self.changed("godot")),
                         {"README.md", "index/ui.json", "ui/chung.zip", "ui/hud.zip", "ui/font.zip"})
        self.assertEqual(json.loads(self.git("show", "sketch/ui-1:index/ui.json")),
                         {"schema": 1, "packs": {"chung": "ui/chung.zip", "hud": "ui/hud.zip"}, "font": "ui/font.zip"})
        self.assertEqual(self.git("show", "sketch/ui-1:README.md").replace(ui.README_ROW, "", 1), README)
        self.assertTrue(self.pulls[0]["draft"])
        self.assertIn("| `hud` | Nhóm mới | 2 |", text)
        self.assertIn("https://anh/hud.png", text)
        first = self.git("rev-parse", "sketch/ui-1")
        # Không đổi hình: không có commit, PR nháp thành sẵn sàng duyệt.
        self.assertNotIn("PR chưa merge", self.export(run="2"))
        self.assertEqual(self.git("rev-parse", "sketch/ui-1"), first)
        self.assertFalse(self.pulls[0]["draft"])
        # Đổi một hình chỉ đổi gói của nhóm đó. Lượt thử không ghi đè PR đang chờ duyệt.
        self.draw("hud", "o", "blue")
        with self.assertRaises(SystemExit) as stop:
            self.export("--draft", run="3")
        self.assertEqual((stop.exception.code, self.git("rev-parse", "sketch/ui-1")), (0, first))
        self.export(run="4")
        self.assertEqual(self.changed(first.strip()), ["ui/hud.zip"])

    def test_removed_item_and_group(self):
        self.export()
        self.git("merge", "-q", "sketch/ui-1")
        self.pulls.clear()
        self.export(run="2")
        self.assertEqual(self.pulls, [])
        del self.items["hud"]["vien"]
        (self.source / "hud/mon/vien.png").unlink()
        self.write()
        text = self.export(run="3")
        self.assertIn("Bỏ: `vien`", text)
        # Gói không đổi chỉ được nêu tên, không có dòng bảng hay ảnh.
        self.assertIn("Gói không đổi: `chung`, `font`.", text)
        self.assertNotIn("https://anh/", text)
        self.assertEqual(self.changed("godot", "sketch/ui-3"), ["ui/hud.zip"])
        del self.items["hud"]
        shutil.rmtree(self.source / "hud")
        self.write()
        self.assertIn("Bỏ cả gói", self.export(run="4"))
        self.assertEqual(self.git("diff", "--name-status", "godot", "sketch/ui-3").split(),
                         ["M", "index/ui.json", "D", "ui/hud.zip"])

    def test_pack_keeps_pixels(self):
        packs = ui.build(self.style)
        shutil.copytree(self.source / "hud", self.source / "icon")  # icon ứng dụng không vào gói
        self.items["hud"]["nhan_vat_nam"] = {}  # tranh tĩnh cũng không vào gói
        self.draw("hud", "nhan_vat_nam", "red")
        self.write()
        self.assertEqual(packs, ui.build(self.style))
        with ZipFile(io.BytesIO(packs["chung"])) as package:
            self.assertEqual(json.loads(package.read("ui.json"))["mon"],
                             {"nut": {"rong": 20, "cao": 16, "lat": [4, 4, 4, 4], "quang": [1, 1, 1, 1]},
                              "nen": {"rong": 20, "cao": 16}})
            with Image.open(io.BytesIO(package.read("nut.webp"))) as image:
                self.assertEqual(image.tobytes(), Image.open(self.source / "chung/mon/nut.png").tobytes())

    def test_extra_files(self):
        """Tệp cạnh ui.json vào gói nguyên từng byte, đổi riêng nó thì chỉ gói đó đổi."""
        extra = {"a.json": b"{}", "a.png": b"khong phai anh", "a.luoi": bytes(range(256))}
        for name, data in extra.items():
            (self.source / "hud" / name).write_bytes(data)
        text = self.export()
        self.assertIn("| `hud` | Nhóm mới | 5 |", text)
        with ZipFile(io.BytesIO(ui.build(self.style)["hud"])) as package:
            self.assertEqual({n: package.read(n) for n in extra}, extra)
        first = self.git("rev-parse", "sketch/ui-1").strip()
        (self.source / "hud/a.luoi").write_bytes(b"moi")
        self.export(run="2")
        self.assertEqual(self.changed(first), ["ui/hud.zip"])
        self.git("merge", "-q", first)
        self.pulls.clear()
        text = self.export(run="3")
        self.assertIn("| `hud` | Đổi: `a.luoi` |", text)
        self.assertNotIn("https://anh/", text)
        (self.source / "hud/b.webp").write_bytes(b"")
        with self.assertRaisesRegex(SystemExit, "b.webp"):
            self.export(run="4")

    def test_raised(self):
        """Khối nổi chỉ có trong gói, theo mức ở khoi.json. Hình trong asset/ không đổi."""
        flat = ui.build(self.style)
        files = {p: p.read_bytes() for p in self.source.rglob("*") if p.is_file()}
        config = json.loads((REAL / "ThuyMac/cau-hinh/khoi.json").read_bytes())
        config["mon"] = {"nut": ["chung/nut"]}

        def pack(level):
            (self.style / "cau-hinh/khoi.json").write_text(json.dumps({**config, "dung": level}))
            return ui.build(ui.raised(self.style, self.root / f"khoi-{level}"))
        self.assertEqual(pack(""), flat)
        strong = pack("dam")
        self.assertEqual({g for g in flat if strong[g] != flat[g]}, {"chung"})
        self.assertNotEqual(strong, pack("nhe"))
        left, top, right, bottom = config["loai"]["nut"]["le"]
        with ZipFile(io.BytesIO(strong["chung"])) as package:
            self.assertEqual(json.loads(package.read("ui.json"))["mon"]["nut"],
                             {"rong": 20 + left + right, "cao": 16 + top + bottom, "lat": [4 + left, 4 + top, 4 + right, 4 + bottom],
                              "quang": [1 + left, 1 + top, 1 + right, 1 + bottom]})
        with self.assertRaisesRegex(SystemExit, "không có mức"):
            pack("sai")
        self.assertEqual({p: p.read_bytes() for p in self.source.rglob("*") if p.is_file()}, files)

    def test_sounds(self):
        """Âm vào gói riêng nguyên từng byte, kèm bảng cho client. File hỏng thì dừng."""
        shutil.copytree(REAL / "ThuyMac/asset/am", self.source / "am")
        shutil.copy(REAL / "quy-uoc/am.json", self.root / "UI/quy-uoc")
        text = self.export()
        self.assertEqual(json.loads(self.git("show", "sketch/ui-1:index/ui.json"))["packs"]["am"], "ui/am.zip")
        self.assertIn("| `am` | Nhóm mới |", text)
        with ZipFile(io.BytesIO(ui.build(self.style)["am"])) as package:
            real = {p.name: p.read_bytes() for p in (self.source / "am").iterdir() if p.name != "manifest.json"}
            self.assertEqual({n: package.read(n) for n in package.namelist()}, real)
        (self.source / "am/jade_click_1.wav").write_bytes(real["paper_touch_1.wav"])
        with self.assertRaisesRegex(SystemExit, "kiem_am.py"):
            self.export(run="2")

    def test_bad_input_stops(self):
        self.items["chung"]["nut"]["lat"] = [12, 4, 12, 4]
        self.write()
        with self.assertRaisesRegex(SystemExit, "kiem.py"):
            self.export()
        self.assertEqual(self.calls, [])
        self.items["chung"]["nut"]["lat"] = [4, 4, 4, 4]
        self.write()
        (self.source / "font/ChiTangBong-Title.ttf").write_bytes(b"hong")
        with self.assertRaisesRegex(SystemExit, "kiem_font.py"):
            self.export()
        self.assertEqual((self.calls, self.git("branch", "--format=%(refname:short)").split()), ([], ["godot"]))


if __name__ == "__main__":
    unittest.main()
