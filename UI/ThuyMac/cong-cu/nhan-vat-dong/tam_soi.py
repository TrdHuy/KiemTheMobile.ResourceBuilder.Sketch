"""Dựng tấm hình cho người soi: đoạn hiện ra, vòng lặp phóng to, ảnh chênh lệch, khung phóng to. tam_soi.py <thư mục png> <vung.json> <thư mục ra> <thong_so.json> <khung.json>"""
import json,sys
import numpy as np
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
D,V,O=Path(sys.argv[1]),json.load(open(sys.argv[2])),Path(sys.argv[3]); O.mkdir(parents=True,exist_ok=True); F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',16)
mo=lambda i:Image.open(D/f'a{i:08d}.png').convert('RGB'); T=json.load(open(sys.argv[4])); k=710/T['cao']; cx,cy=T['chan']
def tam(ds,box,c,w,ten,nh=lambda i:f'hình {i}'):
    h=round(w*(box[3]-box[1])/(box[2]-box[0])); W=Image.new('RGB',(c*w,-(-len(ds)//c)*h)); d=ImageDraw.Draw(W)
    for j,i in enumerate(ds): W.paste(mo(i).crop(box).resize((w,h),Image.LANCZOS),(j%c*w,j//c*h)); d.text((j%c*w+4,j//c*h+3),nh(i),font=F,fill='#a00000')
    W.save(O/ten)
for s in range(5): tam(list(range(1+s*18,1+s*18+18)),(765,40,1465,890),6,330,f'hien-ra-{s+1}.png')
lap=[88+i*5 for i in range(36)]; tv=lambda x0,y0,x1,y1:(round(1115+(x0-cx)*k),round(846-(cy-y0)*k),round(1115+(x1-cx)*k),round(846-(cy-y1)*k))
for n,b in ((n,tv(*b)) for n,b in json.load(open(sys.argv[5])).items()): tam(lap,b,6,330,f'lap-{n}.png')
A=[np.asarray(mo(i).crop((765,40,1465,890)),float) for i in lap]; C=[np.clip(abs(A[(i+1)%36]-A[i]).mean(-1)*4,0,255).astype('uint8') for i in range(36)]
W=Image.new('L',(6*330,6*400)); [W.paste(Image.fromarray(c).resize((330,400)),(i%6*330,i//6*400)) for i,c in enumerate(C)]; W.save(O/'chenh-lech.png')
