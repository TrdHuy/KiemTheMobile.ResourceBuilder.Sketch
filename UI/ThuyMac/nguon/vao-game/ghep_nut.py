#!/usr/bin/env python3
"""Ghép tấm nguon/tam/vao-game/nut_vao.png: bốn ô đăng nhập nhanh và ba nút thoi có biển chữ trống, KiemTheMobile#433.
Nền lấy từ các tấm đã có: ô giấy viền vàng (chung/nhap), nút thoi (hud/hanh_dong, bỏ hình bên trong), biển tối (chung/the).
Hình ở giữa lấy từ dau/*.png, dựng từ file .svg cùng tên. Logo hãng giữ nguyên hình và màu; hình tự vẽ thì trắng là kem, xanh lá là ngọc.
Chạy trong UI/: python ThuyMac/nguon/vao-game/ghep_nut.py, rồi cat.py ThuyMac vao-game."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
O=Path(__file__).resolve().parent; TAM=O.parent/'tam'; sys.path.insert(0,str(O)); sys.dont_write_bytecode=True
from ve_mat import giay
HANG=['google','apple','facebook','tay_cam']; THOI=['thong_bao','ho_tro','cai_dat']
KEM,NGOC=(236,220,192),(122,170,140)
def o_luoi(tam,cot,hang,i):
    """Món thứ i trên tấm: lấy mảng liền lớn nhất trong ô lưới."""
    A=np.asarray(Image.open(TAM/f'{tam}.png').convert('RGBA')).astype(np.float32); lab,_=nd.label(A[...,3]>60); h,w=A.shape[:2]
    y,x=(i//cot+.5)*h/hang,(i%cot+.5)*w/cot; tl=nd.find_objects(lab); gan=min((k for k,b in enumerate(tl) if (b[0].stop-b[0].start)*(b[1].stop-b[1].start)>4000),key=lambda k:abs((tl[k][0].start+tl[k][0].stop)/2-y)+abs((tl[k][1].start+tl[k][1].stop)/2-x))
    b=tl[gan]; B=A[b].copy(); B[nd.binary_dilation(lab[b]==gan+1,iterations=3)==0]=0; return B
def co(A,w,h):
    B=A.copy(); B[...,:3]*=B[...,3:]/255; B=np.dstack([np.asarray(Image.fromarray(B[...,k]).resize((w,h),Image.LANCZOS)) for k in range(4)]); a=np.clip(B[...,3:],0,255)
    return np.dstack([np.clip(np.where(a>0,B[...,:3]*255/np.maximum(a,1),0),0,255),a])
def de(N,A,x,y):
    """Đặt A lên N, góc trái trên ở (x,y)."""
    h,w=A.shape[:2]; V=N[y:y+h,x:x+w]; a=A[...,3:]/255; b=V[...,3:]/255; r=a+b*(1-a); V[...,:3]=np.where(r>0,(A[...,:3]*a+V[...,:3]*b*(1-a))/np.maximum(r,1e-6),0); V[...,3:]=r*255
def thoi():
    """Nút thoi trống: viền là trung vị của 12 nút trên tấm hanh_dong; ruột là phần nền chàm trung bình của chúng, đã bỏ hình sáng rồi thêm vân."""
    S=np.stack([co(o_luoi('hud/hanh_dong',4,3,i),310,306) for i in range(12)]); g=S[...,:3].max(-1); xanh=S[...,1]-S[...,2]
    m=np.stack([nd.binary_erosion(q,iterations=3) for q in (g<66)&(xanh<0)]).astype(np.float32); t=m.sum(0); mau=(S[...,:3]*m[...,None]).sum(0); r=[nd.gaussian_filter(v,7) for v in (t,*mau.transpose(2,0,1))]
    ruot=np.dstack([v/np.maximum(r[0],1e-3) for v in r[1:]]); n=np.random.default_rng(12); van=sum(k*(lambda v:v/v.std())(nd.gaussian_filter(n.standard_normal((306,310)),q)) for q,k in ((1,1.6),(4,1.8),(16,3)))
    ruot=np.clip(ruot+van[...,None]*np.array((.8,1,1.15)),0,255); y,x=np.mgrid[:306,:310]+.5; d=np.abs(x-155)/155+np.abs(y-153)/153; giua=np.median(S,0); f=np.clip((d-.76)/.08,0,1)[...,None]
    return np.dstack([ruot*(1-f)+giua[...,:3]*f,giua[...,3:]])
def dau(ten,canh,mau=False):
    """Hình ở giữa, vừa khung canh x canh. mau: hình tự vẽ, tô kem và ngọc có vân giấy."""
    A=np.asarray(Image.open(O/'dau'/f'{ten}.png').convert('RGBA')).astype(np.float32); ys,xs=np.flatnonzero((A[...,3]>8).any(1)),np.flatnonzero((A[...,3]>8).any(0)); A=A[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1]
    s=canh/max(A.shape[:2]); A=co(A,round(A.shape[1]*s),round(A.shape[0]*s))
    if mau:
        h,w=A.shape[:2]; g=giay(True); van=(g-g.mean((0,1)))[:h,:w]; k=(A[...,:1]/255); A[...,:3]=np.array(mau[0])*k+np.array(mau[1])*(1-k)+van
    return A
def bong(A,le,mo,dam):
    """Viền tối mờ quanh hình cho tách khỏi nền."""
    B=np.zeros((A.shape[0]+2*le,A.shape[1]+2*le,4),np.float32); de(B,A,le,le); S=np.zeros_like(B); S[...,:3]=(14,20,26); S[...,3]=np.clip(nd.gaussian_filter(B[...,3],mo)*dam,0,255); de(S,B,0,0); return S
def giua(N,A,cx,cy): de(N,A,round(cx-A.shape[1]/2),round(cy-A.shape[0]/2))
def o_vuong(ten):
    N=co(o_luoi('chung/nhap',4,3,2),240,240); L=np.clip(N[...,:3].mean(-1,keepdims=True)-150,0,60)/60*(np.clip((np.minimum.reduce([*np.meshgrid(*[np.minimum(np.arange(240),239-np.arange(240))]*2)])-26)/14,0,1)[...,None]); N[...,:3]+=(np.array((252,248,240))-N[...,:3])*L*.6   # giấy sáng hơn cho đúng màu logo
    giua(N,dau(ten,{'tay_cam':140,'facebook':122,'google':118,'apple':122}[ten],[(38,120,62),(38,120,62)] if ten=='tay_cam' else False),120,120 if ten!='apple' else 116); return N
def nut_thoi(ten,nen,bien):
    N=np.zeros((364,340,4),np.float32); giua(N,nen,170,153); giua(N,bong(dau(ten,134,[KEM,NGOC]),12,4,.8),170,140); giua(N,bien,170,306); return N
if __name__=='__main__':
    b=o_luoi('chung/the',2,4,7); h=92; w=round(b.shape[1]*h/b.shape[0]); b=co(b,w,h); r=330; m=round(w*.25); g=r-2*m; bien=np.concatenate([b[:,:m],co(b[:,m:w-m],g,h) if g>0 else b[:,:0],b[:,w-m:]],1); nen=thoi()
    W=np.zeros((820,1600,4),np.float32)
    for i,t in enumerate(HANG): giua(W,o_vuong(t),200+i*400,200)
    for i,t in enumerate(THOI): giua(W,nut_thoi(t,nen,bien),200+i*400,600)
    W[W[...,3]<2]=0; Image.fromarray(np.uint8(np.clip(W,0,255).round()),'RGBA').save(TAM/'vao-game/nut_vao.png',optimize=True)
