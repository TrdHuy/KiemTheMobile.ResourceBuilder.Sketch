"""Kiểm thử không cần truy cập kho resource."""
import copy
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image, ImageDraw

from compare_preview import comparison_tiles, relative_box
from package import client_anchor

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


class TestClientAnchor(unittest.TestCase):
    def test_canvas_padding(self):
        self.assertEqual(client_anchor([320, 240]), [0, 240])
        self.assertEqual(client_anchor([320, 288]), [0, 264])
        self.assertEqual(client_anchor([360, 300]), [20, 270])
        for canvas in ([319, 240], [320, 241], [320, 239]):
            with self.subTest(canvas=canvas), self.assertRaises(ValueError):
                client_anchor(canvas)

    def test_comparison_uses_import_pivot(self):
        # Hai silhouette giống nhau trong hệ Client, nhưng có padding khác nhau.
        # Canvas Legacy 320x288: pivot (0,264). A3 360x300: pivot (20,270).
        legacy_tile = Image.new("RGBA", (320, 288))
        ImageDraw.Draw(legacy_tile).rectangle((130, 180, 145, 200), fill="red")
        a3_tile = Image.new("RGBA", (360, 300))
        ImageDraw.Draw(a3_tile).rectangle((150, 186, 165, 206), fill="red")
        meta = {
            "canvas": [360, 300],
            "directions": ["S"],
            "frames": [0],
            "cells": [{"rect": [0, 0, 360, 300], "local_frame": 0, "direction": "S"}],
            "import_settings": {"pivot_normalized": [20/360, 30/300]},
        }
        legacy_frames = [{"S": legacy_tile}]
        def boxes():
            frames, anchors = comparison_tiles(meta, legacy_frames, a3_tile, (0, 24))
            return [relative_box(f[0]["S"].getchannel("A").getbbox(), a)
                    for f, a in zip(frames, anchors)]
        expected = boxes()
        self.assertEqual(expected[0], expected[1])
        # Pivot cũ (0,0) phải lộ sai lệch, không được căn theo silhouette.
        meta["import_settings"]["pivot_normalized"] = [0, 0]
        old = boxes()
        self.assertEqual(old[0], expected[0])
        self.assertEqual(old[1], (expected[1][0]+20, expected[1][1]-30,
                                  expected[1][2]+20, expected[1][3]-30))

    def test_render_uses_legacy_profile_canvas(self):
        from types import SimpleNamespace as NS
        meta = {"canvas": [320, 288]}
        profile = {"canvas": [320, 240]}
        boards = [{"S": Image.new("RGBA", (320, 288))}]
        with patch.object(legacy, "compose", return_value=(boards, (0, 24))) as compose, \
                patch.object(legacy, "save_comparison") as comparison:
            self.assertEqual(legacy.render(meta, profile, [], None, None, "out.gif"), 1)
            compose.assert_called_once_with(profile, [], None, None)
            comparison.assert_called_once_with("out.gif", meta, boards, None, (0, 24))
