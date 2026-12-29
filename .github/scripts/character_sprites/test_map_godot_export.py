import io
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest import mock
from zipfile import ZipFile

from PIL import Image

import godot_export
import map_godot_export as terrain

README = "# Gói\n\n| Thư mục | Nội dung | Unity |\n|---|---|---|\n| `map/x` | Lưới | |\n| `sound/` | Nhạc | |\n| `base/` | Gói chính | |\n"
REPO = "o/r"
SIZE = 2100, 2080
SIDE = 128


class MapExportTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.map, self.repo, self.calls, self.pulls = self.root / "Terrain/Lang", self.root / "repo", [], []
        for name in ("nguon/tranh", "lay", "hieu-ung", "server"):
            (self.map / name).mkdir(parents=True)
        (self.map / "map.json").write_text(json.dumps({"map_id": 5, "goi": "lang", "ten": "Làng", "xuat": SIZE}))
        whole = Image.new("RGB", SIZE, "green")
        whole.paste("red", (0, 0, 2100, 40))  # mép trên
        whole.paste("blue", (0, 2040, 40, 2080))  # góc dưới bên trái
        for x in range(2):
            for y in range(2):
                whole.crop((x * 2048, y * 2048, min(2100, x * 2048 + 2048), min(2080, y * 2048 + 2048))).save(
                    self.map / f"nguon/tranh/{x}-{y}.webp", lossless=True)
        cover = Image.new("RGBA", SIZE)
        cover.paste((255, 255, 0, 255), (100, 1000, 200, 1100))
        cover.save(self.map / "lay/nen-tach.webp", lossless=True)
        Image.new("RGBA", (20, 30), (9, 9, 9, 99)).save(self.map / "lay/c1.webp", lossless=True)
        self.write("lay/lay.json", [{"f": "c1", "x": 100, "y": 1000, "w": 20, "h": 30, "cx": 110, "cy": 1030, "loai": "cay"}])
        self.write("hieu-ung/effects.json", {"ban": 1, "ti_le": 4, "huong": [2, 1, 32], "khoi": []})
        Image.new("RGB", (525, 520)).save(self.map / "hieu-ung/mask.webp")
        (self.map / "hieu-ung/huong.bin").write_bytes(bytes(8))
        self.cells()
        (self.map / "server/Obs.xml").write_text('<Obs OriginGridSizeXNum="104" OriginGridSizeYNum="103" MapWidth="2100" MapHeight="2100" />')
        self.server(X=210, Y=430)
        self.git("init", "-q", "-b", "godot", self.repo, plain=True)
        for key in ("allowFilter", "allowAnySHA1InWant"):
            self.git("config", "uploadpack." + key, "true")
        for path, text in (("README.md", README), ("base/catalog.json", "{}"), ("index/map/5.json", '{"map":5}')):
            (self.repo / path).parent.mkdir(exist_ok=True, parents=True)
            (self.repo / path).write_text(text)
        self.git("add", "-A")
        self.git("commit", "-qm", "gốc")

    def git(self, *args, plain=False):
        where = [] if plain else ["-C", self.repo, "-c", "user.name=t", "-c", "user.email=t@example.invalid"]
        return subprocess.run(["git", *where, *args], check=True, stdout=subprocess.PIPE, text=True).stdout

    def write(self, path, value):
        (self.map / path).write_text(json.dumps(value))

    def cells(self, wall=()):
        land = bytearray(SIDE * SIDE)
        for x in range(5, 100):
            for y in range(5, 100):
                land[x * SIDE + y] = (x, y) not in wall
        (self.map / "server/Obs.txt").write_bytes(land)
        (self.map / "server/Blur.txt").write_bytes(bytes(2 * v for v in land))

    def server(self, **place):
        npc = {"Code": 7, "Name": "Xa Phu", "MinimapName": "", "VisibleOnMinimap": 1, **place}
        attrs = " ".join(f'{k}="{v}"' for k, v in npc.items())
        (self.map / "server/npcs.xml").write_text(f'<Map><NPCs><NPC {attrs} /><NPC Code="8" Name="Ẩn" VisibleOnMinimap="0" X="0" Y="0" /></NPCs></Map>')
        (self.map / "server/teleports.xml").write_text(
            '<Map><Teleports><Teleport Code="2" Tip="Thành" Key="3" To="27" ToX="1" ToY="2" X="1000" Y="600" Radius="100" /></Teleports></Map>')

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
        with mock.patch.object(terrain, "gh", self.gh), mock.patch.object(godot_export, "gh", self.gh), \
                mock.patch.object(terrain, "attachment", lambda name, data: "https://anh/" + name):
            terrain.main(["--source", str(self.root / "Terrain"), "--repo", REPO, "--url", self.repo.as_uri(), "--sha", "a" * 40,
                          "--origin", "https://ci", "--run", run, "--work", str(self.root / f"work{run}.git"), *flags])
        return next((body["body"] for path, body in reversed(self.calls) if body and "body" in body), None)

    def test_draft_then_master(self):
        text = self.export("--draft")
        # Map đang chạy trong game (index/map/5.json) không bị đụng tới.
        self.assertEqual(set(self.git("diff", "--name-only", "godot", "sketch/map-1").split()),
                         {"README.md", "index/terrain.json", *(f"map/lang/{n}.zip" for n in ("grid-5", "images", "preview", "layers"))})
        self.assertEqual(json.loads(self.git("show", "sketch/map-1:index/terrain.json"))["maps"]["5"],
                         {"name": "Làng", "width": 2100, "height": 2080, "part": 2048, "columns": 2, "rows": 2, "side": SIDE,
                          "bounds": [2100, 2100, 104, 103], "grid": "map/lang/grid-5.zip", "images": "map/lang/images.zip",
                          "preview": "map/lang/preview.zip", "layers": "map/lang/layers.zip"})
        self.assertEqual(self.git("show", "sketch/map-1:README.md").replace(terrain.README_ROW, "", 1), README)
        self.assertIn("1 NPC, 1 cổng, 1 vật lay", text)
        self.assertIn("https://anh/map-5.png", text)
        self.assertTrue(self.pulls[0]["draft"])
        first = self.git("rev-parse", "sketch/map-1")
        # Không đổi gì: không có commit, PR nháp thành sẵn sàng duyệt.
        self.assertNotIn("PR chưa merge", self.export(run="2"))
        self.assertEqual((self.git("rev-parse", "sketch/map-1"), self.pulls[0]["draft"]), (first, False))
        # Lượt thử không ghi đè PR đang chờ duyệt. Dời một NPC chỉ đổi gói lưới.
        self.server(X=230, Y=430)
        with self.assertRaises(SystemExit) as stop:
            self.export("--draft", run="3")
        self.assertEqual(stop.exception.code, 0)
        self.export(run="4")
        self.assertEqual(self.git("diff", "--name-only", first.strip(), "sketch/map-1").split(), ["map/lang/grid-5.zip"])

    def test_tiles_count_from_bottom_left(self):
        packs, index, _ = terrain.build(self.root / "Terrain")
        self.assertEqual(terrain.build(self.root / "Terrain")[:2], (packs, index))
        with ZipFile(io.BytesIO(packs["map/lang/images.zip"])) as package:
            self.assertEqual(package.namelist(), ["t1.webp", "t2.webp", "t3.webp", "t4.webp"])
            data = package.read("t1.webp")
            # Client chỉ nhận WebP nén mất dữ liệu, 2048x2048 (map_tiles.gd).
            self.assertEqual((data[8:16], data[23:30]), (b"WEBPVP8 ", bytes([0x9d, 1, 0x2a, 0, 8, 0, 8])))
            tiles = [Image.open(io.BytesIO(package.read(f"t{n}.webp"))).convert("RGB") for n in range(1, 5)]
        near = lambda pixel, color: max(abs(a - b) for a, b in zip(pixel, color)) < 12
        self.assertTrue(near(tiles[0].getpixel((10, 2038)), (0, 0, 255)))
        self.assertTrue(near(tiles[1].getpixel((2000, 1000)), (0, 128, 0)))  # ngoài mép phải: kéo dài màu mép
        self.assertTrue(near(tiles[2].getpixel((10, 1000)), (255, 0, 0)))  # ngoài mép trên
        with ZipFile(io.BytesIO(packs["map/lang/layers.zip"])) as package:
            self.assertEqual(package.namelist(), ["effects.json", "t1.webp", "c1.webp", "mask.webp", "huong.bin"])
            bare = Image.open(io.BytesIO(package.read("t1.webp"))).convert("RGB")
            self.assertTrue(near(bare.getpixel((150, 1050 - 32)), (255, 255, 0)))
            self.assertEqual(json.loads(package.read("effects.json"))["lay"][0]["f"], "c1")
        with ZipFile(io.BytesIO(packs["map/lang/grid-5.zip"])) as package:
            self.assertEqual(json.loads(package.read("points.json")), {
                "npc": [[7, "Xa Phu", 210, 430]], "monster": [], "gather": [], "portal": [[2, "Thành", 1000, 600, 27, 3, 1, 2, 100]]})

    def test_bad_input_stops(self):
        def refuse(text):
            with self.assertRaisesRegex(SystemExit, text):
                self.export()
            self.assertEqual((self.calls, self.git("branch", "--format=%(refname:short)").split()), ([], ["godot"]))
        self.cells(wall={(10, 21)})
        refuse("Xa Phu đứng ở ô không đi được")
        self.cells()
        (self.map / "lay/c2.webp").write_bytes(b"")
        refuse("lay.json không khớp")
        (self.map / "lay/c2.webp").unlink()
        Image.new("RGB", (10, 10)).save(self.map / "hieu-ung/mask.webp")
        refuse("mask.webp")
        (self.map / "nguon/tranh/1-1.webp").unlink()
        refuse("thiếu ô")


if __name__ == "__main__":
    unittest.main()
