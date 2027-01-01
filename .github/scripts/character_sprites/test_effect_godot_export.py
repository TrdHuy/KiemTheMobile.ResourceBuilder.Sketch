import contextlib
import io
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import types
import unittest
from unittest import mock

import numpy as np
from PIL import Image

import effect_godot_export as effect
import goi
import nguon
import ve

GOC = Path(__file__).resolve().parents[3] / "Effect"
GOI = "skill/107/AnimFile4"
FILE = "mon-phai/vo-dang/goc/skill-107-AnimFile4.json"


def khung(n=4, o=64, dich=0, trong=()):
    ds = []
    for i in range(n):
        a = np.zeros((o, o, 4), np.uint8)
        if i not in trong:
            a[20 + dich:40 + dich, 20 + i:44 + i] = 100, 180, 200, 90
        ds.append(a)
    return ds


def nen_gia(atlas, *_):
    h, w = atlas.shape[:2]
    return goi.bundle.ASTC_MAGIC + bytes((4, 4, 1)) + w.to_bytes(3, "little") + h.to_bytes(3, "little") + b"\1\0\0" + bytes(w * h)


class Nguon(unittest.TestCase):
    def setUp(self):
        tam = tempfile.TemporaryDirectory()
        self.addCleanup(tam.cleanup)
        self.goc = Path(tam.name) / "Effect"
        shutil.copytree(GOC, self.goc)

    def sua(self, path, **doi):
        p = self.goc / path
        data = json.loads(p.read_bytes()) if p.is_file() else {"phien_ban": 1}
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(json.dumps({**data, **doi}))

    def loi(self):
        with self.assertRaises(nguon.SaiNguon) as e:
            nguon.Kho(self.goc)
        return str(e.exception)

    def test_repo_sources_are_valid(self):
        self.assertIn("vo-dang/goc/skill-107-AnimFile4", nguon.Kho(GOC).hieu_ung)

    def test_contract_examples_are_valid(self):
        shutil.rmtree(self.goc / "mon-phai")
        shutil.copytree(self.goc / "quy-uoc/mau", self.goc / "mon-phai")
        kho = nguon.Kho(self.goc).hieu_ung
        skin, goc = kho["vo-dang/han-bang/skill-107-AnimFile4"], kho["vo-dang/goc/skill-107-AnimFile4"]
        self.assertEqual(skin.du_lieu["thong_so"]["giua"], "#7fd6e8")
        self.assertEqual({k for k in goc.du_lieu["thong_so"] if goc.du_lieu["thong_so"][k] != skin.du_lieu["thong_so"][k]},
                         {"toi", "giua", "sang"})
        self.assertNotEqual(skin.nguon, goc.nguon)

    def test_changing_shader_drops_inherited_values_and_vat(self):
        goc = {"shader": "vat-lua", "vat": "ban-tay", "thong_so": {"lua_boc": 2}}
        self.assertEqual(nguon.Kho.ghep(goc, {"phien_ban": 1, "shader": "khien-set"}),
                         {"shader": "khien-set", "phien_ban": 1, "thong_so": {}})
        self.assertEqual(nguon.Kho.ghep(goc, {"thong_so": {"toon": 1}})["thong_so"], {"lua_boc": 2, "toon": 1})

    def test_bad_values_are_reported_together(self):
        self.sua(FILE, thong_so={"toon": 3, "la": 1, "giua": 0.5})
        self.sua("mon-phai/cai-bang/goc/skill-89-AnimFile4.json", vat="khong-co")
        loi = self.loi()
        for phan in ("toon: 3 ngoài khoảng", "không có thông số la", "giua: sai kiểu", "không có khuôn khong-co"):
            self.assertIn(phan, loi)

    def test_skin_needs_base_file_and_skin_json(self):
        self.sua("mon-phai/vo-dang/moi/skill-5-AnimFile4.json", co=1.2)
        loi = self.loi()
        self.assertIn("không có file gốc cùng tên", loi)
        self.assertIn("vo-dang/moi: thiếu skin.json", loi)

    def test_one_pack_has_one_owner(self):
        self.sua("mon-phai/con-lon/goc/skin.json", ten="Gốc")
        shutil.copy(self.goc / FILE, self.goc / "mon-phai/con-lon/goc/")
        self.assertIn(f"gói {GOI} đã có ở", self.loi())

    def test_shader_rules(self):
        p = self.goc / "chung/shader/khien-set.gdshader"
        p.write_text(p.read_text() + "uniform float x = 1.0;\nuniform float toon : hint_range(0.0, 1.0) = 0.5; // Nét\nfloat f(){return TIME;}\n")
        loi = self.loi()
        for phan in ("uniform khai sai contract: uniform float x", "khai lại uniform chung: toon", "không được dùng TIME"):
            self.assertIn(phan, loi)

    def test_shader_must_use_every_shared_setting(self):
        p = self.goc / "chung/shader/dong-xoay.gdshader"
        p.write_text(re.sub(r"net_chung\((.*),1\.0,1\.0,0\.0\)", r"\1", p.read_text()))
        self.assertIn("dong-xoay.gdshader: chưa nhận thông số chung toon, vien:", self.loi())

    def test_hash_follows_everything_drawn_but_not_the_name(self):
        ma = lambda: nguon.Kho(self.goc).hieu_ung["vo-dang/goc/skill-107-AnimFile4"].nguon
        cu = ma()
        self.sua(FILE, ten="Tên khác")
        self.assertEqual(ma(), cu)
        self.sua(FILE, hat_giong=3)
        moi = ma()
        self.assertNotEqual(moi, cu)
        p = self.goc / "chung/shader/chung.gdshaderinc"
        p.write_text(p.read_text() + "// x\n")
        self.assertNotEqual(ma(), moi)


