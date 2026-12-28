"""Chuyển gói nhân vật Godot sang atlas xếp chặt, hình PNG không mất dữ liệu hoặc ASTC 4x4.

  python3 convert_assets.py <ZIP | thư mục | @danh-sách.txt>... --out <thư mục> [--profile png astc4x4] [--dry-run]

Mỗi gói nguồn cho một gói ở <out>/<profile>/<đường dẫn cũ> và một biên nhận ở <out>/receipts/<profile>/. Gói chỉ được
ghi sau khi đã đọc lại từ chính byte sắp ghi và so với nguồn. Chạy lại thì chỉ dựng gói có nguồn, cấu hình hoặc công cụ
đã đổi, nên lượt bị ngắt giữa chừng chạy tiếp được. Có gói lỗi thì mã thoát là 1 và manifest.json ghi complete: false.
Gói nguồn đã xếp chặt sẵn thì giữ nguyên atlas và từng byte PNG, chỉ dựng ASTC.
Bước phát hành lấy đúng các gói trong manifest.json, không quét thư mục. Gói đang có trên nhánh godot của
Client.Resources_001 đều lấy từ bundle ETC2 nên chuyển với --align source.

build() là phần dùng chung cho đường tạo asset mới: nhận thẳng danh sách Sprite, không cần gói ZIP cũ.
"""
import argparse
from concurrent.futures import ProcessPoolExecutor
import fnmatch
import hashlib
import io
import json
import os
from pathlib import Path
import sys
import zlib
from zipfile import ZipFile

import numpy as np
import PIL
from PIL import Image

import atlas_pack
import bundle
import texture_compress

HERE = Path(__file__).resolve().parent
PROFILES = {"png": bundle.PNG, "astc4x4": bundle.ASTC}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def tool_version():
    """Đổi code, thư viện nén hoặc astcenc thì mọi gói phải dựng lại."""
    code = b"".join((HERE / f"{m}.py").read_bytes() for m in ("atlas_pack", "bundle", "texture_compress", "convert_assets"))
    return {"code": digest(code), "pillow": PIL.__version__, "zlib": zlib.ZLIB_RUNTIME_VERSION,
            "astcenc": texture_compress.PIN["version"]}


def check_pack(source, pixels, rows, atlas):
    """Ghép lại phải ra đúng từng điểm ảnh của nguồn, kể cả màu dưới alpha 0, đủ viền trống."""
    padding = atlas["padding"]
    used = np.zeros(pixels.shape[:2], np.int32)
    if len(source) != len(rows):
        raise ValueError(f"Atlas có {len(rows)} hình, nguồn có {len(source)}")
    for sprite, (frame, part, x, y, w, h, dx, dy) in zip(source, rows):
        if (frame, part, dx, dy) != (sprite.frame, sprite.part, sprite.dx, sprite.dy):
            raise ValueError(f"Frame {sprite.frame} part {sprite.part} bị đổi thứ tự hoặc điểm neo")
        if not np.array_equal(pixels[y:y + h, x:x + w], sprite.pixels):
            raise ValueError(f"Frame {frame} part {part} không còn giống từng điểm ảnh")
        used[y:y + h, x:x + w] += 1
    if pixels[used == 0].any():
        raise ValueError("Có điểm ảnh thừa ngoài các hình")
    for _, _, x, y, w, h, _, _ in rows:
        if x < padding or y < padding or x + w + padding > used.shape[1] or y + h + padding > used.shape[0] \
                or used[y - padding:y + h + padding, x - padding:x + w + padding].sum() != w * h:
            raise ValueError(f"Hình ở {x},{y} thiếu viền trống {padding} điểm ảnh")


def check_visible(source, shown, rows):
    """Hình có nét mà nén xong trống trơn là gói hỏng."""
    if len(source) != len(rows):
        raise ValueError(f"Gói có {len(rows)} hình, nguồn có {len(source)}")
    for sprite, (frame, part, x, y, w, h, _, _) in zip(source, rows):
        if sprite.pixels[..., 3].max() > 127 and not shown[y:y + h, x:x + w, 3].any():
            raise ValueError(f"Frame {frame} part {part} bị trống sau khi nén")


def reusable(data, profile, pixels, rows):
    """Gói đang có đã đúng hình này và đúng version. Gói version mới hơn thì dừng, không ghi lùi."""
    try:
        old = bundle.read(data)
    except bundle.NewerVersion:
        raise
    except ValueError:
        return False  # gói hỏng thì dựng lại
    if (old.texture, old.meta.get("profile"), old.meta.get("pixels"), old.rows) != (
            PROFILES[profile], profile, bundle.identity(pixels), rows):
        return False
    return profile != "png" or np.array_equal(bundle.decode(old), pixels)


