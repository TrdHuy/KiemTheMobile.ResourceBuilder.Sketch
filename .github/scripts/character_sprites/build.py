"""Dựng trọn bộ sprite trong thư mục trống từ GLB, YAML hoặc ba JSON và Designer Skill đã ghim."""
import argparse
import json
from pathlib import Path
import subprocess
from urllib.parse import urlparse

from package import package, sha


def run(*args):
    subprocess.run(list(map(str, args)), check=True)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--model", required=True, type=Path)
    p.add_argument("--action", required=True)
    p.add_argument("--designer", required=True, type=Path, help="Checkout repo tổng có Designer Skill")
    p.add_argument("--out", required=True, type=Path)
    p.add_argument("--verifier", type=Path, help="Bản QA đã ghim cho render YAML")
    p.add_argument("--glb", type=Path, help="Dùng GLB đã tải, vẫn kiểm SHA")
    p.add_argument("--render-workers", type=int, help="Override YAML render worker count for benchmarking; default auto")
    p.add_argument("--adapter-tools", type=Path)
    p.add_argument("--variant", choices=("auto", "legacy", "a3"), default="auto")
    p.add_argument("--adapter-only", action="store_true", help="Chỉ render Legacy Adapter, A3 do job khác render")
    args = p.parse_args()
    model, out = args.model.resolve(), args.out.resolve()
    version = subprocess.check_output(["blender","--version"],text=True).splitlines()[0]
    if version.strip() != "Blender 5.3.0":
        raise ValueError("Cần Blender 5.3.0: " + version)
    out.mkdir(exist_ok=True, parents=True)
    if any(out.iterdir()):
        raise ValueError("Chọn thư mục output trống cho fresh build")
    if model.suffix == ".yml":
        from recipe_build import build_recipe
        build_recipe(model, args.action, args.designer.resolve(), out, args.glb, args.verifier, args.render_workers,
                     args.adapter_tools, args.variant, args.adapter_only)
        return
    if args.adapter_only:
        p.error("--adapter-only chỉ hỗ trợ recipe YAML")
    if args.render_workers is not None:
        p.error("--render-workers chỉ hỗ trợ recipe YAML")
    info = json.loads(model.read_text())
    skill = args.designer.resolve()/".agents/skills/agent-designer"
    rev = subprocess.check_output(["git","-C",args.designer,"rev-parse","HEAD"], text=True).strip()
    if rev != info["render"]["designer_commit"]:
        raise ValueError("Checkout Designer Skill sai commit")
    run("git","-C",args.designer,"diff","--quiet","HEAD","--",".agents/skills/agent-designer")
    src = info["release"]["bang_parts"]
    if (info["release"]["url"] != "https://github.com/TrdHuy/KiemTheMobile.ResourceBuilder.Sketch/releases/tag/models-3d"
            or info["release"]["tag"] != "models-3d" or src["file"] != "Armor00-Rodin-BANG-Parts.glb"
            or src["sha256"] != "276adcd54f93c66e446683dc50753d9976f300051ab021ca878387b85458be50"):
        raise ValueError("Nguồn GLB khác bản Armor00 BANG đã duyệt")
    if args.glb:
        glb = args.glb.resolve()
    else:
        url = urlparse(info["release"]["url"])
        repository = "/".join(url.path.strip("/").split("/")[:2])
        run("gh","release","download",info["release"]["tag"],"-R",repository,"-p",src["file"],"-D",out)
        glb = out/src["file"]
    if sha(glb) != src["sha256"]:
        raise ValueError("SHA-256 của GLB khác model.json")
    scripts = Path(__file__).resolve().parent
    config = model.parent / info["render"]["config"]
    clip = model.parent / info["render"]["actions"][args.action]
    run("blender","-b","--factory-startup","--python-exit-code","1","-P",scripts/"prepare_model.py","--",
        "--glb",glb,"--config",config,"--reference",skill/"reference/actions-111.blend","--out",out)
    run("bash",skill/"layers/build-sprite-sheets.sh",out/"rig.blend",out/"prepared.model.json",clip,out/"render")
    package(out/"render",model,args.action,out)


if __name__=="__main__":
    main()
