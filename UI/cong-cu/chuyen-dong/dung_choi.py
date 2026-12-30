#!/usr/bin/env python3
"""Dựng trang thử chuyển động và âm thanh của một style ra web (Godot, không thread).
dung_choi.py UI/<Style> --client <ktmcli>/client --am <thư mục âm> --mau <web_nothreads_release.zip> --godot <Godot 4.7> --tam <project tạm> --ra <thư mục web>
Gom hình đúng danh sách code nhắc tới, chép hiệu ứng, chép vài tệp của ktmcli để so với bản đang có trong game, rồi xuất."""
import argparse, json, re, shutil, subprocess, sys
from pathlib import Path
from PIL import Image

CLIENT = ['button_audio.gd', 'skill_slot.gd', 'skill_light.gdshader', 'stick.gd', 'stick_light.gdshader', 'ink_box.gd']
# Trang duyệt chạy http nên trình duyệt không cho AudioWorklet; Godot chỉ cần nó để hỏi vị trí đang phát. Bỏ phép chặn và phần đó.
VA_HTTP = [('if (!Features.isSecureContext()) {', 'if (false) {'),
           ('ctx.audioWorklet.addModule(path);return ctx.dest', '(ctx.audioWorklet?ctx.audioWorklet.addModule(path):null);return ctx.dest'),
           ('async connectPositionWorklet(start){', 'async connectPositionWorklet(start){if(!GodotAudio.ctx.audioWorklet){if(start){this.start()}return}')]
CONG_CU = Path(__file__).resolve().parent


def ghi_hinh(nguon, ten, ra, canh=0):
    im = Image.open(nguon).convert('RGBA' if ten != 'nen' else 'RGB')
    if canh and max(im.size) > canh:
        im.thumbnail((canh, canh), Image.LANCZOS)
    im.save(ra / f"{ten.replace('/', '__')}.bin", 'WEBP', quality=90, lossless=ten == 'vet_muc', exact=True)


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument('style', type=Path)
    for k in ('client', 'am', 'mau', 'godot', 'tam', 'ra'):
        a.add_argument('--' + k, type=Path, required=True)
    a.add_argument('--nguoi', type=Path, help='hình nhân vật đứng giữa màn, lấy từ game nên không để trong repo; thiếu thì bỏ trống')
    a = a.parse_args()
    asset, choi = a.style / 'asset', a.style / 'nguon/chuyen-dong/choi'
    p, d = a.tam, a.tam / 'du-lieu'
    for t in (d, p / 'hieu-ung', p / 'client', p / 'ra', a.ra):
        t.mkdir(parents=True, exist_ok=True)
    for f in choi.iterdir():
        if f.suffix in ('.gd', '.tscn', '.godot', '.cfg'):
            shutil.copy(f, p)
    for f in [*CONG_CU.glob('*.gd'), *(asset / 'chuyen-dong').glob('*.gdshader')]:
        shutil.copy(f, p / 'hieu-ung')
    for f in CLIENT:
        shutil.copy(a.client / 'src/ui' / f, p / 'client')
    # hình: mọi "nhóm/tên" trong code, hoặc tên món đứng riêng
    code = '\n'.join(f.read_text() for f in p.glob('*.gd'))
    nhom = {t.name: {f.stem: f for f in (t / 'mon').glob('*.png')} for t in asset.iterdir() if (t / 'mon').is_dir()}
    chuoi, mon, bang = set(re.findall(r'"([\w/-]+)"', code)), {}, {}
    for g, ds in nhom.items():
        bang[g] = json.loads((asset / g / 'ui.json').read_text())['mon']
        for t in ds:
            if f'{g}/{t}' in chuoi or (t in chuoi and g in ('hud', 'chung', 'ky-nang', 'vat-pham')):
                mon[f'{g}/{t}'] = bang[g][t]
                ghi_hinh(ds[t], f'{g}/{t}', d, 700 if g not in ('ky-nang', 'chan-dung', 'vat-pham') else 256)
    (d / 'mon.json').write_text(json.dumps(mon))
    ghi_hinh(choi / 'nen.webp', 'nen', d)
    Image.open(choi / 'nen.webp').convert('RGBA').resize((360, 237)).save(d / 'nen_ban_do.bin', 'WEBP', quality=85)
    trong = d / 'trong.bin'
    Image.new('RGBA', (4, 4)).save(trong, 'WEBP', lossless=True)
    ghi_hinh(a.nguoi or trong, 'nguoi', d)
    for t in ('vet_muc', 'dau_an'):
        ghi_hinh(asset / f'chuyen-dong/mon/{t}.png', t, d)
    font = json.loads((a.style / 'cau-hinh/bo.json').read_text())['font']
    for t in ('Title', 'Text'):
        shutil.copy(asset / f'font/{font[t]}.ttf', d / f'{t}.bin')
    shutil.copy(asset / 'chuyen-dong/chuyen-dong.json', d)
    shutil.copy(a.am / 'am.json', d)
    for t in json.loads((a.am / 'am.json').read_text())['am'].values():
        for f in t['tep']:
            shutil.copy(a.am / f, d / f'{Path(f).stem}.bin')
    cfg = (p / 'export_presets.cfg').read_text().replace('[preset.0.options]\n', f'[preset.0.options]\n\ncustom_template/release="{a.mau.resolve()}"', 1)
    (p / 'export_presets.cfg').write_text(cfg)
    r = subprocess.run([a.godot, '--headless', '--path', p, '--export-release', 'Web', (p / 'ra/index.html').resolve()], capture_output=True, text=True)
    bao = r.stdout + r.stderr
    print('\n'.join(x for x in bao.splitlines() if re.search('error|warning|at:', x, re.I))[:4000])
    if r.returncode or not (p / 'ra/index.pck').exists() or 'SCRIPT ERROR' in bao:
        sys.exit('xuất hỏng')
    js = (p / 'ra/index.js').read_text()
    for cu, moi in VA_HTTP:
        if js.count(cu) != 1:
            sys.exit(f'bản Godot này đổi chỗ cần vá: {cu}')
        js = js.replace(cu, moi)
    (p / 'ra/index.js').write_text(js)
    shutil.copytree(p / 'ra', a.ra, dirs_exist_ok=True)
    print(f'{len(mon)} hình,', ', '.join(f'{f.name} {f.stat().st_size / 1e6:.1f} MB' for f in sorted(a.ra.glob('index.*')) if f.stat().st_size > 1e5))


main()
