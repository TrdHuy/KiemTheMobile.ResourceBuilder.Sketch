import unittest
from select_models import PREFIX, select


class TestRoute(unittest.TestCase):
    def test_diff(self):
        a = PREFIX + "armor01/"
        self.assertFalse(select([a + "concept/front.png"]))
        self.assertEqual(select([a + "parts.json"])["armor01"]["scope"], "parts")
        clips = [a + "actions/Foo.action.yml", a + "actions/Foo.render.json"]
        self.assertFalse(select(clips))
        self.assertEqual(
            select([a + "model.yml", *clips]), {"armor01": {"scope": "full"}}
        )
        self.assertEqual(
            select([a + "rig.yml", a + "bundle-groups.json"])["armor01"]["scope"],
            "full",
        )
        with self.assertRaises(ValueError):
            select(
                [a + "model.yml", "CharacterActionSet/Male/Baseline3D/tolerances.yml"]
            )

    def test_gate_change_exercises_mixed_outfits(self):
        self.assertEqual(
            select([".github/workflows/model-qa.yml"]),
            {"armor00": {"scope": "full"}, "armor01": {"scope": "full"}},
        )