class Hinh(unittest.TestCase):
    def kiem(self, ds, lap=False):
        goi.kiem([goi.thuong(k) for k in ds], lap)

    def test_glow_keeps_color_with_straight_alpha(self):
        k = np.zeros((1, 1, 4), np.uint8)
        k[0, 0] = 200, 100, 50, 40
        self.assertEqual(goi.thuong(k)[0, 0].tolist(), [255, 128, 64, 200])

    def test_faint_glow_fades_out_without_an_edge(self):
        k = np.zeros((1, 40, 4), np.uint8)
        k[0, :, 0] = range(40)
        a = goi.thuong(k)[0, :, 3].astype(int)
        self.assertEqual((a[:9].max(), a[24:].tolist()), (0, list(range(24, 40))))
        self.assertLessEqual(np.diff(a).max(), 2)

    def test_blank_in_the_middle_clipped_edge_and_all_blank(self):
        self.kiem(khung(trong=(0, 3)))
        for ds, loi in ((khung(trong=(1,)), "trống ở giữa"), (khung(dich=24), "chạm mép"), (khung(trong=range(4)), "đều trống")):
            with self.assertRaisesRegex(goi.SaiHinh, loi):
                self.kiem(ds)

    def test_loop_seam(self):
        ds = khung(8)
        self.kiem([*ds, *ds[-2:0:-1]], True)
        with self.assertRaisesRegex(goi.SaiHinh, "chỗ nối"):
            self.kiem(ds, True)

    def test_memory_levels(self):
        lon, kb = max(goi.TRAN["kho_lon"].items(), key=lambda x: x[1])
        for huong, ds, muc in ((1, ["effect/0"], (600, 1536)), (16, ["skill/0/AnimFile2"], (1024, 1536)), (1, [lon], (kb, kb)),
                               (1, [lon, "effect/0"], (600, 1536))):
            self.assertEqual(goi.muc({"huong": huong, "goi": ds}), muc)

    def test_budget_is_shared_by_the_whole_folder(self):
        nang = {f"a/goc/{i}": 500 * 1024 for i in range(20)}
        bang, loi = goi.tinh_quy({**nang, "a/goc/0": 1500 * 1024, "b/goc/0": 1500 * 1024})
        self.assertEqual((bang, loi), ({"a/goc": (11000, 12000), "b/goc": (1500, 6000)}, []))
        bang, loi = goi.tinh_quy({**nang, **{f"a/goc/{i}": 1100 * 1024 for i in range(4)}})
        self.assertEqual(len(loi), 1)
        self.assertRegex(loi[0], r"^a/goc: cả phái nặng 12400 KB ASTC, quỹ 12000 KB\. Nặng nhất: 0 1100 KB")

    def test_directions_match_client_table(self):
        import math
        for d, goc in enumerate(ve.goc_bay(16)):  # magic.gd direction(), trục y hướng lên
            self.assertEqual((12 - math.floor((math.degrees(-goc) % 360 + 11.25) / 22.5)) % 16, d)


