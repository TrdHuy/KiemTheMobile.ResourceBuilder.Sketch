"""Đọc, ghép và kiểm nguồn hiệu ứng theo contract Effect/README.md."""
import hashlib
import json
from pathlib import Path
import re
from typing import NamedTuple

import jsonschema

PHIEN_BAN = 2  # tăng khi ve.gd hoặc goi.py đổi cách ra hình: mọi gói sẽ được vẽ lại
SO = r"-?\d+(?:\.\d+)?"
KHAI = re.compile(rf"uniform float (\w+) : hint_range\(({SO}), ({SO})(?:, {SO})?\) = ({SO}); // (\S.*)|"
                  rf"uniform vec3 (\w+) : source_color = vec3\(({SO}), ({SO}), ({SO})\); // (\S.*)")
CONG_CU = {"uniform float t = 0.0;", "uniform float hat_giong = 0.0;", "uniform float huong = 0.0;",
           "uniform sampler2D nhieu : repeat_enable, filter_linear;"}
VAT = "uniform sampler2D vat : filter_linear, repeat_disable;"
CHUNG = "chung.gdshaderinc"
CAM = re.compile(r"\b(TIME|SCREEN_\w+|TEXTURE|FRAGCOORD|hint_screen_texture)\b|fract\(sin\(")
KHOA_CLIENT = ("ten", "goi", "huong", "lap")  # skin không đổi được


class SaiNguon(Exception):
    """Danh sách lỗi của file nguồn, mỗi dòng một lỗi."""


class HieuUng(NamedTuple):
    phai: str
    skin: str
    file: str  # tên file, không có .json
    du_lieu: dict  # đã ghép với file gốc, thong_so đủ mọi uniform
    nguon: str  # SHA-256 của mọi thứ quyết định hình

    @property
    def ten(self):
        return f"{self.phai}/{self.skin}/{self.file}"


def thong_so(text, cho):
    """{tên: (kiểu, mặc định, nhỏ nhất, lớn nhất, nhãn)} của các uniform chỉnh được, và danh sách lỗi."""
    rows, loi = {}, []
    for dong in (d.strip() for d in text.splitlines()):
        if not dong.startswith("uniform") or dong in cho:
            continue
        k = KHAI.fullmatch(dong)
        if not k:
            loi.append(f"uniform khai sai contract: {dong}")
        elif k[1]:
            thap, cao, mac = map(float, k.group(2, 3, 4))
            if not thap <= mac <= cao:
                loi.append(f"{k[1]}: mặc định {mac} ngoài khoảng {thap}–{cao}")
            rows[k[1]] = "so", mac, thap, cao, k[5]
        else:
            mau = [float(x) for x in k.group(7, 8, 9)]
            rows[k[6]] = "mau", "#" + "".join(f"{round(x * 255):02x}" for x in mau), 0, 1, k[10]
    return rows, loi


def chua_nhan(text, chung):
    """Thông số chung mà shader khai có nhưng kéo không đổi hình, dò từ thân shader qua các hàm chung nó gọi."""
    sach = [re.sub(r"(?m)//.*|^\s*uniform.*$", "", x) for x in (text, chung)]
    than = {}
    for ham in re.finditer(r"(?m)^\w+ (\w+)\([^)]*\)\s*\{(.*?)(?=^\w+ \w+\(|^const|\Z)", sach[1], re.S):
        than[ham[1]] = than.get(ham[1], "") + ham[2]
    co, cho = set(), re.findall(r"[A-Za-z_]\w*", sach[0])
    while cho:
        if (ten := cho.pop()) not in co:
            co.add(ten)
            cho += re.findall(r"[A-Za-z_]\w*", than.get(ten, ""))
    return [k for k in thong_so(chung, CONG_CU)[0] if k not in co]


