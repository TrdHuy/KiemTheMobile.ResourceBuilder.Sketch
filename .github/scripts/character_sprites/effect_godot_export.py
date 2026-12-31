"""Dựng hiệu ứng kỹ năng trong Effect/ rồi đưa sang nhánh godot của Client.Resources_001, hoặc đăng GIF lên PR Sketch.

  xem    vẽ các hiệu ứng khác với bản nguồn ở --truoc, ghi một comment GIF hình cũ và mới lên PR Sketch
  xuat   vẽ các gói khác với nhánh đích rồi tạo hoặc cập nhật PR ở Client.Resources_001

Gói mang mã băm nguồn trong texture.json. Trùng mã thì không vẽ lại và giữ nguyên byte. Chỉ thay gói đã có trong chỉ mục.
"""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

from godot_export import Target, deliver, gh
from publish import attachment

TOOLS = Path(__file__).resolve().parents[3] / "Effect/cong-cu"
sys.path.insert(0, str(TOOLS))
import dung  # noqa: E402
import goi  # noqa: E402
from nguon import Kho, SaiNguon  # noqa: E402
import ve  # noqa: E402
import xem  # noqa: E402

SKETCH = "TrdHuy/KiemTheMobile.ResourceBuilder.Sketch"
DAU = "<!-- effect-xem -->"
HINH_GOC = "e279dbecdaf84c152a2eee479fa9ded500ae3eee"  # Client.Resources_001, trước hiệu ứng A3 đầu tiên
CHI_MUC = {"skill": "index/spells.json", "effect": "index/auras.json"}
PHA = {"AnimFile2": "Fly", "AnimFile3": "FadeOut", "AnimFile4": "Explode"}
MAX_GIF = 100  # hơn số này thì mô tả PR quá dài, phần còn lại chỉ liệt kê


def doc_kho(root):
    try:
        return Kho(root)
    except SaiNguon as error:
        raise SystemExit(f"Nguồn hiệu ứng sai:\n{error}") from None


def dung_goi(kho, ds, args):
    """{tên hiệu ứng: ({bản: [gói mỗi hướng]}, byte ASTC)}. Gom mọi lỗi rồi mới dừng."""
    ket_qua, loi = {}, []
    if not ds:
        return ket_qua
    astcenc = goi.texture_compress.verify(args.astcenc)
    for h, huong in ve.ve(kho, ds, args.godot):
        try:
            ket_qua[h.ten] = goi.dong(h, huong, astcenc)
            print(f"{h.ten}: {ket_qua[h.ten][1] / 1024:.0f} KB ASTC", flush=True)
        except goi.SaiHinh as error:
            loi.append(str(error))
    if loi:
        raise SystemExit("Hình không đạt, không tạo PR:\n" + "\n".join(loi))
    if args.client:
        nap_thu(ds, ket_qua, args)
    return ket_qua


def bo_nho(nang):
    """{<phái>/<skin>: (KB dùng, KB quỹ)}, dừng khi có thư mục vượt quỹ."""
    bang, loi = goi.tinh_quy(nang)
    if loi:
        raise SystemExit("Vượt quỹ bộ nhớ, không tạo PR:\n" + "\n".join(loi))
    for ten, (kb, quy) in bang.items():
        print(f"{ten}: dùng {kb:.0f} trong quỹ {quy} KB ASTC")
    return bang


def nang_goi(target, h):
    """Byte ASTC của hiệu ứng trên nhánh đích, None khi ở đó chưa phải hình của nguồn này."""
    ds = [target.read("astc4x4/" + dung.duong_dan(h, h.du_lieu["goi"][0], i)) for i in range(h.du_lieu["huong"])]
    return sum(map(goi.nang, ds)) if all(goi.dau_nguon(x) == h.nguon for x in ds) else None


def nang_ca_phai(kho, target, nang, args):
    """Thêm vào nang mọi hiệu ứng cùng thư mục: đọc từ nhánh đích, chưa có ở đó thì vẽ để đo."""
    nhom = {t.rpartition("/")[0] for t in nang}
    con = [h for t, h in kho.hieu_ung.items() if t not in nang and t.rpartition("/")[0] in nhom]
    target.load(["astc4x4/" + dung.duong_dan(h, h.du_lieu["goi"][0], i) for h in con for i in range(h.du_lieu["huong"])])
    co = {h.ten: nang_goi(target, h) for h in con}
    do = dung_goi(kho, [h for h in con if co[h.ten] is None], argparse.Namespace(**{**vars(args), "client": None}))
    return {**nang, **{t: b for t, b in co.items() if b is not None}, **{t: b for t, (_, b) in do.items()}}


