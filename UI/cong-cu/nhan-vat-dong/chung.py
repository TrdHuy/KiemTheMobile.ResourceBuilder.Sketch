"""Phần dùng chung để làm tranh nhân vật tĩnh cử động. Hai tham số đầu của lệnh là thư mục style và tên nhân vật."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
GOC=Path(sys.argv[1]).resolve(); TEN=sys.argv[2]; TRANH=GOC/f'asset/vao-game/mon/nhan_vat_{TEN}.png'
L,R,U,D=330,330,130,110     # lề quanh tranh cho hiệu ứng
pi2=2*np.pi
def ss(x): x=np.clip(x,0,1); return x*x*(3-2*x)
src=Image.open(TRANH).convert('RGBA'); w0,h0=src.size
A=np.zeros((h0+U+D,w0+L+R,4),np.float32); A[U:U+h0,L:L+w0]=np.asarray(src,np.float32)/255
H,W=A.shape[:2]; Y,X=np.mgrid[0:H,0:W].astype(np.float32); y=Y-U; x=X-L     # x,y theo tọa độ của tranh
def poly(p,mo=0):
    m=Image.new('L',(W,H)); ImageDraw.Draw(m).polygon([(a+L,b+U) for a,b in p],fill=255); m=np.asarray(m,np.float32)/255
    return nd.gaussian_filter(m,mo) if mo else m
r,g,b,a=[A[...,i] for i in range(4)]
P=A.copy(); P[...,:3]*=P[...,3:]                       # nhân sẵn alpha
def va(lop,lo,xa=60):
    """Vá chỗ bị món khác che: nối tuyến tính theo hàng giữa hai mép."""
    o=lop.copy()
    for j in np.flatnonzero(lo.any(1)):
        i=np.flatnonzero(~lo[j]); k=np.flatnonzero(lo[j]); lab,n=nd.label(lo[j])
        for s in nd.find_objects(lab):
            p,q=s[0].start-3,s[0].stop+2; t=((np.arange(s[0].start,s[0].stop)-p)/(q-p))[:,None]; o[j,s[0]]=lop[j,p]*(1-t)+lop[j,q]*t
    m=nd.gaussian_filter(o,(2,.6,0)); o[lo]=m[lo]; return o
def lan(moc,o,b=4,n=4000):
    """Hệ số trải đều nhất giữa các mốc (mặt nạ, giá trị) trong ô o (nghiệm Laplace), để vải không bị kéo giãn cục bộ. Mốc sau đè mốc trước."""
    moc=[(m[o][::b,::b],g) for m,g in moc]; v=np.full(moc[0][0].shape,.5)
    for i in range(n):
        for m,g in moc: v[m]=g
        e=np.pad(v,1,mode='edge'); v=(e[:-2,1:-1]+e[2:,1:-1]+e[1:-1,:-2]+e[1:-1,2:])/4
    for m,g in moc: v[m]=g
    r=np.zeros((H,W),np.float32); z=nd.zoom(v,b,order=1,grid_mode=True,mode='nearest'); q=r[o]; q[:]=z[:q.shape[0],:q.shape[1]]; return r
f1=lambda t:(lambda k,ph:np.sin(pi2*k*t-ph))
def nhieu(co,hat):
    o=np.zeros((H,W),np.float32); a_=1.
    r_=np.random.default_rng(hat)
    for _ in range(5):
        n=r_.random((H//co+4,W//co+4)).astype(np.float32); o+=a_*nd.map_coordinates(n,[Y/co+1,X/co+1],order=3); a_*=.5; co=max(3,co//2)
    lo,hi=np.percentile(o,[1,99]); return np.clip((o-lo)/(hi-lo),0,1)