class Xuat(unittest.TestCase):
    def setUp(self):
        tam = tempfile.TemporaryDirectory()
        self.addCleanup(tam.cleanup)
        self.root = Path(tam.name)
        self.repo = self.root / "repo"
        subprocess.run(["git", "init", "-q", "-b", "godot", self.repo], check=True)
        (self.repo / "index").mkdir()
        self.lan = 0

    def dich(self, bo=()):
        ds = [(g, h) for h in nguon.Kho(GOC).hieu_ung.values() if h.skin == "goc" for g in h.du_lieu["goi"] if g not in bo]
        for duoi, dau in (("", ""), (".astc4x4", "astc4x4/")):
            spells, auras = {}, {}
            for g, h in ds:
                loai, ma, *pha = g.split("/")
                goi_ = [dau + effect.dung.duong_dan(h, g, i) for i in range(h.du_lieu["huong"])]
                if pha:
                    spells.setdefault(ma, {})[effect.PHA[pha[0]]] = goi_
                else:
                    auras[ma] = {"item": goi_[0], "Loop": h.du_lieu["lap"]}
            (self.repo / f"index/spells{duoi}.json").write_text(json.dumps(spells))
            (self.repo / f"index/auras{duoi}.json").write_text(json.dumps(auras))
        self.commit()

    def commit(self):
        for lenh in (["add", "-A"], ["-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "x"], ["config", "uploadpack.allowFilter", "true"],
                     ["config", "uploadpack.allowAnySHA1InWant", "true"]):
            subprocess.run(["git", "-C", self.repo, *lenh], check=True)

    def chay(self, *lenh):
        def ve_gia(kho, ds, godot):
            self.ve = [*self.ve, *(h.ten for h in ds)]
            for h in ds:
                n = h.du_lieu["khung"]
                ds = khung(n)
                yield h, [[ds[min(i, n - i)] for i in range(n)] if h.du_lieu["lap"] else ds] * h.du_lieu["huong"]  # lặp thì đi tới rồi lui
        self.lan += 1
        self.ve = []
        self.goc = subprocess.run(["git", "-C", self.repo, "rev-list", "--max-parents=0", "HEAD"], check=True, capture_output=True, text=True).stdout.strip()
        out = self.root / f"out{self.lan}"
        out.mkdir()
        with mock.patch.object(ve, "ve", ve_gia), mock.patch.object(goi.texture_compress, "verify", lambda x: x), \
                mock.patch.object(goi.texture_compress, "compress", nen_gia), contextlib.redirect_stdout(io.StringIO()):
            effect.main([*(lenh or ["xuat"]), "--source", str(GOC), "--url", str(self.repo), "--work", str(self.root / f"w{self.lan}.git"), "--godot", "g",
                         "--astcenc", "a", "--sha", "a" * 40, "--origin", "o", "--run", "1", "--goc", self.goc, "--out", str(out)])
        return out

    def test_second_run_keeps_packs_and_missing_index_stops(self):
        self.dich()
        out = self.chay()
        self.assertEqual(len(self.ve), len([h for h in nguon.Kho(GOC).hieu_ung.values() if h.skin == "goc"]))
        self.assertTrue((out / f"astc4x4/{GOI}.zip").is_file())
        self.assertIn(GOI, (out / "mo-ta.md").read_text())
        for ten in ("skill", "effect", "astc4x4"):
            shutil.copytree(out / ten, self.repo / ten)
        self.commit()
        self.ve = []
        out = self.chay()
        self.assertEqual((self.ve, [p.name for p in out.iterdir()]), ([], ["mo-ta.md"]))
        self.dich(bo=(GOI,))
        with self.assertRaisesRegex(SystemExit, "không có gói " + GOI):
            self.chay()

    def test_gif_shows_original_current_and_new(self):
        h = next(h for h in nguon.Kho(GOC).hieu_ung.values() if h.skin == "goc" and h.du_lieu["huong"] == 1)
        p = effect.dung.duong_dan(h, h.du_lieu["goi"][0], 0)
        kho = types.SimpleNamespace(goc={p: "1"}, tree={p: "2"}, known={"1": "gốc", "2": "đang dùng"})
        with mock.patch.object(goi, "mo", lambda x: x), mock.patch.object(effect.xem, "gif", lambda cap, *_: cap):
            self.assertEqual(effect.hinh(kho, h, {"png": ["mới"]}), [["gốc", "đang dùng", "mới"]])
            kho.tree = dict(kho.goc)
            self.assertEqual(effect.hinh(kho, h, {"png": ["mới"]}), [["gốc", "mới"]])
        with Image.open(io.BytesIO(effect.xem.gif([[None] * 3] * 2, False, 0.1))) as anh:
            self.assertEqual(anh.size, (256 * 3 + 12, 256 * 2 + 6))

    def test_draft_on_the_target_stops_the_export(self):
        with mock.patch.object(effect, "deliver", lambda target, repo, prefix, run, build, message: build([{"draft": True, "html_url": "PR-1"}])), \
                self.assertRaisesRegex(SystemExit, "PR-1 là PR nháp"):
            effect.main(["xuat", "--source", str(GOC), "--url", str(self.repo), "--work", str(self.root / "w.git"), "--godot", "g",
                         "--astcenc", "a", "--sha", "a" * 40, "--origin", "o", "--run", "1"])

    def test_preview_measures_the_rest_of_the_folder_and_stops_over_budget(self):
        self.dich()
        truoc = self.root / "truoc"
        shutil.copytree(GOC, truoc)
        goc = [h for h in nguon.Kho(GOC).hieu_ung.values() if h.skin == "goc"]
        doi = truoc / f"mon-phai/{goc[0].phai}/goc/{goc[0].file}.json"
        doi.write_text(json.dumps({**json.loads(doi.read_text()), "hat_giong": 77}))
        cung = sorted(h.ten for h in goc if h.phai == goc[0].phai)
        lenh = ("xem", "--truoc", str(truoc))
        self.assertRegex((self.chay(*lenh) / "mo-ta.md").read_text(), rf"## 1 hiệu ứng.*\n(.*\n)*Bộ nhớ: `{goc[0].phai}/goc` dùng")
        self.assertEqual(sorted(self.ve), cung)  # nhánh đích chưa có gói nên vẽ cả phái để đo
        with mock.patch.dict(goi.TRAN, {"trung_binh": 0}), self.assertRaisesRegex(SystemExit, f"Vượt quỹ bộ nhớ.*\n{goc[0].phai}/goc: cả phái nặng"):
            self.chay(*lenh)


if __name__ == "__main__":
    unittest.main()
