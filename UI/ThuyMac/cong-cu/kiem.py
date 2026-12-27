#!/usr/bin/env python3
"""Kiểm bộ UI: đủ món, nền trong suốt, lề hợp lệ, bảng màn trỏ đúng món. CI chạy file này cho mọi PR sửa UI/."""
import json,sys
from fnmatch import fnmatch
from pathlib import Path
import numpy as np
from PIL import Image
from nguon import T
from lap import LAT,MAN
G=Path(__file__).resolve().parents[1]; loi=[]; tat=set(); nang=0
for g in sorted({k.split('/')[0] for k in T}):
    if not (G/g/'ui.json').exists(): print('bỏ qua nhóm chưa nộp:',g); continue
    u=json.loads((G/g/'ui.json').read_text()); can={n for k,t in T.items() if k.split('/')[0]==g for n,_ in t['mon']}; duc={n for k,t in T.items() if k.split('/')[0]==g and t['duc'] for n,_ in t['mon']}
    co={p.stem for p in (G/g/'mon').glob('*.png')}
    if can!=set(u['mon']) or can!=co: loi.append(f'{g}: lệch danh sách {sorted(can^set(u["mon"]))} {sorted(can^co)}')
    for n in sorted(co&set(u['mon'])):
        f=G/g/'mon'/f'{n}.png'; im=Image.open(f); m=u['mon'][n]; nang+=f.stat().st_size; tat.add(f'{g}/{n}')
        if im.size!=(m['rong'],m['cao']): loi.append(f'{g}/{n}: sai kích thước')
        if n in duc: continue
        if im.mode!='RGBA': loi.append(f'{g}/{n}: không có alpha'); continue
        a=np.asarray(im)[...,3]; h,w=a.shape
        if (a>200).sum()<.02*a.size: loi.append(f'{g}/{n}: gần như rỗng')
        if n.startswith(('khung_chan','khung_muc','khung_ban','vong_')) or n=='khung':
            if a[h*9//20:h*11//20,w*9//20:w*11//20].max()>20: loi.append(f'{g}/{n}: lòng khung không trong suốt')
        l=m.get('lat')
        if (n in LAT)!=bool(l): loi.append(f'{g}/{n}: thiếu hoặc thừa lề')
        if l and (l[0]+l[2]>=w or l[1]+l[3]>h+1): loi.append(f'{g}/{n}: lề {l} vượt {w}x{h}')
nhom={t.split('/')[0] for t in tat}
for man,v in MAN.items():
    for x in v:
        if x.split('/')[0] in nhom and not any(fnmatch(t,x) for t in tat): loi.append(f'màn {man}: không có món {x}')
if [m for m in range(12,142) if str(m) not in MAN]: loi.append('bảng màn chưa đủ 12-141')
print('\n'.join(loi) or 'ĐẠT',f'| {len(tat)} món, {nang/1e6:.1f} MB'); sys.exit(bool(loi))
