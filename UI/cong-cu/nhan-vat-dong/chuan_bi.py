#!/usr/bin/env python3
"""Chuẩn bị dữ liệu cho shader: chuan_bi.py UI/<Style> <tên> [thư mục ra, mặc định asset/nhan-vat-dong/<tên>]. Chuyển động đọc từ nguon/nhan-vat-dong/<tên>.py. Ghi than.png, ngoc.png, nhieu.png, truong.bin, thong_so.json."""
import importlib,json,sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from chung import *
sys.path.append(str(GOC/'nguon/nhan-vat-dong')); N=importlib.import_module(TEN); than,lngoc,truong=N.than,N.lngoc,N.truong
O=Path(sys.argv[3]) if len(sys.argv)>3 else GOC/'asset/nhan-vat-dong'/TEN; O.mkdir(parents=True,exist_ok=True); TL=.66   # tranh giữ 66%: vẫn nét ở màn cao 1440
def luu(lop,box,ten):
    x0,y0,x1,y1=box; a=lop[y0+U:y1+U,x0+L:x1+L]; al=a[...,3:]; rgb=np.where(al>.02,a[...,:3]/np.maximum(al,.02),0)
    iy,ix=nd.distance_transform_edt(al[...,0]<=.02,return_indices=True)[1]; rgb=rgb[iy,ix]          # tràn màu ra vùng trong suốt để mép không viền đen
    k=(round((x1-x0)*TL),round((y1-y0)*TL)); im=np.clip(np.concatenate([rgb,al],-1),0,1)
    Image.merge('RGBA',[Image.fromarray(im[...,i],'F').resize(k,Image.LANCZOS).point(lambda v:v*255+.5).convert('L') for i in range(4)]).save(O/ten,optimize=True); return list(box)
def song(j):
    """Tách trường j thành hệ số sóng cos/sin của 1 và 2 chu kỳ, từ 8 mẫu thời gian."""
    F=[truong(i/8)[j] for i in range(8)]; r=[]
    for k in (1,2):
        for h in (np.cos,np.sin): r.append(sum(F[i]*h(pi2*k*i/8) for i in range(8))/4)
    e=max(abs(sum(F)/8+sum(r[2*(k-1)]*np.cos(pi2*k*t)+r[2*(k-1)+1]*np.sin(pi2*k*t) for k in (1,2))-truong(t)[j]).max() for t in (.137,.62)); assert e<.01,e; return r
TG=[truong(i/12) for i in range(12)]
def gian(j,al):
    """Độ kéo giãn lớn nhất của vải trên phần có hình; gần 1 là gập nếp hoặc rách."""
    m=nd.binary_dilation(al>.05,iterations=2); r=[]
    for T in TG:
        J=np.stack([*np.gradient(T[j]),*np.gradient(T[j+1])]); r.append(np.where(m,np.sqrt((J*J).sum(0)),0))
    r=np.max(r,0); q=np.unravel_index(r.argmax(),r.shape); return float(r.max()),(int(q[1]-L),int(q[0]-U))
hong=False
for ten,j,al in (('thân',0,than[...,3]),('ngọc',2,lngoc[...,3])):
    g=gian(j,al); hong|=g[0]>=.5; print(f'kéo giãn {ten}: {g[0]:.2f} tại {g[1]}',"đạt" if g[0]<.5 else "KHÔNG ĐẠT (phải dưới 0,5)")
if hong: sys.exit(1)
B=4; x0,y0,x1,y1=-60,-60,w0+60,h0+60; gh,gw=(y1-y0)//B,(x1-x0)//B; x1,y1=x0+gw*B,y0+gh*B
def mau(f): return nd.map_coordinates(nd.gaussian_filter(f,1.2),np.mgrid[y0+U+B/2-.5:y1+U:B,x0+L+B/2-.5:x1+L:B],order=1)
S=[song(j) for j in range(4)]; bo=[]
for tx,ty in ((0,1),(2,3)):
    for k in (0,2): bo.append(np.stack([mau(np.asarray(v,np.float32)) for v in (S[tx][k],S[tx][k+1],S[ty][k],S[ty][k+1])],-1).astype('<f2'))
bo[2],bo[3]=bo[2][:,:4],bo[3][:,:4]     # ngọc bội chỉ đổi theo chiều dọc
(O/'truong.bin').write_bytes(b''.join(v.tobytes() for v in bo))
ys,xs=np.nonzero(lngoc[...,3]>.01); nb=(int(xs.min())-L-8,int(ys.min())-U-8,int(xs.max())-L+9,int(ys.max())-U+9)
rt=luu(than,(-8,-8,w0+8,h0+8),'than.png'); rn=luu(lngoc,nb,'ngoc.png')
n=np.stack([nhieu(150,1),nhieu(70,2)],-1).astype(np.float32); q=(W//3,H//3); Image.merge('RGB',[Image.fromarray(n[...,i],'F').resize(q,Image.LANCZOS).point(lambda v:v*255+.5).convert('L') for i in (0,1,1)]).save(O/'nhieu.png',optimize=True)
json.dump(dict(khung=[-L,-U,W,H],than=rt,ngoc=rn,truong=[x0,y0,x1,y1,gw,gh],tam=N.TAM,chan=N.CHAN,hien=1.4,lap=3.0,cao=h0),open(O/'thong_so.json','w'),separators=(',',':'))
print({p.name:p.stat().st_size for p in O.iterdir()})
