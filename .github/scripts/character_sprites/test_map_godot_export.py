import contextlib
import hashlib
import io
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest import mock
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

from PIL import Image

import godot_export
import map_godot_export as terrain

README = "# Gói\n\n| Thư mục | Nội dung | Unity |\n|---|---|---|\n| `map/x` | Lưới | |\n| `sound/` | Nhạc | |\n| `base/` | Gói chính | |\n"
REPO = "o/r"
SIZE = 2100, 2080
SIDE = 128
OLD, NEW = "Thôn Cũ", "Làng"
SPOTS = {"tu_map": {"27": [1200, 900]}, "xa_phu": [400, 440], "hoi_sinh": [600, 620]}
SWAP = {"ten": OLD, "goi": "cu", "cu": [4200, 2100], "diem": {"xa_phu": [3000, 310], "hoi_sinh": [3100, 330]}}


def dumps(value, **style):
    return json.dumps(value, **{"ensure_ascii": False, "separators": (",", ":"), **style}).encode()


def bundle(files, kind=ZIP_DEFLATED):
    """Nén mức 1: chép nguyên khối thì byte giữ nguyên, nén lại thì khác ngay."""
    stream = io.BytesIO()
    with ZipFile(stream, "w") as package:
        for name, data in files.items():
            package.writestr(ZipInfo(name), data, compress_type=kind, compresslevel=1)
    return stream.getvalue()


def points(npc=(), portal=()):
    return bundle({"land.bin": b"d" * 9, "points.json": dumps({"npc": npc, "monster": [], "gather": [], "portal": portal}, separators=None)}, ZIP_STORED)


def entries(data):
    with ZipFile(io.BytesIO(data)) as package:
        return {i.filename: (package.read(i), i.date_time, i.compress_type, i.compress_size) for i in package.infolist()}


class Fixture(unittest.TestCase):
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


class MapExportTests(Fixture):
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
        packs, index, *_ = terrain.build(self.root / "Terrain")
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

    def test_scale_cuts_right_and_bottom(self):
        """2100 thu một nửa còn 1050: cắt 10 px bên phải, không ép hẹp chiều ngang."""
        small = terrain.painting(self.map, (1040, 1040), 0.5)
        self.assertEqual(small.size, (1040, 1040))
        edges = [small.getpixel(p) for p in ((500, 17), (500, 22), (17, 1025), (22, 1025))]
        self.assertEqual([max(range(3), key=p.__getitem__) for p in edges], [0, 1, 2, 1])
        for size, scale in (((1020, 1040), 0.5), ((1060, 1040), 0.5), ((1040, 1040), None)):
            with self.assertRaisesRegex(SystemExit, "cỡ xuất"):
                terrain.painting(self.map, size, scale)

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


