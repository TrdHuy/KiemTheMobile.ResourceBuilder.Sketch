import json
import tempfile
import unittest
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
import build
import concept
import packs
import plan

LIMITS = dict(height=.06, ground=.03, mirror=.9, leg_gap=.6, seat_height=[.55, .8], seat_flat=.08)


def side(tail=940, cantle=430):
    image = Image.new("L", (1024, 1024))
    draw = ImageDraw.Draw(image)
    draw.rectangle((250, 430, 800, 640), fill=255)  # thân
    draw.rectangle((500, cantle, 600, 640), fill=255)  # chỗ ngồi
    draw.rectangle((180, 200, 330, 520), fill=255)  # cổ, đầu
    for x in (270, 360, 660, 750):
        draw.rectangle((x, 600, x + 45, 940), fill=255)
    draw.rectangle((790, 440, tail, 480), fill=255)
    draw.rectangle((tail - 40, 440, tail, 800), fill=255)
    return np.asarray(image) > 0


def front():
    image = Image.new("L", (1024, 1024))
    draw = ImageDraw.Draw(image)
    draw.rectangle((400, 200, 620, 640), fill=255)
    for x in (400, 570):
        draw.rectangle((x, 600, x + 50, 940), fill=255)
    return np.asarray(image) > 0


class Concept(unittest.TestCase):
    def failed(self, **views):
        good = dict(front=front(), back=front(), left=side(), right=side()[:, ::-1])
        return {r["check"] for r in concept.check(good | views, LIMITS) if not r["ok"]}

    def test_good(self):
        self.assertEqual(self.failed(), set())

    def test_each_defect(self):
        block = front()
        block[600:940, 400:620] = True
        self.assertEqual(self.failed(front=block), {"Khe chân"})
        self.assertIn("Hai bên đối xứng", self.failed(right=side()))
        self.assertIn("Chỗ ngồi", self.failed(left=side(cantle=250), right=side(cantle=250)[:, ::-1]))
        stuck = side()
        stuck[600:810, 790:940] = True
        self.assertIn("Đuôi rời chân", self.failed(left=stuck, right=stuck[:, ::-1]))
        small = np.asarray(Image.fromarray(front()).resize((800, 800)))
        self.assertIn("Cùng tỉ lệ", self.failed(back=np.pad(small, 112)))


class Plan(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        base = self.root / plan.ROOT
        (base / "Baseline3D").mkdir(parents=True)
        (base / "Baseline3D/actions.json").write_text(json.dumps({"actions": {"RideRun": 1, "RideWalk": 1}}))
        for name, kind in (("horse01", "ngua"), ("horse22", "ho"), ("horse05", None)):
            (base / "Horse" / name).mkdir(parents=True)
            if kind:
                (base / "Horse" / name / "model.yml").write_text(f"species: {kind}\n")

    def run_plan(self, *names):
        return plan.plan(self.root, [f"CharacterActionSet/Rider/{n}" for n in names])

    def test_scope(self):
        both = ["RideRun", "RideWalk"]
        self.assertEqual(self.run_plan("Horse/horse05/concept/front.png"), (["horse05"], [], {}))
        self.assertEqual(self.run_plan("Horse/horse01/rig.yml"), ([], ["horse01"], {"horse01": both}))
        self.assertEqual(self.run_plan("Horse/horse01/actions/RideWalk.action.yml"), ([], [], {"horse01": ["RideWalk"]}))
        self.assertEqual(self.run_plan("Baseline3D/ngua/actions/RideRun.action.yml"), ([], [], {"horse01": ["RideRun"]}))
        self.assertEqual(self.run_plan("Baseline3D/ho/skeleton.yml"), ([], ["horse22"], {"horse22": both}))
        self.assertEqual(self.run_plan("README.md", "Baseline3D/tolerances.yml"), ([], [], {}))


class Packs(unittest.TestCase):
    def test_compose_order_and_time(self):
        red, blue = np.zeros((1, 8, 320, 320, 4), np.uint8), np.zeros((2, 8, 320, 320, 4), np.uint8)
        red[..., 10, 10, :] = 255, 0, 0, 255
        blue[1, :, 10, 10] = 0, 0, 255, 255
        at = lambda order, frame: packs.compose({12: red, 5: blue}, order, frame, 4, 0).getpixel((10, 10))
        self.assertEqual(at([12, 5], 0), (255, 0, 0, 255))
        self.assertEqual(at([12, 5], 3), (0, 0, 255, 255))
        self.assertEqual(at([5, 12], 3), (255, 0, 0, 255))


class Black(unittest.TestCase):
    def test_black_patch(self):
        layer = np.zeros((1, 8, packs.SIZE, packs.SIZE, 4), np.uint8)
        layer[:, :, 100:200, 100:200] = 200, 60, 20, 255
        layer[:, :, 100:102, 100:200, :3] = 0  # viền vẽ màu đen không tính là lỗi
        order = [[[12]]] * 8
        self.assertTrue(build.black({12: layer}, order)["ok"])
        layer[0, 2, 120:160, 120:160, :3] = 0
        row = build.black({12: layer}, order)
        self.assertEqual((row["ok"], row["frames"]), (False, ["W/0"]))


if __name__ == "__main__":
    unittest.main()
