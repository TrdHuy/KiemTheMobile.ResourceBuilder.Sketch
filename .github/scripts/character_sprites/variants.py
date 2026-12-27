"""Tên và phụ thuộc của hai loại ZIP. Dùng được trên runner chỉ có Python chuẩn."""

import os
from pathlib import Path
import re

ADAPTER_REVISION = "889f82fd3a1dce739b5b7b07cdce1fb2a0fead1f"


def base_adapter(shared):
    """Tệp adapter của model được kế thừa qua khóa base, hoặc None."""
    match = re.search(r"^base:[ \t]*([A-Za-z0-9_-]+)[ \t]*(?:#.*)?$", shared.read_text(encoding="utf-8"), re.M)
    if not match:
        return None
    base = shared.parent.with_name(match[1]) / shared.name
    if not base.is_file():
        raise ValueError(f"Thiếu {base} cho {shared}")
    return base


def adapter_files(model, action):
    """Tệp adapter của action: của model, của model gốc nếu có kế thừa, rồi tệp căn dáng."""
    shared = model.with_name("legacy-adapter.yml")
    name = f"actions/{action}.legacy-adapter.yml"
    if not shared.is_file():
        if (model.parent / name).exists():
            raise ValueError(f"Thiếu {shared} cho {model.parent / name}")
        return []
    base = base_adapter(shared)
    files = [shared, base] if base else [shared]
    for file in list(files):
        # Tệp riêng của model thay hẳn tệp cùng tên của model gốc.
        if (file.parent / name).is_file():
            return [*files, file.parent / name]
    return files


def config_key(path, model):
    """Tên tệp cấu hình ghi trong ZIP, tính từ thư mục model. Tệp kế thừa bắt đầu bằng ../"""
    return Path(os.path.relpath(path, model.parent)).as_posix()


def variant(model, action, mode="auto"):
    if mode == "a3":
        return mode
    if mode not in ("auto", "legacy"):
        raise ValueError(f"Chế độ sprite không hợp lệ: {mode}")
    if adapter_files(model, action):
        return "legacy"
    if mode == "legacy":
        raise ValueError(f"{model.parent.name} chưa có adapter Legacy")
    return "a3"
