import unittest
from review import summary, span_text


class ReviewTest(unittest.TestCase):
    def test_no_geometry(self):
        data = dict(
            asset="armor00", status="PASS", seconds=1, errors=[], scope="bundles"
        )
        self.assertNotIn("Lộ nền", " ".join(summary(data, self.fail)))

    def test_one_end(self):
        for k in ("head", "hand.L", "shoe.R"):
            s = dict(start=-0.03, end=0.001, title="Vùng", delta=0.031, percent=10)
            label, note = span_text(k, s, 0.012)
            self.assertIn("10,0%", label)
            self.assertIn("trái", note)

    def test_more_than_twelve(self):
        errors = [
            dict(
                severity="BLOCK",
                id="ID" + str(i),
                region="arm",
                file="rig.yml",
                hint="Xem weight",
            )
            for i in range(15)
        ]
        data = dict(
            asset="armor01", status="FAIL", seconds=1, errors=errors, scope="full"
        )
        self.assertIn("ID14", " ".join(summary(data, self.fail)))

    def test_focus_is_from_report(self):
        data = dict(
            asset="armor03",
            preview={"rig": True, "gif": True},
            status="PASS",
            seconds=1,
            errors=[],
            scope="parts",
            review=dict(
                pose="T-pose",
                joints={},
                spans={},
                limits={"surface": 0.012, "join": 0.015, "swap_p95": 0.012},
                focus=[],
            ),
        )
        self.assertNotIn("Lộ nền khi ghép", " ".join(summary(data, str)))
        data["preview"] = {"rig": True, "gif": False}
        text = " ".join(summary(data, lambda name: "!" + name))
        self.assertIn("!skeleton", text)
        self.assertIn("Chưa dựng được GIF", text)
        self.assertIn("PASS", text)
        data["preview"]["gif"] = True
        data["review"]["focus"].append({"title": "Cổ tay trái"})
        result = " ".join(summary(data, lambda name: "![" + name + "]"))
        self.assertIn("Lộ nền khi ghép · cổ tay trái", result)
        self.assertIn("![compare]", result)
        self.assertIn("03 suit", result)
        self.assertLess(result.index("![skeleton]"), result.index("![stand]"))
        self.assertLess(result.index("![stand]"), result.index("![compare]"))
        data["status"] = "FAIL"
        self.assertIn("![stand]", " ".join(summary(data, lambda k: "![" + k + "]")))
        self.assertIn("T-pose", result)
        self.assertIn("FreeNormalStand", result)
        self.assertNotIn("cổ tay phải", result)
