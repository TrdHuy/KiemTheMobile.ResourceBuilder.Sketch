#!/usr/bin/env python3
"""Dựng gói hiệu ứng của một style: dung_hieu_ung.py UI/<Style> [godot]. Ghi hieu-ung.json, ảnh và các tệp .luoi vào asset/nhan-ten/.
Shader nằm sẵn ở đó, công cụ chỉ đọc. Phần riêng của style ở nguon/nhan-ten/: dung_anh.py có anh(style), dung_luoi.gd có dung(goi, so_lieu).
Cần pillow numpy scipy và Godot 4.7."""
import json, subprocess, sys, tempfile
from pathlib import Path
from dong_goi import phan_rieng


def main(style, godot='godot'):
    style, day = Path(style).resolve(), Path(__file__).resolve().parent
    ra = style / 'asset/nhan-ten'
    anh, so_lieu = phan_rieng(style, 'dung_anh').anh(style)
    for _, tep, im, _ in anh:
        im.save(ra / tep, optimize=True)
    with tempfile.TemporaryDirectory() as tam:
        (Path(tam) / 'project.godot').write_text('config_version=5\n')
        (Path(tam) / 'vao.json').write_text(json.dumps({'anh': [[ten, tep, mip] for ten, tep, _, mip in anh], 'so_lieu': so_lieu}))
        log = subprocess.run([godot, '--headless', '--path', tam, '--script', day / 'dung_hieu_ung.gd', '--', f'--vao={tam}/vao.json',
                              f'--rieng={style}/nguon/nhan-ten/dung_luoi.gd', f'--ra={ra}'], capture_output=True, text=True, timeout=120)
    print(log.stdout)
    # bản headless có thể in lỗi nội bộ vô hại về TEXTURE, nên chỉ xét lỗi script, lỗi shader và kết quả nạp thử
    if 'XONG' not in log.stdout or 'SCRIPT ERROR' in log.stderr or 'SHADER ERROR' in log.stderr:
        raise SystemExit(log.stderr or 'Godot không báo XONG')
    ke = json.loads((ra / 'hieu-ung.json').read_bytes())
    dung = {m['luoi']['tep'] for h in ke['hieu_ung'].values() for m in h['muc'].values()}
    if thua := {p.name for p in ra.glob('*.luoi')} - dung:
        raise SystemExit(f'lưới thừa, xóa tay: {sorted(thua)}')


if __name__ == '__main__':
    main(*sys.argv[1:])
