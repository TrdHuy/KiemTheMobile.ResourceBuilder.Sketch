#!/usr/bin/env python3
"""kiem_font.py UI/<Style>: kiểm hai font đủ ký tự, đường nét, chiều cao dòng, số cùng bề rộng, chữ có dấu không trùng hình."""
import sys,unicodedata as U
from pathlib import Path
from fontTools.ttLib import TTFont
from PIL import Image,ImageDraw,ImageFont
sys.path.insert(0,str(Path(__file__).resolve().parents[1])); from bo import Bo
BO=Bo(sys.argv[1]); T='\u0301\u0300\u0309\u0303\u0323'
VN=[U.normalize('NFC',b+t) for b in 'aăâeêioôơuưyAĂÂEÊIOÔƠUƯY' for t in ['']+list(T)]+list('đĐ')
CAN=set(VN)|{chr(c) for c in range(32,127)}|set('Ð：（）')|set('…•·×−²‹›«»《》“”‘’–—'); hong=0
for b in ('Title','Text'):
    p=BO.tep_font(b); f=TTFont(p); cm=f.getBestCmap(); gl=f['glyf']; hh=f['hhea']; loi=[]
    loi+=[f'thieu {c}' for c in sorted(CAN) if ord(c) not in cm]
    for c in CAN-{' '}:
        g=gl[cm[ord(c)]]; g.recalcBounds(gl)
        if g.numberOfContours==0: loi.append(f'rong {c}')
        if g.yMax>hh.ascent or g.yMin<hh.descent: loi.append(f'tran dong {c}')
        if not g.isComposite() and len(g.coordinates)>900: loi.append(f'nhieu diem {c} {len(g.coordinates)}')
    if len({f['hmtx'][cm[ord(c)]][0] for c in '0123456789'})!=1: loi.append('so khong deu')
    F=ImageFont.truetype(str(p),64); h={}
    for c in VN:
        im=Image.new('L',(140,140)); ImageDraw.Draw(im).text((40,20),c,font=F,fill=255); h.setdefault(im.tobytes(),[]).append(c)
    loi+=[f'trung hinh {v}' for v in h.values() if len(v)>1]
    F=ImageFont.truetype(str(p),120); from scipy.ndimage import label
    def manh(x): im=Image.new('L',(420,260)); ImageDraw.Draw(im).text((60,60),x,font=F,fill=255); return label(__import__('numpy').asarray(im)>90,[[1]*3]*3)[1]
    dem={c:manh(c) for c in VN}
    for a in 'BCDĐGHKLMNPQRSTVXYFWbcdđghklmnpqrstvx':
        for c in VN:
            g=U.normalize('NFD',c)[0]
            if c.islower() and c!=g and c!='đ' and manh(a+c)-dem[c]<manh(a+g)-dem.setdefault(g,manh(g)): loi.append('dau cham chu '+a+c)
    print(b,'DAT' if not loi else loi[:20],f'| {len(CAN)} ky tu, dong cao {(hh.ascent-hh.descent)/1000:.2f}'); hong+=bool(loi)
sys.exit(hong)