def nap_thu(ds, ket_qua, args):
    with tempfile.TemporaryDirectory() as tam:
        so = {}
        for i, h in enumerate(ds):
            for ban, packs in ket_qua[h.ten][0].items():
                for k, data in enumerate(packs):
                    path = Path(tam, f"{i}-{ban}-{k}.zip")
                    path.write_bytes(data)
                    so[str(path)] = h.du_lieu["khung"]
        danh_sach = Path(tam, "ds.json")
        danh_sach.write_text(json.dumps(so))
        log = subprocess.run([args.godot, "--headless", "--path", args.client, "--script", TOOLS / "godot/kiem_client.gd",
                              "--", danh_sach], capture_output=True, text=True, timeout=600).stdout
        if f"DA_KIEM {len(so)} HONG 0" not in log:
            raise SystemExit("Client không nạp được gói:\n" + log[-3000:])
        print(f"Client nạp được {len(so)} gói.")


def goc(kho):
    return [h for h in kho.hieu_ung.values() if h.skin == "goc"]


def kiem_chi_muc(target, ds):
    """Gói phải có sẵn trong chỉ mục PNG và ASTC, đúng số hướng và kiểu lặp client đang phát."""
    ten = [*CHI_MUC.values(), *(p.replace(".json", ".astc4x4.json") for p in CHI_MUC.values())]
    target.load(ten)
    bang = {p: json.loads(target.read(p)) for p in ten}
    vong, loi = {}, []
    for row in bang[CHI_MUC["effect"]].values():
        vong.setdefault(row["item"], set()).add(row["Loop"])
    for h in ds:
        for g in h.du_lieu["goi"]:
            loai, ma, *pha = g.split("/")
            paths = [dung.duong_dan(h, g, i) for i in range(h.du_lieu["huong"])]
            for duoi, dau in (("", ""), (".astc4x4", "astc4x4/")):
                rows = bang[CHI_MUC[loai].replace(".json", duoi + ".json")]
                co = rows.get(ma, {}).get(PHA[pha[0]]) if pha else [r["item"] for r in rows.values() if r["item"] == dau + paths[0]][:1]
                if co != [dau + p for p in paths]:
                    loi.append(f"{h.ten}: chỉ mục{duoi} của client không có gói {g} với {len(paths)} hướng")
            if not pha and h.du_lieu["lap"] not in vong.get(paths[0], {h.du_lieu["lap"]}):
                loi.append(f"{h.ten}: client phát {g} với lap = {str(not h.du_lieu['lap']).lower()}")
    if loi:
        raise SystemExit("Hiệu ứng không khớp chỉ mục của client:\n" + "\n".join(loi))


def hinh(kho_dich, h, packs):
    """GIF hình gốc, hình đang dùng nếu đã khác gốc, và hình mới. Đạn 16 hướng xem bốn hướng: phải, lên, trái, xuống."""
    chon = (12, 8, 4, 0) if h.du_lieu["huong"] == 16 else (0,)
    duong = [dung.duong_dan(h._replace(skin="goc"), h.du_lieu["goi"][0], i) for i in chon]
    cay = [kho_dich.goc] + ([kho_dich.tree] if any(kho_dich.tree.get(p) != kho_dich.goc.get(p) for p in duong) else [])
    return xem.gif([[*(goi.mo(kho_dich.known[c[p]]) if p in c else None for c in cay), goi.mo(packs["png"][i])]
                    for p, i in zip(duong, chon)], h.du_lieu["lap"], xem.giay(h.du_lieu))


def bang(target, ds, packs, image):
    lines = ["| Hiệu ứng | Gói | Hướng | Khung | ASTC |", "|---|---|--:|--:|--:|"]
    for h in ds:
        d = h.du_lieu
        nang = sum(goi.nang(p) for p in packs[h.ten]["astc4x4"])
        lines.append(f"| {d['ten']}{'' if h.skin == 'goc' else f' · skin `{h.skin}`'} | {', '.join(f'`{g}`' for g in d['goi'])} "
                     f"| {d['huong']} | {d['khung']} | {nang / 1024:.0f} KB{' ⚠' if nang > goi.muc(d)[0] * 1024 else ''} |")
    if any(x.endswith("⚠ |") for x in lines):
        lines += ["", "⚠ là nặng quá mức nên giữ, vẫn đạt vì cả phái còn trong quỹ."]
    lines += ["", "Từ trái sang: hình gốc, hình đang dùng trên nhánh `godot`, hình mới. Chỉ có hai cột khi hình đang dùng vẫn là hình gốc. Mỗi GIF phát đúng tốc độ rồi chậm bốn lần."]
    for h in ds[:MAX_GIF]:
        lines += ["", f"**{h.du_lieu['ten']}**{'' if h.skin == 'goc' else f' · skin `{h.skin}`'}", "",
                  f"![{h.file}]({image(h.ten.replace('/', '-') + '.gif', hinh(target, h, packs[h.ten]))})"]
    if len(ds) > MAX_GIF:
        lines += ["", f"Còn {len(ds) - MAX_GIF} hiệu ứng không kèm GIF, xem ở PR Sketch của từng phái."]
    return lines


