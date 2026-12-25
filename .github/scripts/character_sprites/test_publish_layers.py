"""Comment sprite đọc đúng các lớp có trong ZIP, chỉ cho phép vắng HAIR."""
import io
from pathlib import Path
import tempfile
import unittest
from zipfile import ZipFile

from PIL import Image

import publish


class PublishLayerTests(unittest.TestCase):
    def read(self, roles):
        meta = dict(client_action="FreeNormalStand", frames=[1, 2], cell_duration_ms=100, roles=roles,
                    cells=[dict(rect=[0, 0, 4, 4]), dict(rect=[4, 0, 4, 4])])
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "a.zip"
            with ZipFile(path, "w") as package:
                gif = io.BytesIO()
                pages = [Image.new("RGB", (8, 4), color) for color in ("red", "blue")]
                pages[0].save(gif, "GIF", save_all=True, append_images=pages[1:], duration=[100, 100])
                package.writestr("preview/FreeNormalStand.gif", gif.getvalue())
                for role in ("combined", *roles):
                    png = io.BytesIO()
                    Image.new("RGBA", (8, 4)).save(png, "PNG")
                    package.writestr(f"sprites/{role}.png", png.getvalue())
            return [name for name, _ in publish.previews(path, meta)]

    def test_hair_may_be_absent(self):
        roles = [r for r in publish.LAYERS if r != "HAIR"]
        self.assertEqual(self.read(roles)[2:], [f"sprites/{r}.png" for r in roles])
        self.assertIn("sprites/HAIR.png", self.read(list(publish.LAYERS)))

    def test_other_layers_are_required(self):
        with self.assertRaises(ValueError):
            self.read([r for r in publish.LAYERS if r != "HEAD"])


if __name__ == "__main__":
    unittest.main()