def build(source, profiles, config, astcenc=None, have=None):
    """Xếp chặt danh sách Sprite rồi đóng gói. Trả {profile: (byte của ZIP, kết quả kiểm)}.

    have là {profile: byte của gói đang có}. Gói nào vẫn đúng hình thì được trả lại nguyên byte, không nén lại.
    """
    atlas = config["atlas"]
    pixels, rows = atlas_pack.pack(source, **atlas)
    if atlas["align"] == "character" and len(
            {((row[2] - row[6]) % atlas["block"], (row[3] - row[7]) % atlas["block"]) for row in rows}) != 1:
        raise ValueError("Các frame không rơi vào cùng chỗ trong block nén")
    return encode(source, pixels, rows, profiles, config, astcenc, have)


def encode(source, pixels, rows, profiles, config, astcenc=None, have=None):
    """Đóng gói một atlas đã xếp. Gói hỏng thì báo lỗi, còn độ lệch của ASTC chỉ ghi vào kết quả kiểm."""
    result = {}
    check_pack(source, pixels, rows, config["atlas"])
    for profile in profiles:
        settings, texture, old = config[profile], PROFILES[profile], (have or {}).get(profile)
        if old and reusable(old, profile, pixels, rows):
            data = old
        elif profile == "png":
            stream = io.BytesIO()
            Image.fromarray(pixels).save(stream, "PNG", compress_level=settings["compress_level"])
            data = bundle.write(texture, stream.getvalue(), pixels, rows, profile)
        else:
            data = bundle.write(texture, texture_compress.compress(pixels, astcenc, settings), pixels, rows, profile)
        packed = bundle.read(data)
        if profile == "png":
            check_pack(source, bundle.decode(packed), packed.rows, config["atlas"])
            report = {"lossless": True}
        elif data is old:
            report = {"reused": True}
        else:
            shown = texture_compress.decompress(packed.data, astcenc)
            check_visible(source, shown, packed.rows)
            report = texture_compress.difference(pixels, shown)
        result[profile] = data, {"width": packed.size[0], "height": packed.size[1],
                                 "texture_bytes": packed.size[0] * packed.size[1] * (4 if profile == "png" else 1), **report}
    return result


def save(path, data):
    """Ghi file tạm rồi đổi tên, nên không bao giờ để lại gói dở."""
    path.parent.mkdir(parents=True, exist_ok=True)
    part = path.with_name(path.name + ".part")
    part.write_bytes(data)
    os.replace(part, path)


def kept(out, profile, name, key):
    """Biên nhận còn khớp nguồn, cấu hình, công cụ và chính file đã ghi."""
    try:
        receipt = json.loads((out / "receipts" / profile / f"{name}.json").read_bytes())
        same = receipt["key"] == key and receipt["output"]["sha256"] == digest((out / profile / name).read_bytes())
    except (OSError, ValueError, KeyError):
        return None
    return receipt if same else None


def convert(job):
    """Trả (tên, trạng thái, {profile: biên nhận} hoặc lý do)."""
    path, name, out, profiles, config, astcenc, dry, version = job
    try:
        data = path.read_bytes()
        keys = {p: digest(json.dumps([digest(data), p, config["atlas"], config[p], version], sort_keys=True).encode())
                for p in profiles}
        receipts = {p: kept(out, p, name, keys[p]) for p in profiles}
        todo = [p for p in profiles if not receipts[p]]
        if not todo:
            return name, "kept", receipts
        with ZipFile(io.BytesIO(data)) as package:
            if "parts.json" not in package.namelist():
                return name, "skipped", "không phải gói nhân vật (không có parts.json)"
        old = bundle.read(data)
        source = bundle.sprites(old)
        if dry:
            return name, "planned", todo
        if old.meta:  # đã xếp chặt: xếp lại chỉ làm người chơi phải tải lại PNG
            made = encode(source, bundle.decode(old), old.rows, todo, config, astcenc, {"png": data})
        else:
            made = build(source, todo, config, astcenc)
        for profile, (packed, report) in made.items():
            receipts[profile] = {
                "key": keys[profile], "tool": version, "settings": {"atlas": config["atlas"], profile: config[profile]},
                "source": {"sha256": digest(data), "size": len(data), "width": old.size[0], "height": old.size[1],
                           "texture_bytes": old.size[0] * old.size[1] * 4},
                "output": {"sha256": digest(packed), "size": len(packed)}, "rows": len(old.rows), "check": report}
            save(out / profile / name, packed)
            save(out / "receipts" / profile / f"{name}.json", json.dumps(receipts[profile], indent=1).encode())
        return name, "built", receipts
    except Exception as error:  # một gói hỏng không được làm dừng cả lô, lý do vào manifest và mã thoát là 1
        return name, "failed", f"{type(error).__name__}: {error}"


