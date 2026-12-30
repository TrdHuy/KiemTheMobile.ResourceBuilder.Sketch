#!/usr/bin/env python3
"""Dựng âm giao diện của một style: dung_am.py UI/<Style> [--ra thư-mục]. Đọc cau-hinh/am.yml, ghi asset/am/.

Ghi <tên>_<số>.wav, am.json (bảng client đọc) và manifest.json (nguồn gốc, seed, số đo, mã băm).
"""
import argparse, hashlib, io, json, wave
from importlib.metadata import version
from pathlib import Path
import numpy as np
import yaml
import tong_hop as th

KHOA = dict(d.split('==') for d in (Path(__file__).parent / 'requirements.txt').read_text().split())


def doc(style):
    """(cấu hình của style, quy ước chung của mọi style)."""
    style = Path(style).resolve()
    return yaml.safe_load((style / 'cau-hinh/am.yml').read_text()), json.loads((style.parent / 'quy-uoc/am.json').read_bytes())['am']


def goi_wav(y):
    tep = io.BytesIO()
    with wave.open(tep, 'wb') as w:
        w.setparams((1, 2, th.TAN_SO, 0, 'NONE', 'NONE'))
        w.writeframes(y.astype('<i2').tobytes())
    return tep.getvalue()


def dung(c, quy_uoc):
    """{tên file: byte} của cả bộ."""
    if lech := {t: version(t) for t, v in KHOA.items() if version(t) != v}:
        raise SystemExit(f'Thư viện khác bản đã khóa trong requirements.txt: {lech}')
    if lech := set(c['am']) ^ set(quy_uoc):
        raise SystemExit(f'am.yml lệch danh sách trong quy-uoc/am.json: {sorted(lech)}')
    ra, bang, ke = {}, {}, []
    for ten, am in c['am'].items():
        tep = [f'{ten}_{k}.wav' for k in range(1, am['bien_the'] + 1)]
        choi = am['choi']
        bang[ten] = {'nhom': quy_uoc[ten]['nhom'], 'tep': tep, 'gain_db': choi['gain'], 'toi_da': choi['toi_da'],
                     'cach_ms': choi['cach_ms'], 'lech_cao_do': choi['lech_cao_do']}
        for k, t in enumerate(tep, 1):
            y = th.dung(am, k, c['chung'])
            if abs(y).max() > 32767:
                raise SystemExit(f'{t}: vượt thang PCM16')
            ra[t] = goi_wav(y)
            ke.append({'id': ten, 'tep': t, 'seed': [am['seed'], k], **th.do(y / 32767), 'sha256': hashlib.sha256(ra[t]).hexdigest()})
    dau = {'schema': c['schema'], 'tan_so': th.TAN_SO, 'kenh': 1, 'kieu': 'PCM16'}
    ra['am.json'] = viet({**dau, 'am': bang}, 'am')
    ra['manifest.json'] = viet({**dau, 'nguon': c['nguon'], 'cong_cu': KHOA, 'tep': ke}, 'tep')
    return ra


def viet(d, khoa):
    """JSON mỗi mục một dòng."""
    muc = d[khoa]
    dong = [json.dumps(m, ensure_ascii=False) for m in muc] if isinstance(muc, list) else \
        [f'{json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}' for k, v in muc.items()]
    mo, dong_lai = '[]' if isinstance(muc, list) else '{}'
    dau = ''.join(f' {json.dumps(k)}: {json.dumps(v, ensure_ascii=False)},\n' for k, v in d.items() if k != khoa)
    return ('{\n' + dau + f' "{khoa}": {mo}\n  ' + ',\n  '.join(dong) + f'\n {dong_lai}\n}}\n').encode()


if __name__ == '__main__':
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument('style')
    a.add_argument('--ra', type=Path, help='thư mục khác, mặc định asset/am của style')
    a = a.parse_args()
    ra = a.ra or Path(a.style) / 'asset/am'
    ra.mkdir(parents=True, exist_ok=True)
    tep = dung(*doc(a.style))
    for p in ra.glob('*.wav'):
        if p.name not in tep:
            p.unlink()
    for t, d in tep.items():
        (ra / t).write_bytes(d)
    print(f'{len(tep) - 2} file, {sum(map(len, tep.values())) / 1e3:.0f} KB')
