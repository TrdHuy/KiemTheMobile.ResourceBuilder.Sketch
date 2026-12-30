"""Đi hết đường từ ZIP render hoặc gói cũ tới nhánh PR, trên một repo Resources giả. GitHub API được thay bằng một danh sách PR."""
import argparse
import io
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest import mock
from zipfile import ZipFile

from PIL import Image

import godot_export as export
import bundle
from test_godot_export import ASTCENC, old_pack

REPO = "a/b"
ARMOR, HANDS, HELM, SWORD = "Male/Armor/armor00", "Male/Weapon/kongshou", "Male/Helm/helm00", "Female/Weapon/kiem"
LAYERS = {ARMOR: {"BODY": 5, "LEFTHAND": 6}, HANDS: {"WEPLEFT": 8}, HELM: {"HEAD": 0}, SWORD: {"WEPLEFT": 8}}
DIRECTIONS = "S SW W NW N NE E SE".split()
README = "# Gói\n\n| Thư mục | Nội dung | Unity |\n|---|---|---|\n| `character/` | Nhân vật | |\n| `base/` | Gói chính | |\n"


def picture(color, seed=0):
    """Hình 12 x 20 có chuyển màu và góc trong suốt."""
    image = Image.new("RGBA", (12, 20), color)
    for x in range(12):
        for y in range(20):
            r, g, b, a = image.getpixel((x, y))
            image.putpixel((x, y), ((r + 7 * x + seed) % 256, (g + 5 * y) % 256, b, 0 if x + y < 3 else a))
    return image