class MapSwapTests(Fixture):
    """Bật map: trong game đang là map cũ `map/cu`, map 27 có cổng dẫn sang."""

    TOUCHED = {"index/map/5.json", "index/previews.json", "map/thanh/grid-27.zip", "base/world.zip", "base/catalog.json"}
    ADDED = {"README.md", "index/terrain.json", *(f"map/lang/{n}.zip" for n in ("grid-5", "images", "preview", "layers"))}
    LEDGER = "map/lang/thay.json"

    def setUp(self):
        super().setUp()
        self.game = {
            "tables.json": dumps({"maps": {"5": {"Name": OLD, "Width": 4200, "Height": 2100, "PartWidth": 2048, "PartHeight": 2048,
                                                 "HorizontalCount": 3, "VerticalCount": 2, "Code": "cu"}, "27": {"Name": "Thành"}}}),
            "travel.json": dumps({"groups": {"-1": {"name": "Thôn", "maps": [5]}},
                                  "sets": [[[5, 27, -1, -1, 9, 9, 1], [27, 5, -1, -1, 3100, 330, 1]]],
                                  "common": [[5, 27, 2000, 300, 8, 8, 10], [27, 5, 70, 80, 3000, 310, 10],
                                             [5, 27, 1500, 700, 1, 2, 100], [27, 5, 500, 600, 1400, 650, 100], [27, 9, 3000, 310, 1, 1, 10]]},
                                 ensure_ascii=True),
            "items.json": dumps({"7": {"Intro": f"Về {OLD} gặp {OLD}."}, "8": {"Intro": "Khác"}}), "hinh.png": b"hinh" * 50}
        self.commit({
            "index/map/5.json": self.table({"bounds": [4200, 4200, 209, 104], "grid": "map/cu/grid-5.zip", "images": "map/cu/images.zip",
                                            "map": 5, "side": 256}),
            "index/map/27.json": self.table({"grid": "map/thanh/grid-27.zip", "images": "map/thanh/images.zip", "map": 27, "side": 128}),
            "index/previews.json": self.table({"5": "map/cu/preview.zip", "27": "map/thanh/preview.zip"}),
            "map/cu/grid-5.zip": points([[7, "Xa Phu", 2000, 300]], [[2, "Thành", 1500, 700, 27, 3, 1, 2, 100]]),
            "map/thanh/grid-27.zip": points(portal=[[1, OLD, 500, 600, 5, 1, 1400, 650, 100]]), "character/a.zip": b"ao", **self.world()})
        self.write("server/diem-vao.json", SPOTS)
        self.declare(SWAP)

    def table(self, value):
        return dumps(value, separators=None, indent=1) + b"\n"

    def world(self):
        data = bundle(self.game)
        row = lambda d, url: {"sha256": hashlib.sha256(d).hexdigest(), "size": len(d), "url": url}
        return {"base/world.zip": data, "base/catalog.json": dumps(
            {"packs": {"actors": row(b"a", "actors.zip"), "world": row(data, "world.zip")}, "version": "v2"}, separators=None, indent=2)}

    def commit(self, files):
        self.git("checkout", "-q", "godot")
        for path, data in files.items():
            (self.repo / path).parent.mkdir(exist_ok=True, parents=True)
            (self.repo / path).write_bytes(data)
        self.git("add", "-A")
        self.git("commit", "-qm", "đổi")

    def declare(self, swap):
        info = {"map_id": 5, "goi": "lang", "ten": NEW, "xuat": SIZE}
        self.write("map.json", {**info, "thay": swap} if swap else info)

    def show(self, path, ref="sketch/map-1"):
        return subprocess.run(["git", "-C", self.repo, "show", f"{ref}:{path}"], check=True, stdout=subprocess.PIPE).stdout

    def changed(self, old, new):
        return set(self.git("diff", "--name-only", old, new).split())

    def merge(self, branch):
        self.git("checkout", "-q", "godot")
        self.git("merge", "-q", "--no-ff", "-m", "merge", branch)
        self.pulls.clear()

    def test_swap(self):
        text = self.export()
        self.assertEqual(self.changed("godot", "sketch/map-1"), self.TOUCHED | self.ADDED | {self.LEDGER})
        self.assertEqual(json.loads(self.show("index/map/5.json")), {
            "bounds": [2100, 2100, 104, 103], "grid": "map/lang/grid-5.zip", "images": "map/lang/images.zip", "map": 5, "side": SIDE,
            "layers": "map/lang/layers.zip"})
        self.assertIn(["index/map/5.json", None, ["layers"], None, "map/lang/layers.zip"], json.loads(self.show(self.LEDGER))["edits"])
        self.assertEqual(json.loads(self.show("index/previews.json")), {"5": "map/lang/preview.zip", "27": "map/thanh/preview.zip"})
        # Gói cũ còn được chỉ mục nhắc tới, nếu không content_tree.py publish của ktmcli từ chối cả nhánh.
        self.assertEqual(json.loads(self.show("index/terrain.json"))["maps"]["5"]["replaces"], {
            "name": OLD, "grid": "map/cu/grid-5.zip", "images": "map/cu/images.zip", "preview": "map/cu/preview.zip"})
        before, after = entries(self.show("base/world.zip", "godot")), entries(self.show("base/world.zip"))
        self.assertEqual((list(before), before["hinh.png"]), (list(after), after["hinh.png"]))
        self.assertEqual(json.loads(after["tables.json"][0])["maps"], {
            "5": {"Name": NEW, "Width": 2100, "Height": 2080, "PartWidth": 2048, "PartHeight": 2048, "HorizontalCount": 2, "VerticalCount": 2,
                  "Code": "cu"}, "27": {"Name": "Thành"}})
        self.assertEqual(after["items.json"][0], before["items.json"][0].replace(OLD.encode(), NEW.encode()))
        travel = json.loads(after["travel.json"][0])
        self.assertEqual(travel["sets"], [[[5, 27, -1, -1, 9, 9, 1], [27, 5, -1, -1, 600, 620, 1]]])
        self.assertEqual(travel["common"], [[5, 27, 210, 430, 8, 8, 10], [27, 5, 70, 80, 400, 440, 10], [5, 27, 1000, 600, 1, 2, 100],
                                            [27, 5, 500, 600, 1200, 900, 100], [27, 9, 3000, 310, 1, 1, 10]])
        self.assertIn(b"\\u00f4", after["travel.json"][0])  # giữ kiểu ghi cũ
        gate, past = (entries(self.show("map/thanh/grid-27.zip", ref)) for ref in ("sketch/map-1", "godot"))
        self.assertEqual(json.loads(gate["points.json"][0])["portal"], [[1, NEW, 500, 600, 5, 1, 1200, 900, 100]])
        self.assertEqual(gate["land.bin"], past["land.bin"])
        rows, data = json.loads(self.show("base/catalog.json"))["packs"], self.show("base/world.zip")
        self.assertEqual(rows["world"], {"sha256": hashlib.sha256(data).hexdigest(), "size": len(data), "url": "world.zip"})
        self.assertEqual(rows["actors"]["sha256"], hashlib.sha256(b"a").hexdigest())
        self.assertIn(f"{OLD} thành {NEW}", text)

    def test_repeat_and_undo(self):
        self.export()
        first = self.git("rev-parse", "sketch/map-1^{tree}")
        self.export(run="2")
        self.assertEqual(self.git("rev-parse", "sketch/map-1^{tree}"), first)
        # Bỏ khai báo khi PR còn mở: PR chỉ còn thêm gói mới.
        self.declare(None)
        self.assertIn("chưa đổi trong game", self.export(run="3"))
        self.assertEqual(self.changed("godot", "sketch/map-1"), self.ADDED)
        self.declare(SWAP)
        self.export(run="4")
        root = self.git("rev-parse", "godot").strip()
        self.merge("sketch/map-1")
        # Đã merge rồi mới chạy lại thì không có gì mới.
        self.export(run="5")
        self.assertEqual(self.pulls, [])
        # Dời điểm hồi sinh sau khi đã bật: chỉ đường đi đổi, sổ vẫn nhớ giá trị gốc.
        self.write("server/diem-vao.json", {**SPOTS, "hoi_sinh": [700, 720]})
        self.export(run="6")
        self.assertEqual(self.changed("godot", "sketch/map-6"), {"base/world.zip", "base/catalog.json", self.LEDGER})
        self.merge("sketch/map-6")
        # Bỏ khai báo sau khi merge: mọi giá trị về như cũ. world.zip có thể khác byte vì nén lại, nội dung thì không.
        self.declare(None)
        self.export(run="7")
        self.assertEqual(self.changed(root, "sketch/map-7") - {"base/world.zip", "base/catalog.json", "map/thanh/grid-27.zip"}, self.ADDED)
        for path in ("base/world.zip", "map/thanh/grid-27.zip"):
            old, new = (entries(self.show(path, ref)) for ref in (root, "sketch/map-7"))
            self.assertEqual({n: row[0] for n, row in old.items()}, {n: row[0] for n, row in new.items()})

    def test_layers_key(self):
        """Khóa layers: nhánh đã bật từ trước mà chưa có thì được thêm, bỏ khai báo thì chỉ mục về đúng từng byte cũ."""
        area, was = "index/map/5.json", self.show("index/map/5.json", "godot")
        self.export()
        self.merge("sketch/map-1")
        full = self.show(area, "godot"), self.show(self.LEDGER, "godot")
        # Như nhánh được bật bằng bản CI trước khi có khóa này.
        index, book = map(json.loads, full)
        del index["layers"]
        rows = ",\n".join(json.dumps(e, ensure_ascii=False) for e in book["edits"] if e[2] != ["layers"])
        self.commit({area: self.table(index), self.LEDGER: f'{{"schema":1,"map":5,"edits":[\n{rows}\n]}}\n'.encode()})
        self.export(run="2")
        self.assertEqual(self.changed("godot", "sketch/map-2"), {area, self.LEDGER})
        self.assertEqual((self.show(area, "sketch/map-2"), self.show(self.LEDGER, "sketch/map-2")), full)
        self.merge("sketch/map-2")
        # Chỉ mục vừa được xuất lại từ nguồn, không còn khóa, thì hoàn tác vẫn chạy.
        for run, files in (("3", {}), ("4", {area: was})):
            if files:
                self.commit(files)
            self.pulls.clear()
            self.declare(None)
            self.export(run=run)
            self.assertEqual(self.show(area, f"sketch/map-{run}"), was)

    def test_gate_codes(self):
        """Hai cổng cùng mã ở map không dựng từ Sketch: đổi một cổng, xuất lại từ nguồn vẫn đổi, bỏ khai báo thì về đúng từng byte."""
        grid, book = "map/rung/grid-9.zip", "map/rung/thay-9.json"
        rows = lambda ref: json.loads(entries(self.show(grid, ref))["points.json"][0])["portal"]
        gates = [[1, "A", 1, 2, 27, 1, 3, 4, 100], [1, "B", 5, 6, 8, 1, 7, 8, 100]]
        first = points(portal=gates)
        self.commit({grid: first, "index/map/9.json": self.table({"grid": grid, "images": "map/rung/images.zip", "map": 9, "side": 128})})
        with contextlib.redirect_stdout(io.StringIO()) as log:
            self.export()
        self.assertIn("::warning::Map 9 có 2 cổng cùng mã 1", log.getvalue())
        plain = self.git("rev-parse", "sketch/map-1^{tree}")
        fix = {"map": 9, "toi": 27, "ma_cu": 1, "ma_moi": 2}
        declare = lambda *fixes: (self.root / "Terrain/sua-diem.json").write_text(json.dumps({"cong": fixes}))
        declare(fix)
        with contextlib.redirect_stdout(io.StringIO()) as log:
            self.assertIn("Sửa mã cổng ở map 9", self.export(run="2"))
        self.assertNotIn("::warning::", log.getvalue())
        self.assertEqual(self.changed(plain.strip(), "sketch/map-1"), {grid, book})
        fixed = [[2, "A", 1, 2, 27, 2, 3, 4, 100], gates[1]]
        self.assertEqual(rows("sketch/map-1"), fixed)
        self.assertEqual(*(entries(self.show(grid, ref))["land.bin"] for ref in ("godot", "sketch/map-1")))
        self.merge("sketch/map-1")
        self.export(run="3")
        self.assertEqual(self.pulls, [])
        # Nguồn xuất lại, vẫn mang mã 1.
        self.commit({grid: first})
        self.export(run="4")
        self.assertEqual((rows("sketch/map-4"), self.changed("godot", "sketch/map-4")), (fixed, {grid}))
        self.merge("sketch/map-4")
        declare()
        self.export(run="5")
        self.assertEqual(self.git("rev-parse", "sketch/map-5^{tree}"), plain)
        # Nguồn đã ghi mã 2 thì không cần sổ.
        self.merge("sketch/map-5")
        self.commit({grid: points(portal=fixed)})
        declare(fix)
        self.export(run="6")
        self.assertEqual(self.pulls, [])
        for change, text in (({"toi": 99}, "có 0 cổng"), ({"map": 5}, "teleports.xml"), ({"map": 77}, "teleports.xml")):
            declare({**fix, **change})
            with self.assertRaisesRegex(SystemExit, text):
                self.export(run="7")

    def test_rename(self):
        """Đổi tên nhân vật: không thêm file nào, chạy lại không đổi thêm, câu có cả tên map vẫn hoàn tác được phần map."""
        self.game["journal.json"] = dumps({"1": f"Gặp Lão Tạ ở {OLD}", "2": "Lão Tạ Ơn", "Lão Tạ": 1})
        self.commit(self.world())
        self.export()
        plain = self.git("rev-parse", "sketch/map-1^{tree}").strip()
        self.merge("sketch/map-1")
        told = lambda ref: json.loads(entries(self.show("base/world.zip", ref))["journal.json"][0])
        path = self.root / "Terrain/doi-ten.json"
        declare = lambda *rules: path.write_text(json.dumps({"file": ["journal.json"], "luat": rules}))
        declare(["Lão Tạ(?! Ơn)", "Cụ Đồ"])
        self.assertIn("1 câu trong `base/world.zip`", self.export(run="2"))
        # Sổ của map có ghi câu đó nên theo tên mới.
        self.assertEqual(self.changed(plain, "sketch/map-2"), {"base/world.zip", "base/catalog.json", self.LEDGER})
        named = {"1": f"Gặp Cụ Đồ ở {NEW}", "2": "Lão Tạ Ơn", "Lão Tạ": 1}
        self.assertEqual(told("sketch/map-2"), named)
        self.merge("sketch/map-2")
        self.export(run="3")
        self.assertEqual(self.pulls, [])
        declare(["Cụ Đồ", "Bác Ba"])
        self.export(run="4")
        self.assertEqual(told("sketch/map-4")["1"], f"Gặp Bác Ba ở {NEW}")
        self.merge("sketch/map-4")
        self.declare(None)
        self.export(run="5")
        self.assertEqual(told("sketch/map-5"), {**named, "1": f"Gặp Bác Ba ở {OLD}"})
        declare(["Không có", "x"])
        with self.assertRaisesRegex(SystemExit, "không có câu nào khớp"):
            self.export(run="6")

    def test_herb_sources(self):
        """Terrain/doi-ten.json thật: mười dược liệu quý ghi nguồn rơi (KiemTheMobile#473), món khác giữ nguyên, chạy lại không đổi thêm."""
        rules = json.loads((Path(__file__).resolve().parents[3] / "Terrain/doi-ten.json").read_text(encoding="utf-8"))
        rules["luat"] = [rule for rule in rules["luat"] if " quý" in rule[0]]
        tail = "<enter><color=gold>Có thể gia công thành Bột {} bằng kỹ năng sống [gia công thuốc].<color>"
        herbs = [(kind, name, level) for level, *names in (
            ("dưới cấp 30", "kết cánh", "kim ngân hoa"), ("cấp 30 đến 49", "bối mẫu", "tử thảo"), ("cấp 50 đến 69", "chu quả", "hạ cô thảo"),
            ("cấp 70 đến 89", "trùng thảo", "đại hoàng"), ("cấp 90 trở lên", "tuyết liên", "bạch long tu"))
            for kind, name in zip(("Dược liệu", "Thuốc"), names)]
        others = [f"{kind} quý{end}" for kind in ("Dược liệu", "Thuốc") for end in ("", ".", ", trị được nhiều bệnh nan y.", "." + tail.format("khác"))]
        text = lambda rows: {str(i): {"Intro": row} for i, row in enumerate([*rows, *others])}
        self.game = {"journal.json": dumps({"1": others}), **self.game, "items.json": dumps(text(f"{k} quý." + tail.format(n) for k, n, _ in herbs))}
        self.declare(None)
        self.commit(self.world())
        (self.root / "Terrain/doi-ten.json").write_text(json.dumps(rules))
        self.assertEqual(len(rules["luat"]), 10)
        self.assertIn("10 câu trong `base/world.zip`, 0 tên", self.export())
        before, after = (entries(self.show("base/world.zip", ref)) for ref in ("godot", "sketch/map-1"))
        self.assertEqual(json.loads(after["items.json"][0]), text(f"{k} quý, rơi từ quái Tinh Anh, Thủ Lĩnh {s}." + tail.format(n) for k, n, s in herbs))
        self.assertEqual({n for n in before if before[n] != after[n]}, {"items.json"})
        self.merge("sketch/map-1")
        self.export(run="2")
        self.assertEqual(self.pulls, [])

    def test_prices(self):
        """Terrain/doi-gia.json thật: chỉ giá của các món khai báo đổi, chạy lại không đổi thêm, giá lạ thì dừng (KiemTheMobile#383)."""
        rows = json.loads((Path(__file__).resolve().parents[3] / "Terrain/doi-gia.json").read_text(encoding="utf-8"))["gia"]
        items = {**{str(r["ma"]): {"Name": r["ten"], "Price": r["cu"]} for r in rows}, "1": {"Name": "Khác", "Price": 240000}}
        self.game = {**self.game, "items.json": dumps(items)}
        self.declare(None)
        self.commit(self.world())
        path = self.root / "Terrain/doi-gia.json"
        declare = lambda rows: path.write_text(json.dumps({"gia": rows}))
        declare(rows)
        self.assertIn(f"Đổi giá gốc {len(rows)} vật phẩm", self.export())
        before, after = (entries(self.show("base/world.zip", ref)) for ref in ("godot", "sketch/map-1"))
        self.assertEqual({n for n in before if before[n] != after[n]}, {"items.json"})
        for row in rows:
            items[str(row["ma"])]["Price"] = row["moi"]
        self.assertEqual(json.loads(after["items.json"][0]), items)
        self.merge("sketch/map-1")
        self.export(run="2")
        self.assertEqual(self.pulls, [])
        declare([{**rows[0], "cu": 1, "moi": 2}])
        with self.assertRaisesRegex(SystemExit, "chờ đợi 1"):
            self.export(run="3")
        declare([{**rows[0], "ten": "Sai"}])
        with self.assertRaisesRegex(SystemExit, "không có món"):
            self.export(run="4")

    def test_rename_on_map(self):
        """Tên trong bảng Bản Đồ: lưới cũ của map được thay và lưới của map khác đều theo tên mới, nguồn ở Sketch đã sửa thẳng."""
        self.game["journal.json"] = dumps({"1": "Gặp Lão Tạ"})
        grid = "map/thanh/grid-27.zip"
        self.commit({**self.world(), "map/cu/grid-5.zip": points([[7, "Lão Tạ", 2000, 300]], [[2, "Thành", 1500, 700, 27, 3, 1, 2, 100]]),
                     grid: points([[8, "Lão Tạ", 1, 2], [9, "Khác", 3, 4]], [[1, OLD, 500, 600, 5, 1, 1400, 650, 100]])})
        self.server(X=210, Y=430, Name="Cụ Đồ")
        with self.assertRaisesRegex(SystemExit, "khác gói cũ"):
            self.export()
        (self.root / "Terrain/doi-ten.json").write_text(json.dumps({"file": ["journal.json"], "luat": [["Lão Tạ", "Cụ Đồ"]]}))
        self.assertIn("1 câu trong `base/world.zip`, 2 tên trong danh sách NPC", self.export(run="2"))
        told = lambda path: [npc[1] for npc in json.loads(entries(self.show(path, "sketch/map-2"))["points.json"][0])["npc"]]
        self.assertEqual((told(grid), told("map/lang/grid-5.zip"), told("map/cu/grid-5.zip")), (["Cụ Đồ", "Khác"], ["Cụ Đồ"], ["Cụ Đồ"]))
        self.assertEqual(*(entries(self.show(grid, ref))["land.bin"] for ref in ("godot", "sketch/map-2")))
        self.merge("sketch/map-2")
        self.export(run="3")
        self.assertEqual(self.pulls, [])

    def test_base_moves_while_open(self):
        """Nhánh gốc có world.zip mới, còn ghi tên cũ, khi PR đang mở: lấy bản mới rồi đổi tên trên đó."""
        self.export()
        self.game["items.json"] = dumps({"9": {"Intro": f"{OLD} mới"}})
        self.commit(self.world())
        self.export(run="2")
        data = self.show("base/world.zip")
        self.assertEqual(json.loads(entries(data)["items.json"][0]), {"9": {"Intro": f"{NEW} mới"}})
        self.assertEqual(json.loads(self.show("base/catalog.json"))["packs"]["world"]["sha256"], hashlib.sha256(data).hexdigest())

    def test_mismatch_stops(self):
        def refuse(text):
            with self.assertRaisesRegex(SystemExit, text):
                self.export()
            self.assertEqual(self.git("branch", "--format=%(refname:short)").split(), ["godot"])
        for change, text in (({"cu": [4300, 2100]}, "maps/5/Width"), ({"ten": "Khác"}, "maps/5/Name"), ({"goi": "la"}, "không trỏ tới gói cũ"),
                             ({"cu": [4200, 1500]}, "maps/5/Height"), ({"diem": {"xa_phu": [3000, 310]}}, "mà không biết điểm mới")):
            self.declare({**SWAP, **change})
            refuse(text)
        self.declare(SWAP)
        for change, text in (({"tu_map": {}}, "không ghi trong tu_map"), ({"tu_map": {**SPOTS["tu_map"], "9": [400, 440]}}, "tu_map ghi"),
                             ({"xa_phu": [20, 20]}, "ô không đi được"), ({"tu_map": {"27": [1020, 620]}}, "hút ngược")):
            self.write("server/diem-vao.json", {**SPOTS, **change})
            refuse(text)
        self.write("server/diem-vao.json", SPOTS)
        self.server(X=210, Y=430, Code=8)
        refuse("npc của gói mới khác gói cũ")


if __name__ == "__main__":
    unittest.main()
