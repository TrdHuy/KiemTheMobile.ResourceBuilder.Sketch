"""Tên và phụ thuộc của hai loại ZIP. Dùng được trên runner chỉ có Python chuẩn."""

import os
from pathlib import Path
import re

ADAPTER_REVISION = "9629379c2ae2fb94a6d461e08c8b907b7c33ad79"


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
    """Tệp adapter của action: của model, của model gốc nếu có kế thừa, rồi tệp căn dáng và tệp được tham chiếu."""
    shared = model.with_name("legacy-adapter.yml")
    name = f"actions/{action}.legacy-adapter.yml"
    if not shared.is_file():
        if (model.parent / name).exists():
            raise ValueError(f"Thiếu {shared} cho {model.parent / name}")
        return []
    base = base_adapter(shared)
    pose = model.parent / name
    if not base:
        return [shared, pose] if pose.is_file() else [shared]
    if not pose.is_file():
        raise ValueError(f"{model.parent.name} thiếu {name}. Thêm tệp tham chiếu hoặc tệp riêng")
    # Tệp tham chiếu kéo theo tệp của model gốc. Nội dung do legacy_adapter.py kiểm khi dựng.
    if not re.search(r"^source:", pose.read_text(encoding="utf-8"), re.M):
        return [shared, base, pose]
    target = base.parent / name
    if not target.is_file():
        raise ValueError(f"{model.parent.name}/{name} trỏ tới tệp không có ở {base.parent.name}")
    return [shared, base, pose, target]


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
