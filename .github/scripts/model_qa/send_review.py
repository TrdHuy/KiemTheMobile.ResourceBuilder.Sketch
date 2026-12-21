"""Chỉ đính PNG và GIF của báo cáo, cùng nội dung với tệp đã lưu ở artifact."""

from importlib.util import module_from_spec, spec_from_file_location
from pathlib import Path
import io
import re


def upload(folder, name):
    from PIL import Image

    if not re.fullmatch(
        r"skeleton|stand|compare|head|(?:hand|shoe)\.[LR]|join-(?:neck|(?:wrist|shoulder)\.[LR])",
        name,
    ):
        raise ValueError("Tên ảnh không hợp lệ")
    suffix = ".gif" if name == "stand" else ".png"
    path = folder / (name + suffix)
    if path.is_symlink() or not 0 < path.stat().st_size <= 10 * 1024**2:
        raise ValueError("Tệp ảnh không hợp lệ")
    raw = path.read_bytes()
    with Image.open(io.BytesIO(raw)) as img:
        if img.format != ("GIF" if name == "stand" else "PNG") or max(img.size) > 2048:
            raise ValueError("Sai loại hoặc cỡ ảnh")
        if name == "stand":
            if img.n_frames != 10 or img.info.get("loop") != 0:
                raise ValueError("Sai cấu trúc GIF")
            for i in range(10):
                img.seek(i)
                img.load()
                if img.info.get("duration") != 100:
                    raise ValueError("Sai thời lượng GIF")
        else:
            img.verify()
    spec = spec_from_file_location(
        "sprite_publish",
        Path(__file__).resolve().parents[1] / "character_sprites/publish.py",
    )
    module = module_from_spec(spec)
    spec.loader.exec_module(module)
    return module.attachment(path.name, raw)