def nap_hinh_cu(target, ds, commit):
    """Nạp hình đang dùng và hình gốc. Hình gốc ở commit cố định nên không đổi sau mỗi lần merge."""
    duong = [dung.duong_dan(h._replace(skin="goc"), h.du_lieu["goi"][0], i) for h in ds for i in range(h.du_lieu["huong"])]
    target.goc = target.listing(commit)
    target.load(duong)
    target.load(duong, target.goc)


def ghi_ra(out, files):
    for path, data in files.items():
        if data is not None:
            (out / path).parent.mkdir(parents=True, exist_ok=True)
            (out / path).write_bytes(data)


def lenh_xem(args):
    kho = doc_kho(args.source)
    try:
        truoc = {t: h.nguon for t, h in Kho(args.truoc).hieu_ung.items()}
    except (SaiNguon, OSError):  # nhánh gốc chưa có Effect/ hoặc theo contract cũ: xem lại hết
        truoc = {}
    ds = [h for t, h in kho.hieu_ung.items() if truoc.get(t) != h.nguon]
    target = Target(args.work, args.url or f"https://github.com/{args.repo}.git", args.base)
    target.fetch(args.base)
    kiem_chi_muc(target, goc(kho))
    ket_qua = dung_goi(kho, ds, args)
    packs = {t: p for t, (p, _) in ket_qua.items()}
    quy = bo_nho(nang_ca_phai(kho, target, {t: b for t, (_, b) in ket_qua.items()}, args))
    bo = sorted(truoc.keys() - kho.hieu_ung.keys())
    if not ds and not bo:
        print("Không hiệu ứng nào đổi hình.")
    nap_hinh_cu(target, ds, args.goc)
    lines = [DAU, f"## {len(ds)} hiệu ứng đổi hình", "", f"Dựng từ `{args.sha[:12]}`, [lượt CI]({args.origin}). "
             "Đạt kiểm hình, client nạp được mọi gói."]
    if quy:
        lines += ["", "Bộ nhớ: " + ", ".join(f"`{t}` dùng {kb / 1024:.1f} trong quỹ {co / 1024:.1f} MB" for t, (kb, co) in quy.items()) + "."]

    def viet(image):
        than = bang(target, ds, packs, image) if ds else []
        return "\n".join([*lines, "", *than, *(["", "Bỏ khỏi nguồn, hình trong game giữ nguyên: " + ", ".join(f"`{t}`" for t in bo)] if bo else [])])

    if args.out:
        files = {}
        text = viet(lambda ten, data: files.update({ten: data}) or ten)
        ghi_ra(args.out, {**files, "mo-ta.md": text.encode()})
        return
    comments = json.loads(gh(f"repos/{SKETCH}/issues/{args.pr}/comments?per_page=100"))
    cu = next((c for c in comments if c["body"].startswith(DAU)), None)
    if not ds and not bo and not cu:
        return
    os.environ["REPOSITORY_ID"] = str(json.loads(gh(f"repos/{SKETCH}"))["id"])
    body = {"body": viet(attachment)}
    ra = gh(f"repos/{SKETCH}/issues/comments/{cu['id']}", "-X", "PATCH", body=body) if cu else \
        gh(f"repos/{SKETCH}/issues/{args.pr}/comments", "-X", "POST", body=body)
    print(json.loads(ra)["html_url"])


