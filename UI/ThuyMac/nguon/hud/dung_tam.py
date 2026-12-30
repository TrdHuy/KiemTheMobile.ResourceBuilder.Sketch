#!/usr/bin/env python3
"""Sửa hai tấm hình màn chính do Codex vẽ (nguon/hud/*.png) thành tấm sạch trong nguon/tam/hud/ cho cat.py cắt.
Bốn nền được chèn hoặc bớt phần trơn cho đúng tỉ lệ, không kéo méo trúc, núi, góc khung; nền giấy được làm mép tan dần.
Vẽ lại bằng gen.py thì chuyển tấm mới vào nguon/hud/, xem lại các số VUNG rồi chạy: python ThuyMac/nguon/hud/dung_tam.py"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
O=Path(__file__).resolve().parent; RA=O.parent/'tam/hud'; LE=40
VUNG={'nen_vai':(40,50,960,410),'bang_nhiem_vu':(200,455,824,838),'bang_chat':(10,925,1014,1112),'nen_ten_ban_do':(50,1185,970,1490)}   # trái, trên, phải, dưới trên tấm gốc
def doc(ten):
    A=np.asarray(Image.open(O/f'{ten}.png').convert('RGBA')).astype(np.float32); a=A[...,3]
    A[...,3]=np.clip((a-10)/(250-10),0,1)*255   # bỏ quầng mờ quanh món, phần đặc về kín hẳn
    return A
def gon(A):
    ys,xs=np.flatnonzero((A[...,3]>4).any(1)),np.flatnonzero((A[...,3]>4).any(0)); return A[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1]
def chen(A,dau,cuoi,them,truc):
    """Thêm `them` hàng hoặc cột: soi gương phần cuối của đoạn trơn [dau,cuoi) rồi soi ngược lại, hai đầu nối liền và vân giấy không bị nén."""
    A=np.moveaxis(A,truc,0); d=A[max(dau,cuoi-(them+1)//2):cuoi]; v=np.concatenate([d[::-1],d]); k=np.linspace(0,len(v)-1,them); i=np.floor(k).astype(int); j=np.minimum(i+1,len(v)-1); f=(k-i)[:,None,None]
    return np.moveaxis(np.concatenate([A[:cuoi],v[i]*(1-f)+v[j]*f,A[cuoi:]]),0,truc)
def bot(A,trai,phai,hoa):
    """Bỏ cột từ `trai` tới `phai`, hòa dần `hoa` cột ở chỗ nối."""
    f=(np.arange(hoa)/(hoa-1))[None,:,None]; f=f*f*(3-2*f); return np.concatenate([A[:,:trai],A[:,trai:trai+hoa]*(1-f)+A[:,phai:phai+hoa]*f,A[:,phai+hoa:]],1)
def tan(A,rong,le):
    """Vệt giấy mép tan dần: lấp chỗ khuyết quanh mép bằng màu giấy bên cạnh, rồi cắt lại theo khung bo tròn hơi gợn, cách mép ảnh `le` px và mờ trong `rong` px."""
    h,w=A.shape[:2]; a=A[...,3]/255; dac=nd.binary_erosion(a>.97,iterations=6); m=np.uint8(dac)*1.; tong=nd.gaussian_filter(m,18)+1e-6
    giay=np.dstack([nd.gaussian_filter(A[...,k]*m,18)/tong for k in range(3)]); goc=nd.distance_transform_edt(~dac,return_indices=True)[1]; xa=tong<1e-3; giay[xa]=A[...,:3][goc[0][xa],goc[1][xa]]
    f=np.clip(nd.distance_transform_edt(a>.6)/14,0,1)[...,None]; B=A.copy(); B[...,:3]=A[...,:3]*f+giay*(1-f)
    rng=np.random.default_rng(409); g=lambda s:(lambda n:n/n.std())(nd.gaussian_filter(rng.standard_normal((h,w)),s)); y,x=np.mgrid[:h,:w]+.5; r=(h/2-le)*.8
    qx,qy=np.abs(x-w/2)-(w/2-le-r),np.abs(y-h/2)-(h/2-le-r); d=r-np.hypot(np.maximum(qx,0),np.maximum(qy,0))-np.minimum(np.maximum(qx,qy),0)
    t=np.clip((d+g(14)*rong*.055+g(1.2)*rong*.03)/rong,0,1); B[...,3]=255*t*t*(3-2*t); return B
def co(A,w,h):
    """Đổi cỡ với màu nhân alpha để mép không ám màu nền."""
    B=A.copy(); B[...,:3]*=B[...,3:]/255; B=np.dstack([np.asarray(Image.fromarray(B[...,k]).resize((w,h),Image.LANCZOS)) for k in range(4)]); a=np.clip(B[...,3:],0,255)
    return np.dstack([np.clip(np.where(a>0,B[...,:3]*255/np.maximum(a,1),0),0,255),a])
def doi_truc(A,hop,k,x,y,dam=1.):
    """Thu cành trúc trong `hop` còn k lần rồi đặt lại ở (x,y); chỗ cũ lấp bằng giấy trơn soi gương từ nửa trái."""
    x0,y0,x1,y1=hop; g=A[y0:y1,x0-(x1-x0):x0][:,::-1,:3]; v=np.clip(A[y0:y1,x0:x1,:3]/np.maximum(nd.gaussian_filter(g,(25,25,0)),1),0,1)**dam
    r=lambda n,l:np.clip(np.minimum(np.arange(n)+1,n-np.arange(n))/l,0,1); v=1-(1-v)*(np.clip(A[y0:y1,x0:x1,3:]/255*1.6-.6,0,1)*r(y1-y0,22)[:,None,None]*r(x1-x0,40)[None,:,None])   # đầu cành tan vào giấy
    w,h=round((x1-x0)*k),round((y1-y0)*k); v=np.dstack([np.asarray(Image.fromarray(v[...,c].astype(np.float32)).resize((w,h),Image.LANCZOS)) for c in range(3)]); v=np.where(v>.93,1,v)
    A=A.copy(); n=A[y1:y1+30,x0:x1-60,:3].mean((0,1))-g[-30:].mean((0,1)); f=(np.clip(np.arange(x1-x0)/24,0,1)[None,:]*np.clip((y1-y0-np.arange(y1-y0))/50,0,1)[:,None])[...,None]; g=g+n; A[y0:y1,x0:x1,:3]=A[y0:y1,x0:x1,:3]*(1-f)+g*f; A[y0:y1,x0:x1,3]=255; A[y:y+h,x:x+w,:3]*=np.clip(v,0,1); return A
def nen():
    T=doc('nen_man_chinh'); m={n:gon(T[y0:y1,x0:x1]) for n,(x0,y0,x1,y1) in VUNG.items()}
    for n,A in m.items(): print(n,'gốc',A.shape[1],'x',A.shape[0])
    v=m['nen_vai']; h=round(v.shape[1]/2.5)-v.shape[0]; v=chen(v,205,245,h,0) if h>0 else v
    v=doi_truc(v,(500,14,878,268),.56,590,22,1.15)   # trúc gọn ở góc trên, không nằm dưới số máu
    b=m['bang_nhiem_vu']; b=chen(b,165,322,800-b.shape[1],1); b=chen(b,132,216,560-b.shape[0],0)
    f=np.clip((np.arange(490,625)-575)/50,0,1)[None,:,None]; b[400:534,490:625]=b[400:534,255:390]*(1-f)+b[400:534,490:625]*f   # chân núi mờ không lấn sang phần kéo giãn
    c=m['bang_chat']; c=chen(c,200,480,round(c.shape[0]*1240/180)-c.shape[1],1)
    t=m['nen_ten_ban_do']; w=t.shape[1]-round(t.shape[0]*2.7); t=bot(t,345,345+w,80)
    ra=[co(tan(v,58,9),1000,400),b,co(c,1240,180),co(tan(t,42,7),540,200)]
    W=np.zeros((sum(i.shape[0] for i in ra)+LE*5,1240+LE*2,4),np.float32); y=LE
    for i in ra: x=(W.shape[1]-i.shape[1])//2; W[y:y+i.shape[0],x:x+i.shape[1]]=i; y+=i.shape[0]+LE
    return W
if __name__=='__main__':
    for n,W in (('nen_man_chinh',nen()),('bieu_tuong_man_chinh',doc('bieu_tuong_man_chinh'))):
        W[W[...,3]<1]=0; Image.fromarray(np.uint8(W.round()),'RGBA').save(RA/f'{n}.png',optimize=True)
