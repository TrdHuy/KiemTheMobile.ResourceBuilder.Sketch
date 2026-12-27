#!/usr/bin/env python3
"""icon.py UI/<Style>: ghép icon ứng dụng từ asset/icon/mon, xuất asset/icon/xuat/<phương án>/ và bảng xem xem/icon-ung-dung.png."""
import sys
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from bo import Bo
B=Bo(sys.argv[1]); I=B.asset/'icon'; L=1296   # 108 dp ở 12 px/dp; máy hiện 72 dp giữa, vùng luôn thấy là hình tròn 66 dp
nen=Image.open(I/f"mon/{B.icon['nen']}.png").convert('RGB'); c=round(L*.74); m=(L-c)//2
nen=Image.fromarray(np.pad(np.asarray(nen.resize((c,c),Image.LANCZOS)),((m,L-c-m),(m,L-c-m),(0,0)),mode='edge'))
mo=nen.filter(ImageFilter.GaussianBlur(14)); k=Image.new('L',(L,L),255); ImageDraw.Draw(k).rectangle((m+12,m+12,L-m-12,L-m-12),fill=0); nen.paste(mo,(0,0),k.filter(ImageFilter.GaussianBlur(5)))
def bo(im,kieu,co):
    r=Image.new('L',(co*4,co*4),0); d=ImageDraw.Draw(r); (d.ellipse if kieu else lambda b,fill:d.rounded_rectangle(b,co*.9,fill=fill))((0,0,co*4-1,co*4-1),fill=255); o=im.resize((co,co),Image.LANCZOS).convert('RGBA'); o.putalpha(r.resize((co,co),Image.LANCZOS)); return o
X=Image.new('RGB',(1180,10+375*len(B.icon['phuong_an'])),'#efe7d8'); ImageDraw.Draw(X).rectangle((590,0,1180,X.height),fill='#1f2a30')
for j,(t,n) in enumerate(B.icon['phuong_an'].items()):
    h=Image.open(I/'mon'/f'{n}.png').convert('RGBA'); h=h.crop(h.getchannel('A').point(lambda v:255*(v>40)).getbbox()); a=np.asarray(h)[...,3]>128; y,x=np.nonzero(a)
    p=np.array([x.mean()*0+(x.min()+x.max())/2,(y.min()+y.max())/2]); 
    for b in range(1,400): d=np.hypot(x-p[0],y-p[1]); i=d.argmax(); p+=(np.array([x[i],y[i]])-p)/(b+1)*.5   # tâm hình tròn bao
    s=(L*33/108)/np.hypot(x-p[0],y-p[1]).max(); hh=h.resize((round(h.width*s),round(h.height*s)),Image.LANCZOS); lop=Image.new('RGBA',(L,L)); lop.paste(hh,(round(L/2-p[0]*s),round(L/2-p[1]*s)))
    ds=Image.new('RGBA',(L,L),'white'); g=np.asarray(lop.convert('L')).astype(float); ds.putalpha(Image.fromarray((np.asarray(lop)[...,3]*(1-.55*g/255)).astype('uint8')))
    v=round(L/6); day=nen.convert('RGBA'); day.alpha_composite(lop); day=day.convert('RGB').crop((v,v,L-v,L-v)); o=I/'xuat'/t; o.mkdir(parents=True,exist_ok=True)
    for n,im,co in (('adaptive_foreground_432',lop,432),('adaptive_background_432',nen,432),('adaptive_monochrome_432',ds,432),('cua_hang_512',day,512)): im.resize((co,co),Image.LANCZOS).save(o/f'{n}.png',optimize=True)
    bo(day,0,192).save(o/'main_192.png',optimize=True)
    for q in (0,1):
        x0=20+q*590; y0=20+j*375; 
        for kieu,co,dx,dy in ((0,256,0,0),(1,256,276,0),(0,96,0,266),(1,96,106,266),(0,48,222,290),(1,48,280,290)): w=bo(day,kieu,co); X.paste(w,(x0+dx,y0+dy),w)
B.xem.mkdir(exist_ok=True); X.save(B.xem/'icon-ung-dung.png',optimize=True)