def lenh_xuat(args):
    kho = doc_kho(args.source)
    ds, da_dung = goc(kho), {}
    target = Target(args.work, args.url or f"https://github.com/{args.repo}.git", args.base)
    duong = {h.ten: list(dung.tep(h, {ban: [b""] * h.du_lieu["huong"] for ban in ("png", "astc4x4")})) for h in ds}

    def files(opened):
        if opened and opened[0]["draft"]:
            raise SystemExit(f"{opened[0]['html_url']} là PR nháp, có thể chứa hình chưa merge. Đóng PR đó rồi chạy lại.")
        kiem_chi_muc(target, ds)
        target.load([p for paths in duong.values() for p in paths])
        can = [h for h in ds if any(goi.dau_nguon(target.read(p)) != h.nguon for p in duong[h.ten])]
        for ten, (packs, _) in dung_goi(kho, [h for h in can if h.ten not in da_dung], args).items():
            da_dung[ten] = packs
        bo_nho({h.ten: sum(map(goi.nang, da_dung[h.ten]["astc4x4"])) if h in can else nang_goi(target, h) for h in ds})
        ra = {}
        for h in can:
            ra.update(dung.tep(h, da_dung[h.ten]))
        return [ra]

    if args.out:
        target.fetch(args.base)
        ra, commit, opened = files([])[0], None, []
        moi = {**{p: target.read(p) for paths in duong.values() for p in paths}, **ra}
    else:
        opened, branch, commit, _ = deliver(target, args.repo, "sketch/effect-", args.run, files,
                                            f"Cập nhật hiệu ứng kỹ năng từ Sketch {args.sha[:12]}\n\nNguồn: {args.origin}\n")
        print("Commit mới:", commit or "không có, nội dung không đổi")
        if not commit and not opened:
            return
        target.fetch(branch)
        target.load([p for paths in duong.values() for p in paths])
        moi = {p: target.read(p) for paths in duong.values() for p in paths}
    target.fetch(args.base)
    target.load([p for paths in duong.values() for p in paths])
    doi = [h for h in ds if any(target.read(p) != moi[p] for p in duong[h.ten])]
    nap_hinh_cu(target, doi, args.goc)
    packs = {}
    for h in doi:
        ten = lambda dau: [moi[dau + dung.duong_dan(h, h.du_lieu["goi"][0], i)] for i in range(h.du_lieu["huong"])]
        packs[h.ten] = {"png": ten(""), "astc4x4": ten("astc4x4/")}

    def mo_ta(image):
        lines = [f"Hiệu ứng kỹ năng A3 từ Sketch, commit nguồn [`{args.sha[:12]}`](https://github.com/{SKETCH}/commit/{args.sha}), "
                 f"do [CI]({args.origin}) tạo. Chỉ thay hình trong gói PNG và ASTC 4x4, không đổi chỉ mục.", ""]
        return "\n".join([*lines, *bang(target, doi, packs, image), "", "Lùi bản: revert PR này.", "",
                          "Refs TrdHuy/KiemTheMobile#410"])

    if args.out:
        anh = {}
        text = mo_ta(lambda ten, data: anh.update({ten: data}) or ten)
        ghi_ra(args.out, {**ra, **anh, "mo-ta.md": text.encode()})
        return
    os.environ["REPOSITORY_ID"] = str(json.loads(gh(f"repos/{args.repo}"))["id"])
    text = mo_ta(attachment)
    if opened:
        pull = json.loads(gh(f"repos/{args.repo}/pulls/{opened[0]['number']}", "-X", "PATCH", body={"body": text}))
    else:
        pull = json.loads(gh(f"repos/{args.repo}/pulls", "-X", "POST", body={
            "title": "[sketch] Hiệu ứng kỹ năng A3 cho client Godot", "head": branch, "base": args.base, "body": text}))
    print(pull["html_url"])


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("lenh", choices=("xem", "xuat"))
    parser.add_argument("--source", type=Path, default=Path("Effect"))
    parser.add_argument("--truoc", type=Path, help="thư mục Effect của nhánh gốc, cho lệnh xem")
    parser.add_argument("--pr", help="số PR Sketch, cho lệnh xem")
    parser.add_argument("--repo", default="TrdHuy/KiemTheMobile.Client.Resources_001")
    parser.add_argument("--url")
    parser.add_argument("--base", default="godot")
    parser.add_argument("--goc", default=HINH_GOC, help="commit của repo đích còn hình gốc")
    parser.add_argument("--work", type=Path, required=True, help="repo git tạm")
    parser.add_argument("--godot", required=True)
    parser.add_argument("--astcenc", required=True)
    parser.add_argument("--client", type=Path, help="thư mục client/ của ktmcli, có thì nạp thử mọi gói")
    parser.add_argument("--sha", required=True)
    parser.add_argument("--origin", required=True, help="link lượt CI")
    parser.add_argument("--run", required=True)
    parser.add_argument("--out", type=Path, help="chỉ ghi kết quả ra thư mục này, không gọi GitHub")
    args = parser.parse_args(argv)
    {"xem": lenh_xem, "xuat": lenh_xuat}[args.lenh](args)


if __name__ == "__main__":
    main()
