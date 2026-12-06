"""Đóng các sheet đã kiểm tra vào một ZIP độc lập cho Unity Editor."""
import argparse
import hashlib
import json
import shutil
import tempfile
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from PIL import Image, ImageDraw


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
    render_info = info["render"]
    config = model.parent / render_info.get("action_configs", {}).get(action, render_info["config"])
    clip = model.parent / info["render"]["actions"][action]
    meta = json.loads((render/"sheets/manifest.json").read_text())
    checks = json.loads((render/"qa.json").read_text())
    cells, roles = meta["cells"], meta["roles"]
    mapping = json.loads(config.read_text())
    groups = mapping["bundle_groups"]
    if sorted(r for g in groups for r in g["layers"]) != sorted(roles):
        raise ValueError("Nhóm bundle thiếu hoặc trùng layer")
    dirs = meta["directions"]
    count = len(meta["frames"])
    if (dirs != "S SW W NW N NE E SE".split() or len(cells) != count*8
            or len(checks)!=len(cells) or any(c["alpha"] or c["rgb"] for c in checks)):
        raise ValueError("QA sheet tám hướng chưa đạt")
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
    # Lề dọc của Attack nằm ngoài canvas 240 px ban đầu; giữ cùng gốc đặt sprite trong Unity.
    padding=(meta["canvas"][1]-240)//2
    input_hashes={p.name:sha(p) for p in (model,config,clip)}
    weapon=json.loads(clip.read_text()).get("weapon")
    if weapon:
        weapon_file=clip.parent/weapon
        input_hashes[weapon_file.name]=sha(weapon_file)
        item=weapon_file.parent/json.loads(weapon_file.read_text())["asset"]
        input_hashes[item.name]=sha(item)
    meta.update(bundles=bundles, groups=groups, import_settings=dict(ppu=100,pivot_normalized=[0,padding/meta["canvas"][1]],filter="Point",
                mipmaps=False,compression="Uncompressed",alpha="RGBA32",atlas_rect_origin="bottom-left"),
                provenance=dict(glb_sha256=mapping["source_glb_sha256"] if "scene_archive" in mapping else info["release"]["bang_parts"]["sha256"], designer_commit=info["render"]["designer_commit"],
                                blender="5.3.0",config_sha256=input_hashes))
    if "scene_archive" in mapping:
        meta["provenance"].update(scene_sha256=mapping["source_sha256"], scene_archive_sha256=mapping["scene_archive"]["sha256"])
    output.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(dir=output) as tmp:
        root = Path(tmp)
        for d in ["sprites","unity/Editor","preview"]:
            (root/d).mkdir(parents=True)
        for role, name in list(meta["sheets"].items()):
            relative = "sprites/"+name
            shutil.copyfile(render/"sheets"/name,root/relative)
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
