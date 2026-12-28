"""Chạy: ASTCENC=<file> python3 -m unittest discover -s tools/godot_atlas -v

Phần ASTC cần astcenc đã ghim, thiếu thì dừng chứ không bỏ qua.
"""
import copy
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest import mock
from zipfile import ZipFile

import numpy as np
from PIL import Image

import atlas_pack
import bundle
import convert_assets
import texture_compress

HERE = Path(__file__).resolve().parent
CONFIG = json.loads((HERE / "profiles.json").read_bytes())
ASTCENC = texture_compress.verify(os.environ.get("ASTCENC"))


def samples(count=20, seed=7):
    """Hình có mép mờ, màu nằm dưới alpha 0 và một hình trống 1x1 như godot_export tạo."""
    random = np.random.default_rng(seed)
    result = []
    for i in range(count):
        h, w = random.integers(3, 60, 2)
        y, x = np.mgrid[:h, :w]
        edge = np.minimum.reduce([x, y, w - 1 - x, h - 1 - y])
        pixels = np.dstack([(x * 4 + i) % 256, (y * 4) % 256, np.full((h, w), 90), np.clip(edge * 128, 0, 255)])
        result.append(atlas_pack.Sprite(i // 2, (5, 6)[i % 2], pixels.astype(np.uint8), int(random.integers(-60, 9)), -int(h)))
    return [*result, atlas_pack.Sprite(count, 5, np.zeros((1, 1, 4), np.uint8), 0, 0)]


def old_pack(sprites, change=lambda rows: rows, names=("clip.png", "parts.json")):
    """Gói định dạng hiện hành: ô đều, không có texture.json."""
    w, h = (max(s.pixels.shape[i] for s in sprites) + 2 for i in (1, 0))
    atlas, rows = np.zeros((h, w * len(sprites), 4), np.uint8), []
    for i, s in enumerate(sprites):
        atlas[1:1 + s.pixels.shape[0], i * w + 1:i * w + 1 + s.pixels.shape[1]] = s.pixels
        rows.append([s.frame, s.part, i * w + 1, 1, *s.pixels.shape[1::-1], s.dx, s.dy])
    stream, block = io.BytesIO(), io.BytesIO()
    Image.fromarray(atlas).save(stream, "PNG")
    with ZipFile(block, "w") as package:
        for name, data in zip(names, (stream.getvalue(), json.dumps(change(rows)))):
            package.writestr(name, data)
    return block.getvalue()


def etc2_like(height=48, width=40):
    """Hình có màu cố định theo nửa block 2x4 hoặc 4x2, chỉ đổi độ sáng, như hình giải nén từ ETC2."""
    random = np.random.default_rng(3)
    image = np.full((height, width, 4), 255, np.uint8)
    for y in range(0, height, 4):
        for x in range(0, width, 4):
            tall = random.integers(2)
            for half in (0, 2):
                part = image[y:y + 4, x + half:x + half + 2] if tall else image[y + half:y + half + 2, x:x + 4]
                part[..., :3] = random.integers(60, 190, 3) + random.choice([-29, -9, 9, 29], (*part.shape[:2], 1))
    return image


class PackTests(unittest.TestCase):
    def setUp(self):
        self.source = samples()

    def test_pixels_order_and_anchor_survive(self):
        for align in ("character", "source"):
            atlas = {**CONFIG["atlas"], "align": align}
            pixels, rows = atlas_pack.pack(self.source, **atlas)
            convert_assets.check_pack(self.source, pixels, rows, atlas)
            self.assertEqual([n % 4 for n in pixels.shape[:2]], [0, 0])

    def test_check_catches_every_kind_of_damage(self):
        atlas = CONFIG["atlas"]
        pixels, rows = atlas_pack.pack(self.source, **atlas)
        x, y, w, h = rows[3][2:6]

        def damaged(change):
            image, table = pixels.copy(), copy.deepcopy(rows)
            change(image, table)
            return image, table

        def hidden_color(image, _):
            image[y, x, 0] ^= 1  # góc hình có alpha 0

        def swap(_, table):
            table[0], table[1] = table[1], table[0]

        def move(_, table):
            table[3][6] += 1

        def dirt(image, _):
            image[0, 0] = 1

        def drop(_, table):
            table.pop()

        self.assertEqual(pixels[y, x, 3], 0)
        for change in (hidden_color, swap, move, dirt, drop):
            with self.subTest(change.__name__), self.assertRaises(ValueError):
                convert_assets.check_pack(self.source, *damaged(change), atlas)

    def test_missing_gutter_is_caught(self):
        solid = [atlas_pack.Sprite(i, 5, np.full((7, 7, 4), 255, np.uint8), 0, 0) for i in range(4)]
        tight = {**CONFIG["atlas"], "padding": 0}
        pixels, rows = atlas_pack.pack(solid, **tight)
        convert_assets.check_pack(solid, pixels, rows, tight)
        with self.assertRaisesRegex(ValueError, "viền trống"):
            convert_assets.check_pack(solid, pixels, rows, CONFIG["atlas"])

    def test_same_point_of_the_body_keeps_its_place_in_the_block(self):
        _, rows = atlas_pack.pack(self.source, **CONFIG["atlas"])
        self.assertEqual(len({((r[2] - r[6]) % 4, (r[3] - r[7]) % 4) for r in rows}), 1)
        rows[2][2] += 1
        with self.assertRaises(ValueError):
            convert_assets.check_pack(self.source, atlas_pack.pack(self.source, **CONFIG["atlas"])[0], rows, CONFIG["atlas"])

    def test_old_etc2_grid_is_found(self):
        whole = etc2_like()
        cuts = [(x, y) for x in range(4) for y in range(4)]
        for x, y in cuts:
            self.assertEqual(atlas_pack.old_grid(whole[y:, x:]), (-x % 4, -y % 4))
        sprites = [atlas_pack.Sprite(i, 5, whole[y:, x:], 0, 0) for i, (x, y) in enumerate(cuts)]
        _, rows = atlas_pack.pack(sprites, **{**CONFIG["atlas"], "align": "source"})
        for (x, y), row in zip(cuts, rows):
            self.assertEqual(((row[2] - x) % 4, (row[3] - y) % 4), (0, 0))

    def test_size_limit(self):
        with self.assertRaisesRegex(ValueError, "không vừa"):
            atlas_pack.pack(self.source, **{**CONFIG["atlas"], "max_size": 64})


class BundleTests(unittest.TestCase):
    def test_bad_metadata(self):
        source = samples(4)

        def edit(row, column, value):
            def change(rows):
                rows[row][column] = value
                return rows
            return change

        cases = {"ngoài atlas": edit(0, 2, 9999), "âm": edit(0, 3, -1), "rỗng": edit(0, 4, 0), "part lạ": edit(0, 1, 3),
                 "số lẻ": edit(0, 6, 1.5), "đúng sai": edit(0, 0, True), "trùng": edit(1, 1, 5),
                 "thiếu cột": lambda rows: [rows[0][:7]], "trống": lambda rows: [], "không phải bảng": lambda rows: {}}
        bundle.read(old_pack(source))
        for name, change in cases.items():
            with self.subTest(name), self.assertRaises(ValueError):
                bundle.read(old_pack(source, change))
        with self.assertRaisesRegex(ValueError, "đúng một hình"):
            bundle.read(old_pack(source, names=("other.png", "parts.json")))
        with self.assertRaisesRegex(ValueError, "ZIP hỏng"):
            bundle.read(b"PK")

    def test_astc_header(self):
        good = bytes([0x13, 0xAB, 0xA1, 0x5C, 4, 4, 1, 8, 0, 0, 4, 0, 0, 1, 0, 0]) + bytes(32)
        self.assertEqual(bundle.astc_size(good), (8, 4))
        # Header 4 byte của harness #360 chỉ có rộng và cao.
        cases = {"header #360": b"\x08\0\x04\0" + bytes(32), "cụt": good[:-1], "thừa": good + b"\0",
                 "block 6x6": good[:4] + b"\6\6" + good[6:], "lẻ": good[:7] + b"\7" + good[8:], "rỗng": b""}
        for name, data in cases.items():
            with self.subTest(name), self.assertRaises(ValueError):
                bundle.astc_size(data)


class ConvertTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.source, self.out = self.root / "in", self.root / "out"
        (self.source / "Male/Armor").mkdir(parents=True)
        for i in range(3):
            (self.source / f"Male/Armor/Run_{i}.zip").write_bytes(old_pack(samples(8, i)))

    def run_tool(self, *extra, out=None, code=0, source=None):
        done = subprocess.run([sys.executable, HERE / "convert_assets.py", source or self.source, "--out", out or self.out,
                               "--astcenc", ASTCENC, "--jobs", "2", *extra], capture_output=True, text=True)
        self.assertEqual(done.returncode, code, done.stdout + done.stderr)
        return done.stdout + done.stderr

    @staticmethod
    def content(folder):
        return {p.relative_to(folder).as_posix(): p.read_bytes() for p in sorted(folder.rglob("*")) if p.is_file()}

    def test_both_profiles_match_source_and_repeat_exactly(self):
        before = self.content(self.source)
        self.assertIn("built 3", self.run_tool())
        self.run_tool("--jobs", "1", out=self.root / "again")
        self.assertEqual(self.content(self.out), self.content(self.root / "again"))
        self.assertEqual(self.content(self.source), before)
        for name, data in before.items():
            old = bundle.sprites(bundle.read(data))
            png, astc = (bundle.read((self.out / p / name).read_bytes()) for p in ("png", "astc4x4"))
            for a, b in zip(old, bundle.sprites(png), strict=True):
                self.assertEqual((a.frame, a.part, a.dx, a.dy), (b.frame, b.part, b.dx, b.dy))
                self.assertTrue(np.array_equal(a.pixels, b.pixels))
            self.assertEqual((png.rows, png.size, png.meta["pixels"]), (astc.rows, astc.size, astc.meta["pixels"]))
            with self.assertRaisesRegex(ValueError, "Không lấy ASTC làm nguồn"):
                bundle.sprites(astc)

    def test_frames_give_the_same_bytes_as_the_old_pack(self):
        """Asset mới đi thẳng từ frame, asset cũ đi qua ZIP: cùng một kết quả."""
        source = samples(8, 0)
        self.run_tool()
        for profile, (data, _) in convert_assets.build(source, ["png", "astc4x4"], CONFIG, ASTCENC).items():
            self.assertEqual(data, (self.out / profile / "Male/Armor/Run_0.zip").read_bytes())

    def test_only_changed_work_is_redone(self):
        self.run_tool()
        self.assertIn("kept 3", self.run_tool())
        (self.source / "Male/Armor/Run_1.zip").write_bytes(old_pack(samples(8, 9)))
        (self.out / "png/Male/Armor/Run_2.zip").write_bytes(b"hong")  # file đầu ra bị hỏng
        self.assertIn("built 2 · kept 1", self.run_tool())
        config = self.root / "config.json"
        config.write_text(json.dumps({**CONFIG, "png": {"compress_level": 1}}))
        self.assertIn("built 3", self.run_tool("--config", config))
        self.assertIn("built 3", self.run_tool("--config", config, "--align", "source"))
        with mock.patch.object(convert_assets.PIL, "__version__", "0"):
            changed = convert_assets.tool_version()
        self.assertNotEqual(changed, convert_assets.tool_version())

    def test_interrupted_run_continues(self):
        self.run_tool("--only", "*Run_0*")
        (self.out / "png/Male/Armor/Run_1.zip.part").write_bytes(b"do dang")
        self.assertIn("built 2 · kept 1", self.run_tool())
        self.assertTrue(json.loads((self.out / "manifest.json").read_bytes())["complete"])

    def test_broken_pack_is_reported_and_not_written(self):
        def outside(rows):
            rows[0][2] = 9999
            return rows

        (self.source / "Male/Armor/Run_1.zip").write_bytes(old_pack(samples(8), outside))
        (self.source / "hong.zip").write_bytes(b"khong phai zip")
        (self.source / "effect.zip").write_bytes(old_pack(samples(2), names=("clip.png", "poses.json")))
        self.assertIn("ngoài atlas", self.run_tool(code=1))
        manifest = json.loads((self.out / "manifest.json").read_bytes())
        self.assertFalse(manifest["complete"])
        self.assertEqual((list(manifest["failed"]), list(manifest["skipped"])), (["Male/Armor/Run_1.zip", "hong.zip"], ["effect.zip"]))
        self.assertEqual(len(manifest["packs"]), 2)
        self.assertFalse((self.out / "png/Male/Armor/Run_1.zip").exists())

    def test_large_error_is_only_reported(self):
        """Lệch nhiều vẫn đủ hai bản, độ lệch chỉ là số trong manifest."""
        noise = np.random.default_rng(1).integers(0, 256, (40, 40, 4), np.uint8)
        noise[..., 3] = 255
        (self.source / "Male/Armor/Run_0.zip").write_bytes(old_pack([atlas_pack.Sprite(0, 5, noise, 0, 0)]))
        self.run_tool()
        manifest = json.loads((self.out / "manifest.json").read_bytes())
        self.assertLess(manifest["packs"]["Male/Armor/Run_0.zip"]["astc4x4"]["psnr"], 26)
        self.assertEqual([t["files"] for t in manifest["totals"].values()], [3, 3])

    def test_blank_or_wrong_texture_is_refused(self):
        source = samples(8, 0)
        real = texture_compress.compress
        for name, fake in (("trống", lambda pixels, *a: real(np.zeros_like(pixels), *a)),
                           ("sai kích thước", lambda pixels, *a: real(pixels[4:], *a)),
                           ("cụt", lambda *a: real(*a)[:-16])):
            with self.subTest(name), mock.patch.object(texture_compress, "compress", fake), self.assertRaises(ValueError):
                convert_assets.build(source, ["astc4x4"], CONFIG, ASTCENC)

    def test_packed_source_keeps_its_atlas(self):
        """Gói đã xếp chặt đi qua lần nữa không đổi byte nào, kể cả khi cách căn khác lúc tạo."""
        self.run_tool()
        self.run_tool("--align", "source", source=self.out / "png", out=self.root / "again")
        for profile in ("png", "astc4x4"):
            self.assertEqual(self.content(self.out / profile), self.content(self.root / "again" / profile))

    def test_existing_pack_is_reused_only_when_right(self):
        source, other = samples(8, 0), samples(8, 1)
        build = lambda s, have=None: {p: d for p, (d, _) in convert_assets.build(s, ["png", "astc4x4"], CONFIG, ASTCENC, have).items()}
        have = build(source)
        with mock.patch.object(texture_compress, "compress", side_effect=AssertionError("không được nén lại")):
            self.assertEqual(build(source, have), have)
        want = build(other)
        self.assertEqual(build(other, have), want)
        self.assertEqual(build(source, {"png": have["png"], "astc4x4": want["astc4x4"]}), have)  # ASTC của hình khác
        self.assertEqual(build(source, {"png": old_pack(source), "astc4x4": b"hong"}), have)

    def test_newer_pack_is_never_replaced(self):
        source = samples(8, 0)
        with mock.patch.object(bundle, "VERSION", 2):
            newer = {p: d for p, (d, _) in convert_assets.build(source, ["png", "astc4x4"], CONFIG, ASTCENC).items()}
        for profile, data in newer.items():
            with self.subTest(profile), self.assertRaisesRegex(bundle.NewerVersion, "version 2"):
                convert_assets.build(source, ["png", "astc4x4"], CONFIG, ASTCENC, {profile: data})
        (self.source / "Male/Armor/Run_1.zip").write_bytes(newer["png"])
        self.assertIn("version 2", self.run_tool(code=1))

    def test_dry_run_and_unsafe_folders(self):
        self.assertIn("planned 3", self.run_tool("--dry-run"))
        self.assertFalse(self.out.exists())
        self.run_tool(out=self.source / "out", code=1)
        self.run_tool(out=self.root, code=1)
        self.run_tool("--only", "khong-co", code=1)

    def test_single_file_and_list(self):
        self.run_tool(source=self.source / "Male/Armor/Run_0.zip")
        self.assertTrue((self.out / "png/Run_0.zip").is_file())
        listing = self.root / "list.txt"
        listing.write_text("Male/Armor/Run_1.zip\n")
        self.run_tool("--root", self.source, source=f"@{listing}", out=self.root / "listed")
        self.assertTrue((self.root / "listed/png/Male/Armor/Run_1.zip").is_file())
        listing.write_text("Male/Armor/Run_7.zip\n")
        self.assertIn("Không có file", self.run_tool("--root", self.source, source=f"@{listing}", code=1))


class EncoderTests(unittest.TestCase):
    def test_wrong_binary_is_refused(self):
        with tempfile.NamedTemporaryFile() as file, self.assertRaisesRegex(SystemExit, "không phải astcenc"):
            texture_compress.verify(file.name)

    def test_standing_still_does_not_flicker(self):
        """Cùng một hình ở hai frame, một frame bị cắt lệch viền, phải nén ra cùng màu."""
        whole = samples(1, 5)[0].pixels
        whole = np.pad(whole, ((8, 8), (8, 8), (0, 0)))
        frames = [atlas_pack.Sprite(0, 5, whole, -20, -30), atlas_pack.Sprite(1, 5, whole[3:, 2:], -18, -27)]
        pixels, rows = atlas_pack.pack(frames, **CONFIG["atlas"])
        shown = texture_compress.decompress(texture_compress.compress(pixels, ASTCENC, CONFIG["astc4x4"]), ASTCENC)
        first, second = (shown[r[3]:r[3] + r[5], r[2]:r[2] + r[4]] for r in rows)
        self.assertTrue(np.array_equal(first[8:-8, 8:-8], second[5:-8, 6:-8]))

    def test_bleed_only_touches_hidden_color(self):
        pixels = samples(1)[0].pixels.copy()
        pixels[pixels[..., 3] == 0] = 0
        filled = texture_compress.bleed(pixels, 4)
        shown = pixels[..., 3] > 0
        self.assertTrue(np.array_equal(filled[shown], pixels[shown]))
        self.assertTrue(np.array_equal(filled[..., 3], pixels[..., 3]))
        self.assertTrue(filled[~shown][:, :3].any(-1).all())


if __name__ == "__main__":
    unittest.main()