class Resources(unittest.TestCase):
    """Repo Resources giả: ba nhóm, hai action, mọi gói ở định dạng cũ."""

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root, self.pulls, self.texts, self.runs = Path(temp.name), [], [], 0
        self.model = self.root / "CharacterActionSet" / ARMOR / "model.yml"
        self.model.parent.mkdir(parents=True)
        (self.model.parent / "bundle-groups.json").write_text(json.dumps(
            [{"path": "CharacterActionSet/" + g, "layers": list(LAYERS[g])} for g in (ARMOR, HANDS)]))
        self.repo = self.root / "resources.git"
        subprocess.run(["git", "init", "-q", "--bare", "-b", "godot", self.repo], check=True)
        for name in ("uploadpack.allowFilter", "uploadpack.allowAnySHA1InWant"):
            self.git("config", name, "true")
        self.disk = self.root / "disk"
        subprocess.run(["git", "init", "-q", "-b", "godot", self.disk], check=True)
        files = {"README.md": README, "index/layers.json": json.dumps({"actions": {}, "order": {}})}
        for action in ("FreeRun", "FreeWalk"):
            table = {}
            for g, group in enumerate(LAYERS):
                for d in range(8):
                    path = f"character/{group}/{action}_{d}.zip"
                    table.setdefault(group, {})[str(d)] = path
                    files[path] = old_pack([[d * 2 + f, part, picture("maroon", g * 9 + d + f), -6, -60]
                                            for f in range(2) for part in LAYERS[group].values()])
            files[f"index/layers-{action}.json"] = json.dumps(table, indent=1)
        self.commit(files)

    def git(self, *args):
        return subprocess.run(["git", "--git-dir", self.repo, *args], check=True, stdout=subprocess.PIPE).stdout

    def pull(self, branch):
        return {"number": 1, "html_url": "https://pr", "title": "x: y", "base": {"repo": {"id": 1}},
                "head": {"ref": branch, "repo": {"full_name": REPO}}}

    def commit(self, files, branch="godot"):
        """Người khác đẩy thẳng lên một nhánh của repo giả."""
        git = lambda *a: subprocess.run(["git", "-C", self.disk, "-c", "user.name=t", "-c", "user.email=t@example.invalid", *a],
                                        check=True, stdout=subprocess.PIPE)
        if self.git("for-each-ref"):
            git("fetch", "-q", self.repo.as_uri(), "godot")
            git("checkout", "-q", "--detach", "FETCH_HEAD")
        for path, data in files.items():
            (self.disk / path).parent.mkdir(parents=True, exist_ok=True)
            (self.disk / path).write_bytes(data if isinstance(data, bytes) else data.encode())
        git("add", "-A")
        git("commit", "-qm", "đổi")
        git("push", "-q", self.repo.as_uri(), f"HEAD:refs/heads/{branch}")

    def gh(self, path, *args, body=None):
        if path.startswith(f"repos/{REPO}/pulls?"):
            return json.dumps(self.pulls).encode()
        if "body" in (body or {}):
            self.texts.append(body["body"])
        if path == f"repos/{REPO}/pulls":
            self.pulls.append({"number": len(self.pulls) + 1, "html_url": "https://pr", "title": body["title"],
                               "head": {"ref": body["head"], "repo": {"full_name": REPO}}, "base": {"repo": {"id": 1}}})
            return json.dumps(self.pulls[-1]).encode()
        return json.dumps(self.pulls[0]).encode()

    def merge(self, number=0):
        """Merge như nút trên GitHub: có đụng độ thì lỗi."""
        branch = self.pulls.pop(number)["head"]["ref"]
        tree = self.git("merge-tree", "--write-tree", "godot", branch).decode().strip()
        commit = self.git("-c", "user.name=t", "-c", "user.email=t@example.invalid", "commit-tree", tree, "-p", "godot", "-p", branch,
                          "-m", "merge").decode().strip()
        self.git("update-ref", "refs/heads/godot", commit)

    def tree(self, ref="godot"):
        return {line.split("\t")[1]: line.split()[2] for line in self.git("ls-tree", "-r", ref).decode().splitlines()}

    def read(self, path, ref="godot"):
        return self.git("show", f"{ref}:{path}")

    def changed(self, old, new):
        old, new = self.tree(old), self.tree(new)
        return {p for p in old.keys() | new.keys() if old.get(p) != new.get(p)}

    def packs(self, group, *actions):
        paths = {f"character/{group}/{a}_{d}.zip" for a in actions for d in range(8)}
        return paths | {"astc4x4/" + p for p in paths}

    def valid(self, ref="godot"):
        """Cây phát hành được: chỉ mục trỏ đúng các gói đang có, hai bản của mỗi gói khớp nhau, chưa bật ASTC."""
        tree = self.tree(ref)
        table = lambda name: json.loads(self.read(name, ref))
        self.assertNotIn("textures", table("index/layers.json"))
        used = set()
        for name in (n for n in tree if n.startswith("index/layers-")):
            astc = name.endswith(".astc4x4.json")
            action = name.removeprefix("index/layers-").split(".")[0]
            for group, row in table(name).items():
                self.assertEqual(row, {str(d): f"{'astc4x4/' if astc else ''}character/{group}/{action}_{d}.zip" for d in range(8)})
                used |= set(row.values())
        self.assertEqual(used, {p for p in tree if p.endswith(".zip")})
        for path in (p for p in tree if p.startswith("astc4x4/")):
            png, astc = bundle.read(self.read(path.removeprefix("astc4x4/"), ref)), bundle.read(self.read(path, ref))
            self.assertEqual((png.rows, png.size, png.meta["pixels"]), (astc.rows, astc.size, astc.meta["pixels"]))
            self.assertEqual((png.texture, astc.texture), ("clip.png", "clip.astc"))

    def art(self, path, ref="godot"):
        return [(f, p, image.size, image.tobytes(), dx, dy) for f, p, image, dx, dy in export.decode(self.read(path, ref))]

    def render(self, action, color):
        """ZIP 8 hướng như build-character-sprites tạo."""
        folder = self.root / f"sprites{self.runs}"
        folder.mkdir(exist_ok=True)
        sheet = Image.new("RGBA", (320 * 16, 240))
        for i in range(16):
            sheet.paste(picture(color, i), (320 * i + 150, 90))
        stream = io.BytesIO()
        sheet.save(stream, "PNG")
        roles = [*LAYERS[ARMOR], *LAYERS[HANDS]]
        cells = [{"direction": d, "local_frame": f, "client_frame": i * 2 + f, "rect": [320 * (i * 2 + f), 0, 320, 240],
                  "order": roles} for i, d in enumerate(DIRECTIONS) for f in range(2)]
        bundles = [{"path": f"CharacterActionSet/{g}/{action}_{i}.unity3d", "direction_id": i, "sprites": [
            {"name": f"{role}_{c['client_frame']:04d}", "sheet": f"sprites/{role}.png", "source_rect": c["rect"]}
            for role in LAYERS[g] for c in cells if c["direction"] == d]} for g in (ARMOR, HANDS) for i, d in enumerate(DIRECTIONS)]
        with ZipFile(folder / f"armor00-{action}-8dir.zip", "w") as package:
            package.writestr("manifest.json", json.dumps({
                "client_action": action, "frames": [1, 2], "directions": DIRECTIONS, "cells": cells, "bundles": bundles,
                "cell_duration_ms": 100, "provenance": {}}))
            for role in roles:
                package.writestr(f"sprites/{role}.png", stream.getvalue())
        return folder

    def export(self, **colors):
        """Chạy đúng lệnh export của CI."""
        self.runs += 1
        for action, color in colors.items():
            folder = self.render(action, color)
        with mock.patch.object(export, "gh", self.gh):
            export.export(argparse.Namespace(
                model=self.model, folders=["CharacterActionSet/" + ARMOR], sprites=folder, repo=REPO, url=self.repo.as_uri(),
                base="godot", work=self.root / f"work{self.runs}.git", sha="a" * 40, origin="https://ci", run=str(self.runs),
                skipped=[], no_preview=True, astcenc=ASTCENC))


