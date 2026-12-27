"""Tên và phụ thuộc của hai loại ZIP. Dùng được trên runner chỉ có Python chuẩn."""

ADAPTER_REVISION = "00a7cbeb7f2365d70b72769e7157881917fb51b2"


def adapter_files(model, action):
    shared = model.with_name("legacy-adapter.yml")
    pose = model.parent / "actions" / f"{action}.legacy-adapter.yml"
    if not shared.is_file():
        if pose.exists():
            raise ValueError(f"Thiếu {shared} cho {pose}")
        return []
    return [shared, pose] if pose.is_file() else [shared]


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
