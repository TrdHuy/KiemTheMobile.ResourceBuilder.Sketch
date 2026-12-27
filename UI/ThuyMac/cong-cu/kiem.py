#!/usr/bin/env python3
"""Kiểm bộ UI: đủ món, nền trong suốt, lề hợp lệ, bảng màn trỏ đúng món. CI chạy file này cho mọi PR sửa UI/."""
import json,sys
from fnmatch import fnmatch
from pathlib import Path
import numpy as np
from PIL import Image
from nguon import T
from lap import LAT,MAN,TRON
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
        if g in TRON:   # đĩa tròn đặc: vuông cạnh, góc trống, phần trong đường tròn kín
            y,x=np.mgrid[:h,:w]+.5; q=np.hypot(x-w/2,y-h/2)
            if h!=w or a[q>w/2+1].max()>0 or a[q<w/2-2].min()<255: loi.append(f'{g}/{n}: không phải đĩa tròn đặc')
        l=m.get('lat')
        if (n in LAT)!=bool(l): loi.append(f'{g}/{n}: thiếu hoặc thừa lề')
        if l and (l[0]+l[2]>=w or l[1]+l[3]>h+1): loi.append(f'{g}/{n}: lề {l} vượt {w}x{h}')
for d in sorted(p.parent for p in (G/'nhan-vat-dong').glob('*/thong_so.json')):      # nhân vật chuyển động
    c=json.loads((d/'thong_so.json').read_text()); x0,y0,x1,y1,gw,gh=c['truong']; n=(d/'truong.bin').stat().st_size
    if n!=(2*gw+8)*gh*8: loi.append(f'{d.name}: truong.bin {n} byte, cần {(2*gw+8)*gh*8}')
    elif not np.isfinite(v:=np.fromfile(d/'truong.bin','<f2')).all() or abs(v).max()>60: loi.append(f'{d.name}: bản đồ chuyển động có giá trị hỏng')
    for t in ('than','ngoc'):
        im=Image.open(d/f'{t}.png'); b=c[t]
        if im.mode!='RGBA' or abs(im.width/im.height-(b[2]-b[0])/(b[3]-b[1]))>.02: loi.append(f'{d.name}/{t}: sai kiểu ảnh hoặc tỉ lệ')
    if Image.open(d/'nhieu.png').mode!='RGB': loi.append(f'{d.name}/nhieu: phải là RGB')
nhom={t.split('/')[0] for t in tat}
for man,v in MAN.items():
    for x in v:
        if x.split('/')[0] in nhom and not any(fnmatch(t,x) for t in tat): loi.append(f'màn {man}: không có món {x}')
if [m for m in range(1,142) if str(m) not in MAN]: loi.append('bảng màn chưa đủ 1-141')
print('\n'.join(loi) or 'ĐẠT',f'| {len(tat)} món, {nang/1e6:.1f} MB'); sys.exit(bool(loi))