class Kho:
    """Mọi nguồn trong một thư mục Effect."""

    def __init__(self, goc):
        self.goc = Path(goc)
        self.shader_dir, self.vat_dir = self.goc / "chung/shader", self.goc / "chung/vat"
        self.loi, self.hieu_ung = [], {}
        quy_uoc = self.goc / "quy-uoc"
        mau = {n: json.loads((quy_uoc / f"{n}.schema.json").read_bytes()) for n in ("hieu-ung", "hieu-ung-skin", "skin")}
        # File skin trỏ sang mẫu của file gốc, ghép sẵn để không phải tra file lúc kiểm.
        mau["hieu-ung-skin"]["properties"] = {k: mau["hieu-ung"]["properties"][k] for k in mau["hieu-ung-skin"]["properties"]}
        mau["hieu-ung-skin"]["$defs"] = mau["hieu-ung"]["$defs"]
        self.mau = {n: jsonschema.Draft202012Validator(m) for n, m in mau.items()}
        self.shader = self.doc_shader()
        self.doc()
        if self.loi:
            raise SaiNguon("\n".join(self.loi))

    def doc_shader(self):
        chung = (self.shader_dir / CHUNG).read_text()
        rong, loi = thong_so(chung, CONG_CU)
        self.loi += [f"{CHUNG}: {x}" for x in loi]
        ket_qua = {}
        for path in sorted(self.shader_dir.glob("*.gdshader")):
            text = path.read_text()
            rieng, loi = thong_so(text, {VAT})
            if trung := rong.keys() & rieng.keys():
                loi.append(f"khai lại uniform chung: {', '.join(sorted(trung))}")
            if [x for x in re.findall(r"#include\s+(.*)", text)] != [f'"{CHUNG}"']:
                loi.append(f'phải có đúng một dòng #include "{CHUNG}"')
            loi += [f"không được dùng {m[0]}" for m in CAM.finditer(text)]
            if thieu := chua_nhan(text, chung):
                loi.append(f"chưa nhận thông số chung {', '.join(thieu)}: đưa hình qua net_chung trong cuoi()")
            self.loi += [f"{path.name}: {x}" for x in loi]
            ket_qua[path.stem] = {**rong, **rieng}, VAT in text.splitlines(), text
        return ket_qua

    def json(self, path, mau):
        ten = path.relative_to(self.goc)
        try:
            data = json.loads(path.read_bytes())
        except ValueError as error:
            self.loi.append(f"{ten}: JSON hỏng: {error}")
            return None
        loi = [f"{ten}: {'/'.join(map(str, e.path)) or 'file'}: {e.message}" for e in self.mau[mau].iter_errors(data)]
        self.loi += loi
        return None if loi else data

    def doc(self):
        goc, chu = {}, {}
        thu_muc = sorted(p for p in (self.goc / "mon-phai").glob("*/*") if p.is_dir())
        for skin in sorted(thu_muc, key=lambda p: p.name != "goc"):
            phai = skin.parent.name
            if not (skin / "skin.json").is_file():
                self.loi.append(f"{phai}/{skin.name}: thiếu skin.json")
            else:
                self.json(skin / "skin.json", "skin")
            if phai == "dung-chung" and skin.name != "goc":
                self.loi.append(f"{phai}/{skin.name}: dung-chung chỉ có goc")
            for path in sorted(skin.glob("*.json")):
                if path.name == "skin.json":
                    continue
                ten = f"{phai}/{skin.name}/{path.stem}"
                if skin.name == "goc":
                    data = self.json(path, "hieu-ung")
                    if not data:
                        continue
                    if path.stem != data["goi"][0].replace("/", "-"):
                        self.loi.append(f"{ten}: tên file phải là {data['goi'][0].replace('/', '-')}.json")
                    for goi in data["goi"]:
                        if goi in chu:
                            self.loi.append(f"{ten}: gói {goi} đã có ở {chu[goi]}")
                        chu[goi] = ten
                    goc[phai, path.stem] = data
                else:
                    cua = goc.get((phai, path.stem)) or goc.get(("dung-chung", path.stem))
                    doi = self.json(path, "hieu-ung-skin")
                    if not cua:
                        self.loi.append(f"{ten}: không có file gốc cùng tên")
                    if not cua or not doi:
                        continue
                    data = self.ghep(cua, doi)
                self.them(phai, skin.name, path.stem, data)

    @staticmethod
    def ghep(goc, doi):
        if "shader" in doi and doi["shader"] != goc["shader"]:
            goc = {k: v for k, v in goc.items() if k != "vat"} | {"thong_so": {}}
        return goc | doi | {"thong_so": goc["thong_so"] | doi.get("thong_so", {})}

    def them(self, phai, skin, file, data):
        ten, loi = f"{phai}/{skin}/{file}", []
        if data["shader"] not in self.shader:
            self.loi.append(f"{ten}: không có shader {data['shader']}")
            return
        khai, can_vat, text = self.shader[data["shader"]]
        for k, v in data["thong_so"].items():
            if k not in khai:
                loi.append(f"shader {data['shader']} không có thông số {k}")
            elif (khai[k][0] == "mau") != isinstance(v, str):
                loi.append(f"{k}: sai kiểu {v!r}")
            elif khai[k][0] == "so" and not khai[k][2] <= v <= khai[k][3]:
                loi.append(f"{k}: {v} ngoài khoảng {khai[k][2]}–{khai[k][3]}")
        if can_vat != ("vat" in data):
            loi.append(f"shader {data['shader']} {'cần' if can_vat else 'không dùng'} vat")
        elif can_vat and not (self.vat_dir / f"{data['vat']}.png").is_file():
            loi.append(f"không có khuôn {data['vat']}")
        if len(data["goi"]) > 1 and len({("AnimFile2" in g) for g in data["goi"]}) > 1:
            loi.append("không gộp gói bay với gói không bay")
        if data["huong"] == 16 and any("AnimFile2" not in g for g in data["goi"]):
            loi.append("chỉ gói AnimFile2 có 16 hướng")
        if data["lap"] and any(g.endswith(("AnimFile3", "AnimFile4")) for g in data["goi"]):
            loi.append("gói tan và nổ không lặp")
        if loi:
            self.loi += [f"{ten}: {x}" for x in loi]
            return
        data = {"co": 1.0, "lech": [0, 0], "hat_giong": 0, **data,
                "thong_so": {k: data["thong_so"].get(k, khai[k][1]) for k in khai}}
        bam = hashlib.sha256()
        hinh = {k: v for k, v in data.items() if k not in ("ten", "goi", "phien_ban")}
        for phan in (str(PHIEN_BAN).encode(), json.dumps(hinh, sort_keys=True).encode(), text.encode(),
                     (self.shader_dir / CHUNG).read_bytes(), (self.shader_dir / "nhieu.png").read_bytes(),
                     (self.vat_dir / f"{data['vat']}.png").read_bytes() if can_vat else b""):
            bam.update(len(phan).to_bytes(8, "little") + phan)
        self.hieu_ung[ten] = HieuUng(phai, skin, file, data, bam.hexdigest())