class ExportDeliveryTests(Resources):
    def test_one_changed_action_changes_only_its_packs(self):
        self.export(FreeRun="navy", FreeWalk="navy")
        self.assertEqual(self.changed("godot", "sketch/male-armor00-1"), self.packs(ARMOR, "FreeRun", "FreeWalk") | {
            "README.md", "index/layers-FreeRun.astc4x4.json", "index/layers-FreeWalk.astc4x4.json"})
        self.merge()
        self.valid()
        self.export(FreeRun="navy", FreeWalk="olive")
        self.assertEqual(self.changed("godot", "sketch/male-armor00-2"), self.packs(ARMOR, "FreeWalk"))
        self.valid("sketch/male-armor00-2")
        self.merge()
        self.export(FreeRun="navy", FreeWalk="olive")
        self.assertEqual(self.pulls, [])

    def test_description_shows_the_whole_branch(self):
        """Mô tả nêu mọi thư mục của cả nhánh, kể cả phần do lượt trước đưa vào."""
        self.export(FreeRun="navy")
        self.assertIn(f"├─ astc4x4/character/{ARMOR}/  8 file", self.texts[0])
        self.assertIn(f"/tree/sketch/male-armor00-1/character/{ARMOR}) | 8 sửa | Thân, tay, chân: 1 động tác × 8 hướng, bản PNG |", self.texts[0])
        self.assertIn(f"[`astc4x4/character/{ARMOR}`]", self.texts[0])
        self.assertIn("| 8 thêm | Thân, tay, chân: 1 động tác × 8 hướng, bản ASTC 4x4 |", self.texts[0])
        self.assertIn(f"ví dụ `character/{ARMOR}/FreeRun_0.zip`", self.texts[0])
        self.texts.clear()
        self.export(FreeWalk="olive")
        whole, note = self.texts
        count = len(self.changed("godot", "sketch/male-armor00-1"))
        self.assertIn(f"## Cấu trúc thay đổi: {count} file", whole)
        self.assertIn("| 16 sửa | Thân, tay, chân: 2 động tác × 8 hướng, bản PNG |", whole)
        self.assertNotIn("Cấu trúc thay đổi", note)

    def test_unchanged_pack_is_not_encoded_again(self):
        self.export(FreeRun="navy")
        self.merge()
        tree = self.tree()
        rows = [[r[0], r[1], r[2], r[3], r[4]] for r in export.decode(self.read(f"character/{ARMOR}/FreeRun_3.zip"))]
        have = {"png": self.read(f"character/{ARMOR}/FreeRun_3.zip"), "astc4x4": self.read(f"astc4x4/character/{ARMOR}/FreeRun_3.zip")}
        with mock.patch("texture_compress.compress", side_effect=AssertionError("không được nén lại")):
            self.assertEqual(export.encode((rows, have, ASTCENC)), have)
        self.assertEqual(self.tree(), tree)

    def test_newer_format_stops_the_export(self):
        self.export(FreeRun="navy")
        self.merge()
        with mock.patch.object(bundle, "VERSION", 2):
            rows = export.decode(self.read(f"character/{ARMOR}/FreeRun_0.zip"))
            newer = export.encode((rows, {}, ASTCENC))
        self.commit({f"character/{ARMOR}/FreeRun_0.zip": newer["png"], f"astc4x4/character/{ARMOR}/FreeRun_0.zip": newer["astc4x4"]})
        with self.assertRaisesRegex(SystemExit, "FreeRun_0.zip: Gói có version 2"):
            self.export(FreeRun="olive")
        self.assertEqual(self.pulls, [])

    def test_open_pull_follows_the_base_branch(self):
        """PR khác cùng sửa chỉ mục và README đã merge trước: PR đang mở gộp được, không mất mục của bên nào."""
        self.export(FreeRun="navy")
        files, table = {}, {}
        for d in range(8):
            path = f"character/{HELM}/FreeRun_{d}.zip"
            packs = export.encode(([[d * 2 + f, 0, picture("teal", d + f), -6, -60] for f in range(2)], {}, ASTCENC))
            files |= {path: packs["png"], "astc4x4/" + path: packs["astc4x4"]}
            table[str(d)] = "astc4x4/" + path
        self.commit({**files, "index/layers-FreeRun.astc4x4.json": json.dumps({HELM: table}), "README.md": README + "\nGhi chú mới.\n"})
        with self.assertRaises(subprocess.CalledProcessError):
            self.merge()
        self.pulls = [self.pull("sketch/male-armor00-1")]
        self.export(FreeRun="navy")
        self.merge()
        self.valid()
        self.assertEqual(set(json.loads(self.read("index/layers-FreeRun.astc4x4.json"))), {ARMOR, HELM})
        text = self.read("README.md").decode()
        self.assertEqual((text.count("| `astc4x4/"), "Ghi chú mới." in text), (1, True))

    def test_old_pull_cannot_split_the_two_versions(self):
        """PR PNG mở từ trước khi có ASTC, như Resources#16: chỉ chạy lại một action thì phải dừng."""
        art = {f"character/{ARMOR}/{a}_{d}.zip": old_pack([[d * 2 + f, p, picture("olive", d), -6, -60] for f in range(2) for p in (5, 6)])
               for a in ("FreeRun", "FreeWalk") for d in range(8)}
        self.commit(art, "sketch/male-armor00-0")
        self.export(FreeRun="navy", FreeWalk="navy")
        self.merge()
        self.pulls = [self.pull("sketch/male-armor00-0")]
        with self.assertRaisesRegex(SystemExit, "8 gói PNG chưa có bản ASTC"):
            self.export(FreeRun="teal")
        self.export(FreeRun="teal", FreeWalk="teal")
        self.merge()
        self.valid()


if __name__ == "__main__":
    unittest.main()
