import unittest
from select_models import PREFIX, select


class TestRoute(unittest.TestCase):
    def test_diff(self):
        a = PREFIX + "armor01/"
        self.assertFalse(select([a + "concept/front.png"]))
        self.assertEqual(select([a + "parts.json"])["armor01"]["scope"], "parts")
        self.assertEqual(
            select([a + "actions/Foo.action.yml", a + "actions/Foo.render.json"])[
                "armor01"
            ]["actions"],
            ["Foo"],
        )
        self.assertEqual(
            select([a + "rig.yml", a + "bundle-groups.json"])["armor01"]["scope"],
            "full",
        )
        with self.assertRaises(ValueError):
            select(
                [a + "model.yml", "CharacterActionSet/Male/Baseline3D/tolerances.yml"]
            )
