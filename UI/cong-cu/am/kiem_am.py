#!/usr/bin/env python3
"""Kiểm âm giao diện: kiem_am.py UI/<Style> [--nhanh]. Style không có âm thì bỏ qua.

Luôn kiểm file, định dạng WAV, mã băm và bảng client đọc. Không có --nhanh thì dựng lại cả bộ để so từng byte, rồi kiểm
độ dài, độ to, độ chói, tiếng tách và độ khác nhau giữa các âm; cần đúng thư viện trong requirements.txt.
"""
import argparse, hashlib, json, sys, wave
from pathlib import Path
import numpy as np
import tong_hop as th

LECH_TO, CHOI, KHAC_NHAU = .5, .06, 1.   # dB quanh mức chung; phần năng lượng trên 8 kHz; độ khác tối thiểu giữa hai biến thể
KHOA = {'nhom', 'tep', 'gain_db', 'toi_da', 'cach_ms', 'lech_cao_do'}


def doc_wav(tep):
    with wave.open(str(tep)) as w:
        if (w.getnchannels(), w.getsampwidth(), w.getframerate()) != (1, 2, th.TAN_SO):
            raise ValueError('không phải mono 48 kHz PCM16')
        return np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(np.int64)


def kiem_goi(thu_muc, quy_uoc, loi):
    """Trả {tên file: mẫu PCM}."""
    bang = json.loads((thu_muc / 'am.json').read_bytes())['am']
    ke = {m['tep']: m for m in json.loads((thu_muc / 'manifest.json').read_bytes())['tep']}
    khai = [t for m in bang.values() for t in m['tep']]
    if set(bang) != set(quy_uoc):
        loi.append(f'lệch danh sách âm: {sorted(set(bang) ^ set(quy_uoc))}')
    for ten, m in bang.items():
        if set(m) != KHOA or not (m['gain_db'] <= 0 < m['toi_da'] and m['cach_ms'] >= 0 and 0 <= m['lech_cao_do'] <= .06):
            loi.append(f'{ten}: thông số phát sai')
        if len(m['tep']) < quy_uoc.get(ten, {}).get('it_nhat', 1):
            loi.append(f'{ten}: mới có {len(m["tep"])} biến thể')
    if not set(khai) == set(ke) == {p.name for p in thu_muc.iterdir()} - {'am.json', 'manifest.json'} or len(khai) != len(set(khai)):
        loi.append('danh sách file trong am.json, manifest.json và thư mục không khớp')
    ra = {}
    for t in sorted(set(khai) & set(ke)):
        try:
            y = ra[t] = doc_wav(thu_muc / t)
        except (OSError, EOFError, ValueError, wave.Error) as e:
            loi.append(f'{t}: {e}')
            continue
        if hashlib.sha256((thu_muc / t).read_bytes()).hexdigest() != ke[t]['sha256']:
            loi.append(f'{t}: sai mã băm')
        if not len(y) or abs(y).max() < 1000:
            loi.append(f'{t}: gần như lặng')
        elif abs(y).max() >= 32767:
            loi.append(f'{t}: chạm trần')
    return ra


def kiem_chat(cau_hinh, am, loi):
    """am: {tên âm: {tên file: mẫu trong khoảng -1..1}}."""
    chung, van = cau_hinh['chung'], {}
    for ten, tep in am.items():
        for t, y in tep.items():
            d, (ngan, dai) = th.do(y), cau_hinh['am'][ten]['dai']
            sai = {
                f'dài {d["dai_ms"]} ms, ngoài {ngan}-{dai}': not ngan <= d['dai_ms'] <= dai,
                f'đỉnh {d["dinh_dbfs"]} dBFS, quá {chung["dinh"]}': d['dinh_dbfs'] > chung['dinh'],
                f'độ to {d["do_to"]}, lệch {chung["do_to"]}': abs(d['do_to'] - chung['do_to']) > LECH_TO,
                f'chói, {d["tren_8k"]:.0%} năng lượng trên 8 kHz': d['tren_8k'] > CHOI,
                'tiếng tách ở đầu': abs(y[:3]).max() > .02 * abs(y).max(),
                'tiếng tách ở cuối': abs(y[-th.mau(chung['le']) - 3:]).max() > .001,
                'lệch khỏi đường 0': abs(y.mean()) > .002,
            }
            loi += [f'{t}: {k}' for k, v in sai.items() if v]
            van[t] = ten, th.dau_van(y)
    for t, (ten, v) in van.items():
        gan = {n: min((th.khac(v, w), u) for u, (m, w) in van.items() if u != t and (m == ten) == n)
               for n in ((True, False) if len(am[ten]) > 1 else (False,))}
        if True in gan and gan[True][0] < KHAC_NHAU:
            loi.append(f'{t}: gần như trùng {gan[True][1]}')
        if gan[False][0] <= gan.get(True, (0,))[0]:
            loi.append(f'{t}: giống {gan[False][1]} hơn biến thể cùng âm')


def kiem(style, nhanh):
    loi, style = [], Path(style).resolve()
    thu_muc = style / 'asset/am'
    if not (style / 'cau-hinh/am.yml').exists() and not thu_muc.exists():
        return loi, 'không có âm'
    pcm = kiem_goi(thu_muc, json.loads((style.parent / 'quy-uoc/am.json').read_bytes())['am'], loi)
    if not nhanh and not loi:
        import dung_am
        cau_hinh, quy_uoc = dung_am.doc(style)
        moi = dung_am.dung(cau_hinh, quy_uoc)
        loi += [f'{t}: dựng lại ra khác, chạy dung_am.py {style.name}' for t in moi
                if not (thu_muc / t).exists() or (thu_muc / t).read_bytes() != moi[t]]
        if not loi:
            bang = json.loads(moi['am.json'])['am']
            kiem_chat(cau_hinh, {ten: {t: pcm[t] / 32767 for t in m['tep']} for ten, m in bang.items()}, loi)
    return loi, f'{len(pcm)} file âm'


if __name__ == '__main__':
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument('style')
    a.add_argument('--nhanh', action='store_true', help='chỉ kiểm file, không dựng lại')
    a = a.parse_args()
    loi, tom = kiem(a.style, a.nhanh)
    print('\n'.join(loi) or 'ĐẠT', '|', Path(a.style).name, '|', tom)
    sys.exit(bool(loi))
