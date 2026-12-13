"""Đóng các sheet đã kiểm tra vào một ZIP độc lập cho Unity Editor."""
import argparse
import hashlib
import json
import re
import shutil
import tempfile
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from PIL import Image, ImageDraw

from legacy_profile import BASE_CANVAS


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def gif_delays(count, frame_ms):
    # GIF dùng đơn vị 10 ms. Làm tròn thời điểm tích lũy để giữ đúng thời lượng cả clip.
    ticks = [round(i * frame_ms / 10) for i in range(count + 1)]
    delays = [(end - start) * 10 for start, end in zip(ticks, ticks[1:])]
    if any(delay < 10 for delay in delays):
        raise ValueError("Tốc độ vượt độ phân giải thời gian của GIF")
    return delays


def preview(src, manifest, path):
    w, h = manifest["canvas"]
    with Image.open(src) as sheet:
        frames = []
        for index in range(len(manifest["frames"])):
            board = Image.new("RGB", (w * 4, (h+22)*2), "#33343c")
            draw = ImageDraw.Draw(board)
            for i, direction in enumerate(manifest["directions"]):
                cell = next(c for c in manifest["cells"] if c["direction"] == direction and c["local_frame"] == index)
                x, y, _, _ = cell["rect"]
                sprite = sheet.crop((x,y,x+w,y+h))
                left, top = i%4*w, i//4*(h+22)
                board.paste(sprite, (left,top), sprite)
                draw.text((left+w//2-10, top+h), direction, fill="white")
            frames.append(board)
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=gif_delays(len(frames), manifest["cell_duration_ms"]), loop=0, optimize=False, disposal=2)
    with Image.open(path) as animation:
        if animation.n_frames != len(frames):
            raise ValueError("GIF thiếu frame")


def package(render, model, action, output):
    info = json.loads(model.read_text())
    config = model.parent / info["render"]["config"]
    clip = model.parent / info["render"]["actions"][action]
    meta = json.loads((render/"sheets/manifest.json").read_text())
    checks = json.loads((render/"qa.json").read_text())
    if len(checks) != len(meta["cells"]) or any(c["alpha"] or c["rgb"] for c in checks):
        raise ValueError("QA sheet tám hướng chưa đạt")
    groups = json.loads(config.read_text())["bundle_groups"]
    provenance = dict(glb_sha256=info["release"]["bang_parts"]["sha256"], designer_commit=info["render"]["designer_commit"],
                      blender="5.3.0", config_sha256={p.name:sha(p) for p in [model,config,clip]})
    write_package(render / "sheets", meta, groups, provenance, output)


def client_anchor(canvas):
    """Legacy GIF đặt gốc Client ở góc dưới trái canvas cơ sở, rồi padding đối xứng."""
    w, h = canvas
    dw, dh = w - BASE_CANVAS[0], h - BASE_CANVAS[1]
    if dw < 0 or dh < 0 or dw % 2 or dh % 2:
        raise ValueError("Canvas A3 phải là canvas Legacy cơ sở mở rộng đối xứng")
    return [dw // 2, h - dh // 2]


def write_package(sheets, meta, groups, provenance, output):
    cells, roles = meta["cells"], meta["roles"]
    action = meta["client_action"]
    if meta["asset_id"] != "armor00" or not re.fullmatch(r"[A-Za-z0-9_]+", action):
        raise ValueError("Asset hoặc Action khác thư mục build")
    if sorted(r for g in groups for r in g["layers"]) != sorted(roles):
        raise ValueError("Nhóm bundle thiếu hoặc trùng layer")
    dirs = meta["directions"]
    count = len(meta["frames"])
    if dirs != "S SW W NW N NE E SE".split() or not count or len(cells) != count*8:
        raise ValueError("Thiếu frame hoặc hướng")
    bundles = []
    for group in groups:
        for i, direction in enumerate(dirs):
            address = f"{action}_{i}"
            sprites = []
            selected = [c for c in cells if c["direction"]==direction]
            if [c["local_frame"] for c in selected] != list(range(count)):
                raise ValueError("Thứ tự frame sai")
            for layer_row, role in enumerate(group["layers"]):
                for c in selected:
                    x,y,w,h = c["rect"]
                    row = len(group["layers"])-1-layer_row
                    sprites.append(dict(name=f"{role}_{c['client_frame']:04d}", sheet=f"sprites/{role}.png",
                                        source_rect=[x,y,w,h], atlas_rect=[c["local_frame"]*w,row*h,w,h]))
            bundles.append(dict(path=f"{group['path']}/{address}.unity3d",address=address,direction_id=i,
                                width=count*meta["canvas"][0],height=len(group["layers"])*meta["canvas"][1],sprites=sprites))
    w, h = meta["canvas"]
    ax, ay = client_anchor(meta["canvas"])
    # Pivot chiếu từ Blender vẫn giữ riêng; Unity dùng gốc tọa độ Client của GIF Legacy.
    meta.update(client_anchor_px_top_left=[ax, ay], bundles=bundles, groups=groups,
                import_settings=dict(ppu=100,pivot_normalized=[ax/w,(h-ay)/h],filter="Point",
                mipmaps=False,compression="Uncompressed",alpha="RGBA32",atlas_rect_origin="bottom-left"),
                provenance=provenance)
    output.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(dir=output) as tmp:
        root = Path(tmp)
        for d in ["sprites","unity/Editor","preview"]:
            (root/d).mkdir(parents=True)
        for role, name in list(meta["sheets"].items()):
            relative = "sprites/"+name
            shutil.copyfile(sheets/name,root/relative)
            meta["sheets"][role] = relative
        (root/"manifest.json").write_text(json.dumps(meta,indent=2)+"\n")
        shutil.copyfile(Path(__file__).parent/"unity/Editor/BuildCharacterBundles.cs",root/"unity/Editor/BuildCharacterBundles.cs")
        preview(root/meta["sheets"]["combined"], meta, root/"preview"/(action+".gif"))
        target = output / f"{meta['asset_id']}-{action}-8dir.zip"
        with ZipFile(root/"package.zip","w",compression=ZIP_DEFLATED) as bundle:
            for file in sorted(root.rglob("*")):
                if file.is_file() and file.name!="package.zip":
                    entry = ZipInfo(file.relative_to(root).as_posix())
                    entry.external_attr = 0o100644 << 16
                    bundle.writestr(entry, file.read_bytes(), compress_type=ZIP_DEFLATED)
        (root/"package.zip").replace(target)
        print(target,sha(target))


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("render",type=Path)
    parser.add_argument("model",type=Path)
    parser.add_argument("action")
    parser.add_argument("output",type=Path)
    package(**vars(parser.parse_args()))
