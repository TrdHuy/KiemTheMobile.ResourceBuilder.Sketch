"""Chỉ đính PNG của báo cáo, cùng nội dung với tệp đã lưu ở artifact."""

from importlib.util import module_from_spec, spec_from_file_location
from pathlib import Path
import io
import re


def upload(folder, name):
    from PIL import Image

    if not re.fullmatch(
        r"compare|head|(?:hand|shoe)\.[LR]|join-(?:neck|(?:wrist|shoulder)\.[LR])", name
    ):
        raise ValueError("Tên ảnh không hợp lệ")
    path = folder / (name + ".png")
    if path.is_symlink() or not 0 < path.stat().st_size <= 10 * 1024**2:
        raise ValueError("Tệp ảnh không hợp lệ")
    raw = path.read_bytes()
    with Image.open(io.BytesIO(raw)) as img:
        if img.format != "PNG" or max(img.size) > 2048:
            raise ValueError("Sai loại hoặc cỡ ảnh")
        img.verify()
    spec = spec_from_file_location(
        "sprite_publish",
        Path(__file__).resolve().parents[1] / "character_sprites/publish.py",
    )
    module = module_from_spec(spec)
    spec.loader.exec_module(module)
    return module.attachment(path.name, raw)
