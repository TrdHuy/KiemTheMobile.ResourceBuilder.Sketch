"""Vẽ khung hiệu ứng bằng Godot. Cần Godot 4.7.2 và màn hình (Linux không màn hình thì tự chạy Xvfb)."""
import json
import math
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

import numpy as np
from PIL import Image

RONG = 2048
HERE = Path(__file__).resolve().parent


def thoi_diem(n, lap):
    return [i / n if lap else (i + 0.5) / n for i in range(n)]


def goc_bay(huong):
    """Hướng 0 bay xuống, 4 sang trái, 8 lên, 12 sang phải. Góc 0 là sang phải, tăng theo chiều kim đồng hồ."""
    return [math.radians((90 + 22.5 * d) % 360) for d in range(16)] if huong == 16 else [0.0]


def chay(godot, du_an, viec):
    lenh = [godot, "--path", du_an, "--script", "res://ve.gd", "--rendering-driver", "opengl3", "--audio-driver", "Dummy",
            "--disable-vsync", "--", viec]
    if not os.environ.get("DISPLAY"):
        lenh = ["xvfb-run", "-a", "-s", "-screen 0 640x480x24", *lenh]
    ket_qua = subprocess.run([str(x) for x in lenh], capture_output=True, text=True, timeout=3000,
                             env={**os.environ, "LIBGL_ALWAYS_SOFTWARE": "1"})  # vẽ bằng CPU: máy nào cũng ra như nhau
    log = ket_qua.stdout + ket_qua.stderr
    if ket_qua.returncode or "ERROR" in log:
        raise SystemExit("Godot vẽ lỗi:\n" + log[-4000:])


def ve(kho, ds, godot):
    """Trả lần lượt (hiệu ứng, [hướng][khung] ảnh float premultiplied o x o x 4)."""
    if not ds:
        return
    with tempfile.TemporaryDirectory() as tam:
        tam, viec = Path(tam), []
        shutil.copytree(HERE / "godot", tam / "p")
        for path in kho.shader_dir.glob("*.gdshader*"):
            shutil.copy(path, tam / "p")
        for i, h in enumerate(ds):
            d = h.du_lieu
            viec.append({**{k: d[k] for k in ("shader", "o", "co", "lech", "hat_giong", "thong_so")}, "ra": str(tam / str(i)),
                         "cot": RONG // d["o"], "t": thoi_diem(d["khung"], d["lap"]), "huong": goc_bay(d["huong"]),
                         "vat": str((kho.vat_dir / f"{d['vat']}.png").resolve()) if "vat" in d else ""})
        (tam / "viec.json").write_text(json.dumps({"nhieu": str((kho.shader_dir / "nhieu.png").resolve()), "ds": viec}))
        chay(godot, tam / "p", tam / "viec.json")
        for i, h in enumerate(ds):
            o, cot, ra = h.du_lieu["o"], viec[i]["cot"], []
            for k in range(len(viec[i]["huong"])):
                with Image.open(tam / f"{i}_{k}.png") as image:
                    a = np.asarray(image.convert("RGBA"))
                ra.append([a[j // cot * o:(j // cot + 1) * o, j % cot * o:(j % cot + 1) * o] for j in range(h.du_lieu["khung"])])
            yield h, ra
