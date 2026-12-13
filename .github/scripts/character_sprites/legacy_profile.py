"""Cấu hình chỉ áp dụng khi đọc Legacy, độc lập với ZIP A3."""
import json
from pathlib import Path
import re

CONFIG = json.loads(Path(__file__).with_name("legacy.json").read_text())
LAYERS = {
    "Armor": ["BODY", "LEFTHAND", "RIGHTHAND"],
    "Helm": ["HEAD", "HAIR"],
    "Weapon": ["WEPLEFT", "WEPRIGHT"],
    "Mantle": ["MANTLE"],
    "Rider": ["HORSEFONT", "HORSEMID", "HORSEBACK"],
}
HORSE_IDS = {"HORSEFONT": 12, "HORSEMID": 13, "HORSEBACK": 14}
DIRECTIONS = "S SW W NW N NE E SE".split()
BASE_CANVAS = (320, 240)


def profiles(config=CONFIG):
    result = {}
    for group in config["groups"]:
        for suffix in group["actions"]:
            name = group["prefix"] + suffix
            if name in result:
                raise ValueError(f"Action trùng nhóm: {name}")
            parts = {k: v for k, v in group.items() if k not in ("prefix", "actions")}
            result[name] = config["defaults"] | parts
    if config["overrides"].keys() - result.keys():
        raise ValueError("Override không có action")
    return result


def character(action, sex, *, options=None, manifest=None):
    if sex not in ("Male", "Female"):
        raise ValueError(f"Giới tính không hợp lệ: {sex}")
    catalog = profiles()
    if action not in catalog:
        raise ValueError(f"Chưa có mapping Legacy: {action}")
    parts = catalog[action].copy()
    if manifest:
        # Giữ đúng áo và đầu của asset đang build, chỉ thay trang bị tham chiếu.
        for entry in manifest["groups"]:
            path = Path(entry["path"])
            if path.parent.name in ("Armor", "Helm"):
                parts[path.parent.name.lower()] = path.name
    parts.update(CONFIG["overrides"].get(action, {}))
    parts.update(options or {})
    if set(parts) != {"armor", "helm", "weapon", "mantle", "horse"}:
        raise ValueError("Sai nhóm trang bị Legacy")
    groups = []
    for kind, layers in LAYERS.items():
        key = "horse" if kind == "Rider" else kind.lower()
        name = parts[key]
        if name is None and key in ("mantle", "horse"):
            continue
        if not isinstance(name, str) or not re.fullmatch(r"[a-zA-Z0-9_-]+", name):
            raise ValueError(f"ID không hợp lệ: {key}")
        folder = "Rider" if key == "horse" else f"{sex}/{kind}"
        exceptions = CONFIG["layer_exceptions"].get(f"{folder}/{name}", {})
        layers = exceptions.get(action, exceptions.get("*", layers))
        groups.append(dict(path=f"CharacterActionSet/{folder}/{name}", layers=layers))
    return dict(client_action=action, sex=sex, directions=DIRECTIONS, canvas=list(BASE_CANVAS),
                groups=groups, roles=[role for g in groups for role in g["layers"]])


def client_sorter(designer, sex):
    import sys
    sys.path.insert(0, str(designer.resolve() / ".agents/skills/agent-designer/layers"))
    import client_sort
    # Bổ sung ID của CharacterAnimation2D, dùng nguyên GetLayer.
    client_sort.IDS.update(HORSE_IDS)
    return client_sort.LayerSort(None, sex)
