"""Đọc nguồn đang dùng; manifest trước khi hỗ trợ raw mặc định dùng BANG."""


def selected(info):
    release = info["release"]
    kind = release.get("active", "bang")
    if kind == "bang":
        return kind, release["bang_parts"], info["render"]["config"]
    if kind == "raw":
        return kind, release["raw"], info["render"]["raw_config"]
    raise ValueError("Loại model chưa hỗ trợ: " + str(kind))
