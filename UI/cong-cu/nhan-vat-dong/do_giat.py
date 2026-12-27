#!/usr/bin/env python3
"""Đo giật trên hình quay từ Godot: do_giat.py <thư mục png> <vùng.json> <bắt đầu lặp, giây> <vòng, giây> <Hz> <thong_so.json>. Thoát mã 1 khi không đạt."""
import json,sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image
D=sorted(Path(sys.argv[1]).glob('*.png')); V=json.load(open(sys.argv[2])); bd,lap,hz=[float(v) for v in (sys.argv[3:6])]; n=round(lap*hz); s=round(bd*hz)+3
with ThreadPoolExecutor(6) as e: F=list(e.map(lambda f:np.asarray(Image.open(f).convert('RGB').crop((700,0,1500,1080)),np.float32),D[s:s+n+1]))
assert len(F)==n+1,f'thiếu hình: {len(F)}/{n+1}'
G=[f[...,1] for f in F]; T=json.load(open(sys.argv[6])); k=710/T['cao']; cx,cy=T['chan']
def dich(a,b):
    gy,gx=np.gradient((a+b)/2); d=b-a; M=np.array([[(gx*gx).sum(),(gx*gy).sum()],[(gx*gy).sum(),(gy*gy).sum()]]); return -np.linalg.solve(M+np.eye(2)*1e-3,[(gx*d).sum(),(gy*d).sum()])
loi=[]; print(f'{n} hình một vòng; đơn vị px trên màn 1080')
for t,(x0,y0,x1,y1) in V.items():
    b=(slice(int(846-(cy-y0)*k),int(846-(cy-y1)*k)),slice(int(415+(x0-cx)*k),int(415+(x1-cx)*k))); A=[g[b] for g in G]
    B=np.array([dich(A[i],A[i+1]) for i in range(n)]); v=np.hypot(*B.T); J=np.hypot(*(np.roll(B,-1,0)-B).T); T=np.cumsum(B,0); bien=np.hypot(*(T.max(0)-T.min(0)))
    m=[]
    if t=='giay' and bien>.1: m.append('giày trôi')
    if v.max()>1: m.append('bước quá dài')
    if J.max()>max(.06,.35*v.max()): m.append('đổi tốc độ đột ngột')
    dung=(v<.15*v.mean()).mean() if t!='giay' else 0
    if dung>.3: m.append(f'đứng hình {dung:.0%} thời gian')
    print(f'{t:9} biên độ {bien:5.2f} | bước lớn nhất {v.max():.3f} | đổi tốc độ {J.max():.3f} | {", ".join(m) or "đạt"}'); loi+=[f'{t}: {x}' for x in m]
d=np.array([abs(F[i+1]-F[i]).mean() for i in range(n)]); r=abs(F[n]-F[0]).mean(); print(f'khác nhau giữa hai hình liền {d.min():.3f}–{d.max():.3f}; sau đúng một vòng lệch {r:.4f}')
if r>.02: loi.append('vòng lặp không khép')
if d.max()>2.2*np.median(d)+.02: loi.append('có hình chớp')
print('ĐẠT' if not loi else 'KHÔNG ĐẠT: '+'; '.join(loi)); sys.exit(bool(loi))
