#!/usr/bin/env python3
"""Vẽ tấm nguon/tam/vao-game/mat.png: mắt mở (mat_hien) và mắt gạch chéo (mat_an) cho ô mật khẩu, KiemTheMobile#433.
Màu kem, màu mực và vân giấy lấy từ ổ khóa mat_khau trong tấm bieu_tuong để cùng bộ. Hai hình rộng bằng nhau và khai cùng cỡ trong khóa `khung` của lap.json nên đổi qua lại không xê dịch.
Chạy trong UI/: python ThuyMac/nguon/vao-game/ve_mat.py, rồi cat.py ThuyMac vao-game."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
TAM=Path(__file__).resolve().parent.parent/'tam/vao-game'
W,H,V=720,470,34   # khung bao của mắt, độ dày viền mực
def giay(sang,co=300):
    """Miếng vân `co` px lấy ở thân ổ khóa: vùng kem hoặc vùng mực, đã bỏ chênh sáng lớn, lát gương cho kín hình."""
    A=np.asarray(Image.open(TAM/'bieu_tuong.png').convert('RGBA')).astype(float); o=A[512:,384:768]; g=o[...,:3].mean(-1)
    m=(o[...,3]>250)&((g>170) if sang else (g<70)); m=nd.binary_erosion(m,iterations=3); mau=o[m][:,:3].mean(0)
    n=nd.gaussian_filter(np.random.default_rng(433+sang).standard_normal((H+80,W+80)),1.1); n/=n.std(); l=nd.gaussian_filter(np.random.default_rng(33+sang).standard_normal((H+80,W+80)),22); l/=l.std()
    lech=g[m].std(); return np.clip(mau+(n*.6+l*.6)[...,None]*min(lech,9),0,255)
def hinh(gach):
    y,x=np.mgrid[:H+80,:W+80]+.5; x-=W/2+40; y-=H/2+40; rng=np.random.default_rng(7)
    rung=nd.gaussian_filter(rng.standard_normal(x.shape),8); rung=rung/rung.std()*1.7   # mép bút hơi rung
    a=W/2-6; h=H/2-52; r=(a*a+h*h)/(2*h)   # hai cung mí gặp nhau ở khóe
    mi=np.maximum(np.hypot(x,y+(r-h)),np.hypot(x,y-(r-h)))-r+rung   # âm là trong mắt
    d=np.hypot(x,y); muc=mi<0; kem=mi<-V
    trong=d+rung<118; muc_trong=trong&~(np.hypot(x-38,y+40)+rung<30)
    kem&=~muc_trong
    if gach:
        cx,cy=W/2-62,190; L=np.hypot(cx,cy); ux,uy=cx/L,-cy/L; doc=x*ux+y*uy; ngang=np.abs(x*uy-y*ux)
        t=np.hypot(np.maximum(np.abs(doc)-L,0),ngang)+rung; muc|=t<54; kem=(kem&~(t<54))|(t<25)
    f=lambda m:nd.gaussian_filter(m.astype(float),1.3)[...,None]
    K,M=giay(True),giay(False); mau=M*(1-f(kem))+K*f(kem); A=np.dstack([mau,f(muc|kem)[...,0]*255]); A[A[...,3]<2]=0; return np.uint8(A.round())
if __name__=='__main__':
    T=np.concatenate([hinh(False),hinh(True)],1); Image.fromarray(T,'RGBA').save(TAM/'mat.png',optimize=True); print(T.shape)
