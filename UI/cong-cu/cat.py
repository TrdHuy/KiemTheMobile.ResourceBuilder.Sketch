#!/usr/bin/env python3
"""Cắt tấm thành món: cat.py UI/<Style> [nhóm ...]. Ghi asset/<nhóm>/mon/<tên>.png và asset/<nhóm>/ui.json. Nhóm không khai tấm thì giữ hình trong mon/, chỉ ghi lại ui.json. Cần pillow numpy scipy."""
import json,sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from bo import Bo
from khoi import Khoi,noi_le
def gan_o(a,c,r,n):
    """Gán từng mảng liền vào ô lưới gần nhất theo hàng rồi cột; tránh phụ thuộc vào lưới đều tuyệt đối."""
    H,W=a.shape
    for gian,ng in ((3,24),(1,60),(0,110),(0,170)):
        m=a>ng; lab,k=nd.label(nd.binary_dilation(m,iterations=gian) if gian else m)
        if not k: continue
        sz=nd.sum(m,lab,range(1,k+1)); bx=nd.find_objects(lab); to=[i for i in range(k) if sz[i]>max(180,.0002*H*W)]
        tam=lambda i:((bx[i][0].start+bx[i][0].stop)/2,(bx[i][1].start+bx[i][1].stop)/2)
        nhom={}
        for i in to:
            y,x=tam(i); o=(min(r-1,int(y*r/H)),min(c-1,int(x*c/W))) if c*r>1 else (0,0); nhom.setdefault(o,[]).append(i)
        if len(nhom)==n: return lab,[nhom[o] for o in sorted(nhom)],m
        chinh=sorted(to,key=lambda i:-sz[i])[:n]   # lưới lệch: lấy n mảng lớn nhất, xếp theo hàng rồi cột
        if len(chinh)==n and sz[chinh[-1]]>.08*sz[chinh[0]]:
            hs=np.median([bx[i][0].stop-bx[i][0].start for i in chinh]); chinh.sort(key=lambda i:tam(i)[0]); hg=[[chinh[0]]]
            for i in chinh[1:]: (hg[-1].append(i) if tam(i)[0]-tam(hg[-1][-1])[0]<hs*.45 else hg.append([i]))
            if [len(h) for h in hg]==[min(c,n-c*q) for q in range(len(hg))]:
                xep=[i for h in hg for i in sorted(h,key=lambda i:tam(i)[1])]; phu=[[i] for i in xep]
                for i in set(to)-set(xep): min(phu,key=lambda p:np.hypot(*np.subtract(tam(p[0]),tam(i)))).append(i)
                return lab,phu,m
    raise SystemExit(f'không tách đủ {n} món')
def tron(i,cao):
    """Đĩa tròn: lấy đường tròn nội tiếp phần đặc, bỏ mép nham nhở, xuất đúng cao x cao."""
    m=np.asarray(i)[...,3]>200; ys,xs=np.flatnonzero(m.any(1)),np.flatnonzero(m.any(0)); cy,cx=(ys[0]+ys[-1]+1)/2,(xs[0]+xs[-1]+1)/2
    r=nd.distance_transform_edt(np.pad(nd.binary_fill_holes(m),1))[round(cy)+1,round(cx)+1]-2
    A=np.array(i.convert('RGB').crop((round(cx-r),round(cy-r),round(cx+r),round(cy+r))).resize((cao,cao),Image.LANCZOS)); y,x=np.mgrid[:cao,:cao]+.5
    return Image.fromarray(np.dstack([A,np.uint8(np.clip(cao/2-.5-np.hypot(x-cao/2,y-cao/2)+.5,0,1)*255)]),'RGBA')
