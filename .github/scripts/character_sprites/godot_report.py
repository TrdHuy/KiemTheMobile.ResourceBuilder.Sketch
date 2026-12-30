"""Phần "Cấu trúc thay đổi" trong mô tả PR sang Client.Resources_001.

PR có hàng nghìn file ZIP nên trang Files changed của GitHub không hiện hết và không mở được. Phần này nêu cây thư mục,
mỗi thư mục đổi gì, và bên trong một gói khác trước ra sao. Mọi số liệu lấy từ cả nhánh PR so với nhánh gốc.
"""
from collections import Counter, defaultdict
import io
import json
from zipfile import ZipFile

KINDS = {"Armor": "Thân, tay, chân", "Helm": "Đầu, tóc", "Weapon": "Bàn tay hoặc vũ khí", "Mantle": "Áo choàng", "Horse": "Ngựa"}
FIXED = {"base": "Bộ áo mặc định ghép sẵn và danh mục mã băm", "astc4x4/base": "Bản ASTC của bộ áo mặc định",
         "index": "Chỉ mục trỏ tới các gói", "": "Tài liệu ở thư mục gốc"}


def purpose(folder, paths):
    if folder in FIXED:
        return FIXED[folder]
    kind = next((text for name, text in KINDS.items() if f"/{name}/" in folder), "Gói hình")
    actions = {path.rsplit("/", 1)[1].rsplit("_", 1)[0] for path in paths}
    directions = {path.rsplit("_", 1)[1] for path in paths if "_" in path}
    return f"{kind}: {len(actions)} động tác × {len(directions)} hướng, bản {'ASTC 4x4' if folder.startswith('astc4x4/') else 'PNG'}"


def diagram(folders):
    """Cây thư mục, thư mục chỉ có một nhánh con thì viết gộp một dòng."""
    root = {}
    for folder in folders:
        node = root
        for part in folder.split("/") if folder else ["(thư mục gốc)"]:
            node = node.setdefault(part, {})
        node[None] = folders[folder]
    lines = []

    def walk(node, indent):
        items = [(name, child) for name, child in sorted(node.items(), key=lambda item: item[0] or "") if name is not None]
        for i, (name, child) in enumerate(items):
            while len(child) == 1 and None not in child:
                (part, child), = child.items()
                name += "/" + part
            last = i == len(items) - 1
            lines.append(f"{indent}{'└─ ' if last else '├─ '}{name}/" + (f"  {child[None]} file" if None in child else ""))
            walk(child, indent + ("   " if last else "│  "))
    walk(root, "")
    return "\n".join(lines)


def describe(data):
    with ZipFile(io.BytesIO(data)) as package:
        names = sorted(package.namelist())
        size = json.loads(package.read("texture.json")) if "texture.json" in names else None
        rows = json.loads(package.read("parts.json")) if "parts.json" in names else []
    atlas = f"{size['width']} × {size['height']}" if size else "không ghi"
    layers = ", ".join(map(str, sorted({row[1] for row in rows}))) or "không ghi"
    return [", ".join(f"`{name}`" for name in names), atlas, str(len(rows)) if rows else "không ghi", layers, f"{len(data) / 1024:.1f} KiB"]


def structure(target, commit, branch, repo):
    target.fetch(target.base)
    before = target.listing(target.git("merge-base", target.parent, commit).decode().strip())
    after = target.listing(commit)
    paths = sorted(p for p in before.keys() | after.keys() if before.get(p) != after.get(p))
    folders = defaultdict(list)
    for path in paths:
        folders[path.rpartition("/")[0]].append(path)
    state = lambda path: "thêm" if path not in before else "xóa" if path not in after else "sửa"
    lines = [f"## Cấu trúc thay đổi: {len(paths)} file trong {len(folders)} thư mục", "", "```text",
             diagram({folder: len(rows) for folder, rows in folders.items()}), "```", "",
             "| Folder path | Số file | Mục đích thay đổi |", "|---|---|---|"]
    for folder, rows in folders.items():
        count = Counter(map(state, rows))
        text = ", ".join(f"{n} {name}" for name, n in sorted(count.items()))
        link = f"[`{folder or 'thư mục gốc'}`](https://github.com/{repo}/tree/{branch}/{folder})"
        lines.append(f"| {link} | {text} | {purpose(folder, rows)} |")
    top = lambda tree: {path.split("/")[0] for path in tree if "/" in path}
    untouched = sorted(top(after) - top(paths))
    if untouched:
        lines += ["", "Không đụng tới: " + ", ".join(f"`{name}/`" for name in untouched) + "."]
    sample = next((p for p in paths if p.startswith("character/") and state(p) == "sửa"), None)
    if sample:
        target.load([sample], before)
        target.load([sample], after)
        old, new = (describe(target.known[tree[sample]]) for tree in (before, after))
        lines += ["", f"**Bên trong một gói**, ví dụ `{sample}`:", "", "| | Trước | Sau |", "|---|---|---|"]
        lines += [f"| {name} | {a} | {b} |" for name, a, b in zip(
            ("File trong ZIP", "Cỡ atlas (px)", "Số mảnh hình", "Mã lớp", "Dung lượng"), old, new)]
    return "\n".join(lines)
