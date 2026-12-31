#!/usr/bin/env python3
"""kiem_font.py UI/<Style>: kiểm mọi font khai trong bo.json: đủ ký tự, đường nét, chiều cao dòng, số cùng bề rộng (trừ font khai ở so_khong_deu), chữ có dấu không trùng hình."""
import sys,unicodedata as U
from pathlib import Path
from fontTools.ttLib import TTFont
from PIL import Image,ImageDraw,ImageFont
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1])); from bo import Bo
BO=Bo(sys.argv[1]); T='\u0301\u0300\u0309\u0303\u0323'
VN=[U.normalize('NFC',b+t) for b in 'aăâeêioôơuưyAĂÂEÊIOÔƠUƯY' for t in ['']+list(T)]+list('đĐ')
def doc_ke(f):
    """Đọc khoảng cách cặp trong bảng GPOS, không phụ thuộc bộ dàn chữ của máy."""
    bang=[getattr(t,'ExtSubTable',t) for l in f['GPOS'].table.LookupList.Lookup for t in l.SubTable]; X=lambda v:getattr(v,'XAdvance',0) or 0
    che=[({g:{r.SecondGlyph:X(r.Value1) for r in ps.PairValueRecord} for g,ps in zip(t.Coverage.glyphs,t.PairSet)} if t.Format==1 else set(t.Coverage.glyphs),t) for t in bang]
    def ke(a,b):
        for q,t in che:
            if a not in q: continue
            if t.Format==2: return X(t.Class1Record[t.ClassDef1.classDefs.get(a,0)].Class2Record[t.ClassDef2.classDefs.get(b,0)].Value1)
            if b in q[a]: return q[a][b]
        return 0
    return ke
CAN=set(VN)|{chr(c) for c in range(32,127)}|set('Ð：（）')|set('…•·×−²‹›«»《》“”‘’–—'); hong=0
for b in [k for k,v in BO.font.items() if k!='ho' and isinstance(v,str)]:
    p=BO.tep_font(b); f=TTFont(p); cm=f.getBestCmap(); gl=f['glyf']; hh=f['hhea']; em=f['head'].unitsPerEm; loi=[]
    loi+=[f'thieu {c}' for c in sorted(CAN) if ord(c) not in cm]
    for c in CAN-{' '}:
        g=gl[cm[ord(c)]]; g.recalcBounds(gl)
        if g.numberOfContours==0: loi.append(f'rong {c}')
        if g.yMax>hh.ascent or g.yMin<hh.descent: loi.append(f'tran dong {c}')
        if not g.isComposite() and len(g.coordinates)>900: loi.append(f'nhieu diem {c} {len(g.coordinates)}')
    if b not in BO.font.get('so_khong_deu',[]) and len({f['hmtx'][cm[ord(c)]][0] for c in '0123456789'})!=1: loi.append('so khong deu')
    F=ImageFont.truetype(str(p),64); h={}
    for c in VN:
        im=Image.new('L',(140,140)); ImageDraw.Draw(im).text((40,20),c,font=F,fill=255); h.setdefault(im.tobytes(),[]).append(c)
    loi+=[f'trung hinh {v}' for v in h.values() if len(v)>1]
    # dấu không được chạm chữ đứng trước: chỉ xét vùng phía trên thân chữ thường, 1 điểm ảnh = 5 đơn vị font
    F=ImageFont.truetype(str(p),round(em/5),layout_engine=ImageFont.Layout.BASIC); ke=doc_ke(f)
    def vung(c): im=Image.new('L',(520,300)); ImageDraw.Draw(im).text((100,210),c,font=F,fill=255,anchor='ls'); return np.asarray(im)[:120]>127
    V={c:vung(c) for c in VN}
    for a in 'BCDĐGHKLMNPQRSTVXYFWbcdđghklmnpqrstvx':
        r=vung(a); r=np.logical_or.reduce([np.roll(np.roll(r,x,1),y,0) for x in range(-3,4) for y in (-2,0,2)])
        for c in VN:
            if c.islower() and U.normalize('NFD',c)[0]!=c and (r&np.roll(V[c],round((f['hmtx'][cm[ord(a)]][0]+ke(cm[ord(a)],cm[ord(c)]))/5),1)).any(): loi.append('dau cham chu '+a+c)
    print(b,'DAT' if not loi else loi[:20],f'| {len(CAN)} ky tu, dong cao {(hh.ascent-hh.descent)/em:.2f}'); hong+=bool(loi)
sys.exit(hong)