def inputs(items, root):
    """Đổi tham số thành {đường dẫn đầu ra: file nguồn}."""
    found = {}

    def add(path, base):
        if not path.is_file():
            raise SystemExit(f"Không có file: {path}")
        name = path.resolve().relative_to(base.resolve()).as_posix()
        if found.setdefault(name, path) != path:
            raise SystemExit(f"Hai nguồn cùng tên {name}: {found[name]} và {path}")

    for item in items:
        path = Path(item.removeprefix("@"))
        if item.startswith("@"):
            for line in filter(None, map(str.strip, path.read_text().splitlines())):
                add((root or path.parent) / line, root or path.parent)
        elif path.is_dir():
            for file in sorted(path.rglob("*.zip")):
                add(file, root or path)
        else:
            add(path, root or path.parent)
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("inputs", nargs="+", help="ZIP, thư mục, hoặc @file có mỗi dòng một đường dẫn ZIP")
    parser.add_argument("--root", type=Path, help="gốc để tính đường dẫn đầu ra")
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--profile", nargs="+", choices=PROFILES, default=list(PROFILES))
    parser.add_argument("--only", nargs="+", default=["*"], help="mẫu tên, ví dụ '*/Armor/armor00/DartThrow_*'")
    parser.add_argument("--config", type=Path, default=HERE / "profiles.json")
    parser.add_argument("--align", choices=["character", "source"], help="thay atlas.align, xem atlas_pack.py")
    parser.add_argument("--astcenc", type=Path, default=os.environ.get("ASTCENC"))
    parser.add_argument("--jobs", type=int, default=min(4, os.cpu_count() or 1))
    parser.add_argument("--dry-run", action="store_true", help="chỉ đọc, kiểm nguồn và in việc sẽ làm")
    args = parser.parse_args()
    out = args.out.resolve()
    for item in args.inputs:
        source = Path(item.removeprefix("@")).resolve()
        if source.is_dir() and (out.is_relative_to(source) or source.is_relative_to(out)):
            raise SystemExit("--out và thư mục nguồn không được nằm trong nhau")
    every = inputs(args.inputs, args.root)
    if any(path.resolve().is_relative_to(out) for path in every.values()):
        raise SystemExit("Nguồn không được nằm trong --out")
    names = [n for n in sorted(every) if any(fnmatch.fnmatch(n, rule) for rule in args.only)]
    if not names:
        raise SystemExit("Không có gói nào khớp")
    config = json.loads(args.config.read_bytes())
    if args.align:
        config["atlas"]["align"] = args.align
    astcenc = texture_compress.verify(args.astcenc) if "astc4x4" in args.profile and not args.dry_run else None
    version = tool_version()  # chốt trước khi chia việc, để code bị sửa giữa lượt không làm biên nhận lệch nhau
    jobs = [(every[n], n, out, args.profile, config, astcenc, args.dry_run, version) for n in names]
    with ProcessPoolExecutor(max(1, args.jobs)) as pool:
        results = list(pool.map(convert, jobs, chunksize=4))

    groups = {}
    for name, state, detail in results:
        groups.setdefault(state, {})[name] = detail
    done = {**groups.get("built", {}), **groups.get("kept", {})}
    totals = {}
    for profile in args.profile:
        rows = [detail[profile] for detail in done.values()]
        totals[profile] = {"files": len(rows)} | {
            f"{side}_{key}": sum(pick(r) for r in rows) for side, key, pick in (
                ("source", "zip_bytes", lambda r: r["source"]["size"]), ("output", "zip_bytes", lambda r: r["output"]["size"]),
                ("source", "texture_bytes", lambda r: r["source"]["texture_bytes"]),
                ("output", "texture_bytes", lambda r: r["check"]["texture_bytes"]))}
    print(" · ".join(f"{state} {len(rows)}" for state, rows in sorted(groups.items())))
    for profile, row in totals.items():
        if row["files"]:
            print(f"{profile}: {row['files']} gói, ZIP {row['source_zip_bytes']} -> {row['output_zip_bytes']} byte, "
                  f"texture {row['source_texture_bytes']} -> {row['output_texture_bytes']} byte")
    for name, reason in groups.get("failed", {}).items():
        print(f"LỖI {name}: {reason}", file=sys.stderr)
    if not args.dry_run:
        # Chỉ ghi nội dung, không ghi giờ chạy hay gói nào vừa dựng, nên hai lượt giống nhau cho cùng manifest.
        save(out / "manifest.json", json.dumps({
            "version": bundle.VERSION, "complete": "failed" not in groups, "selection": args.only, "tool": version,
            "config": config, "totals": totals, "failed": groups.get("failed", {}), "skipped": groups.get("skipped", {}),
            "packs": {n: {p: {"sha256": r["output"]["sha256"], "size": r["output"]["size"], **r["check"]}
                          for p, r in done[n].items()} | {"source": next(iter(done[n].values()))["source"]}
                      for n in sorted(done)}}, ensure_ascii=False, indent=1).encode())
    return 1 if "failed" in groups else 0


if __name__ == "__main__":
    sys.exit(main())
