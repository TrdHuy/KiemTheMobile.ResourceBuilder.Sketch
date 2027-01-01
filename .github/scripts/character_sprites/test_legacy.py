"""Kiểm thử không cần truy cập kho resource."""
import copy
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image

import legacy
from legacy_gif import atlas
from legacy_profile import CONFIG, DIRECTIONS, character, profiles


class TestLegacy(unittest.TestCase):
    def test_inventory(self):
        catalog = profiles()
        self.assertEqual(len(catalog), 46)
        for action in catalog:
            with self.subTest(action=action):
                p = character(action, "Male")
                expected = next((v for k, v in {
                    "MeleeW": "danshoujian01", "RangeW": "changqiang01",
                    "DoubleW": "shuangchui01",
                }.items() if action.startswith(k)), "kongshou")
                self.assertEqual(p["groups"][2]["path"].split("/")[-1], expected)
                self.assertEqual("HORSEFONT" in p["roles"], action.startswith("Ride"))
                self.assertEqual(len(p["directions"]), 8)

    def test_pr59(self):
        manifest = {"groups": [{"path": "CharacterActionSet/Male/Weapon/kongshou"}]}
        meta = character("MeleeWFightStand", "Male", manifest=manifest)
        self.assertTrue(meta["groups"][2]["path"].endswith("/danshoujian01"))
        self.assertTrue(manifest["groups"][0]["path"].endswith("/kongshou"))

    def test_options(self):
        p = character("RideRun", "Female", options={"horse": None, "mantle": "mantle01"})
        self.assertNotIn("HAIR", p["roles"])
        self.assertNotIn("HORSEMID", p["roles"])
        self.assertIn("MANTLE", p["roles"])
        self.assertTrue(p["groups"][-1]["path"].endswith("Female/Mantle/mantle01"))
        self.assertNotIn("WEPLEFT", character("RangeWCut", "Male")["roles"])
        self.assertIn("WEPLEFT", character("RangeWRun", "Male")["roles"])

    def test_overrides(self):
        with patch.dict(CONFIG["overrides"], {"FreeRun": {"helm": "helm02"}}):
            self.assertTrue(character("FreeRun", "Male")["groups"][1]["path"].endswith("/helm02"))
            self.assertTrue(character("FreeWalk", "Male")["groups"][1]["path"].endswith("/helm00"))
        cfg = copy.deepcopy(CONFIG)
        cfg["groups"].append(cfg["groups"][0])
        with self.assertRaises(ValueError):
            profiles(cfg)
        with self.assertRaises(ValueError):
            character("MeleeWUnknown", "Male")
        with self.assertRaises(ValueError):
            character("FreeDie", "Male", options={"weapon": "../bad"})

    def test_incomplete(self):
        p = character("FreeRun", "Male")
        with self.assertRaises(legacy.Missing):
            legacy.resolve({}, p)
        index = {p["groups"][0]["path"]+"/FreeRun_0.unity3d": [("a", "1"), ("b", "2")]}
        with self.assertRaisesRegex(ValueError, "Trùng"):
            legacy.resolve(index, p)
        p["directions"] = DIRECTIONS[::-1]
        with self.assertRaisesRegex(ValueError, "hướng"):
            legacy.compose(p, [], None)

    def test_gif(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "test.gif"
            frames = [{d: Image.new("RGBA", (8, 8), color) for d in DIRECTIONS}
                      for color in ("red", "blue", "green")]
            for loop in (True, False):
                self.assertEqual(sum(atlas(out, frames, 100, loop)), 100)
            frames[1]["W"] = Image.new("RGBA", (8, 8))
            with self.assertRaisesRegex(ValueError, "trống"):
                atlas(out, frames, 100, False)


class TestSprites(unittest.TestCase):
    def test_layers_and_pivot(self):
        from types import SimpleNamespace as NS
        p = character("RideRun", "Male")
        p.update(roles=["BODY", "HORSEMID"], canvas=[8, 8])
        entries = [dict(direction=d, layers=p["roles"]) for d in DIRECTIONS]
        def sprite(role, color):
            item = NS(m_Name=role+"_0000", m_PixelsToUnits=100,
                      image=Image.new("RGBA", (2, 2), color), m_Pivot=NS(x=-1, y=-1))
            return NS(type=NS(name="Sprite"), read=lambda: item)
        objects = [sprite("BODY", "red"), sprite("HORSEMID", "green")]
        sorter = NS(order=lambda action, direction, frame: p["roles"][::1 if direction else -1])
        with patch.object(legacy, "load_bundle", return_value=b""), patch.object(
                legacy.UnityPy, "load", return_value=NS(objects=objects)):
            boards, padding = legacy.compose(p, entries, sorter)
            self.assertEqual(padding, (0, 0))
            self.assertEqual(boards[0]["S"].getpixel((2, 4)), (255, 0, 0, 255))
            self.assertEqual(boards[0]["W"].getpixel((2, 4)), (0, 128, 0, 255))
            objects[0].read().m_Pivot.x = float("nan")
            with self.assertRaisesRegex(ValueError, "Pivot"):
                legacy.compose(p, entries, sorter)
            objects.pop(0)
            with self.assertRaisesRegex(legacy.Missing, "BODY"):
                legacy.compose(p, entries, sorter)
            objects.append(objects[0])
            with self.assertRaisesRegex(ValueError, "trùng"):
                legacy.compose(p, entries, sorter)

    def test_closed_helm_without_hair(self):
        from types import SimpleNamespace as NS
        p = character("RideRun", "Male")
        p.update(roles=["HEAD", "HAIR"], canvas=[8, 8])
        entries = [dict(direction=d, layers=p["roles"]) for d in DIRECTIONS]
        def sprite(role):
            item = NS(m_Name=role+"_0000", m_PixelsToUnits=100,
                      image=Image.new("RGBA", (2, 2), "red"), m_Pivot=NS(x=-1, y=-1))
            return NS(type=NS(name="Sprite"), read=lambda: item)
        objects = [sprite("HEAD")]
        sorter = NS(order=lambda action, direction, frame: p["roles"])
        with patch.object(legacy, "load_bundle", return_value=b""), patch.object(
                legacy.UnityPy, "load", return_value=NS(objects=objects)):
            boards, _ = legacy.compose(p, entries, sorter)
            self.assertEqual(boards[0]["S"].getpixel((2, 4)), (255, 0, 0, 255))
            objects[:] = [sprite("HAIR")]
            with self.assertRaisesRegex(legacy.Missing, "HEAD"):
                legacy.compose(p, entries, sorter)
