"""Dựng trọn bộ sprite trong thư mục trống từ GLB, ba JSON và Designer Skill đã ghim."""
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
    p.add_argument("--glb", type=Path, help="Dùng GLB đã tải, vẫn kiểm SHA")
    args = p.parse_args()
    model, out = args.model.resolve(), args.out.resolve()
    info = json.loads(model.read_text())
    skill = args.designer.resolve()/".agents/skills/agent-designer"
    rev = subprocess.check_output(["git","-C",args.designer,"rev-parse","HEAD"], text=True).strip()
    if rev != info["render"]["designer_commit"]:
        raise ValueError("Checkout Designer Skill sai commit")
    run("git","-C",args.designer,"diff","--quiet","HEAD","--",".agents/skills/agent-designer")
    version = subprocess.check_output(["blender","--version"],text=True).splitlines()[0]
    if version.strip() != "Blender 5.3.0":
        raise ValueError("Cần Blender 5.3.0: " + version)
    out.mkdir(exist_ok=True, parents=True)
    if any(out.iterdir()):
        raise ValueError("Chọn thư mục output trống cho fresh build")
    src = info["release"]["bang_parts"]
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