def nhan(i,day,mau):
    """Nhãn dán: đặt món giữa khung vuông, thêm viền ngoài dày `day` lần cạnh để nổi trên cả nền tối lẫn sáng."""
    A=np.array(i); A[A[...,3]<24]=0; i=Image.fromarray(A); i=i.crop(i.getbbox()); s=round(max(i.size)*1.08); v=Image.new('RGBA',(s,s)); v.paste(i,((s-i.width)//2,(s-i.height)//2)); xa=nd.distance_transform_edt(np.asarray(v)[...,3]<128)
    n=Image.new('RGBA',(s,s),mau); n.putalpha(Image.fromarray(np.uint8(np.clip(s*day-xa+.5,0,1)*255))); n.alpha_composite(v); return n
def khung(A,q,w,h):
    """Món khai trong `khung`: lấy cả phần mờ nối liền với món, đặt giữa khung đúng w x h."""
    lab,_=nd.label(A[...,3]>0); q=np.isin(lab,np.unique(lab[q&(A[...,3]>0)])); B=np.where(q[...,None],A,0).astype(A.dtype); ys,xs=np.flatnonzero(q.any(1)),np.flatnonzero(q.any(0)); i=Image.fromarray(B[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1]); s=min(w/i.width,h/i.height)
    if (c:=(max(1,round(i.width*s)),max(1,round(i.height*s))))!=i.size: i=i.resize(c,Image.LANCZOS)
    v=Image.new('RGBA',(w,h)); v.paste(i,((w-i.width)//2,(h-i.height)//2)); return v
def nhom(b,ten):
    kho={}; K=Khoi(b); O=b.asset/ten/'mon'; O.mkdir(parents=True,exist_ok=True); CO,LAT=b.co,b.lat; tam={k:t for k,t in b.tam.items() if k.split('/')[0]==ten}
    if tam: [p.unlink() for p in O.glob('*.png')]
    else: tam={'':None}
    for k,t in tam.items():
        if t: im=Image.open(b.nguon/'tam'/f'{k}.png'); ds_ten=list(t['mon'])
        if not t: ra=[(n,Image.open(O/f'{n}.png')) for n in b.mon(ten)]
        elif b.dac(ten,ds_ten[0]): ra=[(ds_ten[0],im.convert('RGB'))]
        else:
            A=np.array(im.convert('RGBA'))
            if (A[...,3]<16).mean()<.1: raise SystemExit(f'LỖI {k}: nền tấm không trong suốt, cần vẽ lại')
            try: lab,ds,_=gan_o(A[...,3],*t['luoi'],len(ds_ten))
            except SystemExit as e: print('LỖI',k,e); continue
            ra=[]
            for n,ids in zip(ds_ten,ds):
                q=np.isin(lab,[i+1 for i in ids])
                if n in b.khung: ra.append((n,khung(A,q,*b.khung[n]))); continue
                B=A.copy(); B[~q]=0; ys,xs=np.flatnonzero(q.any(1)),np.flatnonzero(q.any(0)); ra.append((n,Image.fromarray(B[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1])))
        if t and ten in b.quy_uoc.dia_tron: ra=[(n,tron(i,CO[n])) for n,i in ra]
        if t and ten in b.nhan: ra=[(n,nhan(i,*b.nhan[ten])) for n,i in ra]
        for n,i in ra:
            cao=CO.get(n)   # thu về cỡ dùng (gấp đôi cỡ hiện trên khung 2230x1080 để nét trên máy màn hình lớn)
            if t and cao and max(i.size)>cao: s=cao/max(i.size); i=i.resize((max(1,round(i.width*s)),max(1,round(i.height*s))),Image.LANCZOS)
            if t: i.save(O/f'{n}.png',optimize=True)
            d={**({'tam':t['ten']} if t else {}),'rong':i.width,'cao':i.height}
            if n in LAT: l=LAT[n]; d['lat']=[round(v*(i.width if j%2==0 else i.height)) for j,v in enumerate(l)]
            if n in LAT:   # quầng sáng mờ quanh thân: khi ghép phải nới ra ngoài đúng chừng này
                m=np.asarray(i.convert('RGBA'))[...,3]>225; y,x=np.flatnonzero(m.mean(1)>.3),np.flatnonzero(m.mean(0)>.3); q=[int(x[0]),int(y[0]),int(i.width-1-x[-1]),int(i.height-1-y[-1])] if len(x) and len(y) else [0]*4
                if n in b.quang: d['quang']=q
            if t and (k:=K.kieu(ten,n)): i,le=K.dung(i,k); i.save(O/f'{n}.png',optimize=True); noi_le(d,i,le)   # khối nổi, xem khoi.json
            kho[n]=d
    json.dump({'schema':b.schema,'nhom':ten,'lat':'trái, trên, phải, dưới theo px của ảnh trong mon/','quang':'phần quầng sáng ngoài thân món, cùng thứ tự; đặt món rộng ra ngoài chừng này để thân vừa khít ô','mon':kho,'man':{m:v for m,v in b.quy_uoc.man.items() if any(x.split('/')[0]==ten for x in v)}},open(b.asset/ten/'ui.json','w'),ensure_ascii=False,indent=1); print(ten,len(kho),'món')
if __name__=='__main__':
    b=Bo(sys.argv[1])
    for n in sys.argv[2:] or b.nhom: nhom(b,n)
