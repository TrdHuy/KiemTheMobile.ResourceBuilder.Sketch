#!/usr/bin/env python3
"""doi_font.py UI/<Style> <kiểu font>: dựng font vào asset/font từ một font có trục độ đậm, giấy phép cho sửa, đặt ở nguon/. Tham số ở cau-hinh/font.json; kiểu nào có khóa `tu` thì dung_font.py tự gọi script này. Cần: pillow numpy fonttools.
Dựng lại từ cùng nguồn ra đúng từng byte."""
import math,sys
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
from fontTools import subset
from fontTools.otlLib.builder import buildPairPosGlyphs,buildValue
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
sys.path.insert(0,str(Path(__file__).resolve().parents[1])); from bo import Bo; from chu import CAN,VN,doc_ke,goc
CHU_TRUOC='ABCDĐEFGHIJKLMNOPQRSTUVWXYZƠƯabcdđefghijklmnopqrstuvwxyzơư'
THAY={'：':':','（':'(','）':')','《':'«','》':'»'}   # dấu câu gõ bằng mã khác: dùng hình của dấu thường cho cùng nét
O=2; NEN,CAO,TRAI=500,700,200   # khung soi dấu: 1 điểm ảnh = O đơn vị font, chân chữ ở dòng NEN, chữ đặt ở cột TRAI

def doi_net(f,C,so,chu,them):
    """Phóng chữ, nghiêng lại đúng góc, bớt khe hai bên của chữ cái, `them` là phần khe cộng cho vài dấu câu. Chữ ghép dấu thành một hình liền để nghiêng không lệch dấu. Chữ số phóng thêm và cùng bề rộng để cột số thẳng hàng."""
    bo=f.getGlyphSet(); lech=math.tan(math.radians(C['nghieng']))-math.tan(math.radians(-f['post'].italicAngle)); moi={}
    for n in f.getGlyphOrder():
        k=C['phong']*(C['phong_so'] if n in so else 1); rong=f['hmtx'][n][0]*k; ra=C['rong_so'] if n in so else round(rong)+them.get(n,-C['bot_khe']*(n in chu))
        ghi=DecomposingRecordingPen(bo); bo[n].draw(ghi); but=TTGlyphPen(None); ghi.replay(TransformPen(but,(k,0,lech*k,k,(ra-rong)/2,0))); moi[n]=but.glyph(),ra
    for n,(h,ra) in moi.items(): h.recalcBounds(f['glyf']); f['glyf'][n]=h; f['hmtx'][n]=(ra,getattr(h,'xMin',0))

def phong_ke(f,phong,sat):
    """Phóng khoảng cách cặp theo chữ, không kéo gần quá `sat`."""
    for tra in f['GPOS'].table.LookupList.Lookup:
        for t in tra.SubTable:
            t=getattr(t,'ExtSubTable',t); ds=[r for p in t.PairSet for r in p.PairValueRecord] if t.Format==1 else [r for a in t.Class1Record for r in a.Class2Record]
            for v in (v for r in ds for v in (r.Value1,r.Value2) if v):
                for k in vars(v): setattr(v,k,max(-sat,round(getattr(v,k)*phong)))

def gian_dau(f,tep,khe):
    """Cặp có dấu chạm chữ đứng trước thì giãn vừa đủ để hở `khe` đơn vị font. Trả về số cặp đã giãn và mức giãn lớn nhất."""
    net=ImageFont.truetype(str(tep),f['head'].unitsPerEm//O,layout_engine=ImageFont.Layout.BASIC); cm=f.getBestCmap(); ke=doc_ke(f); tran=f['OS/2'].sxHeight-20   # chỉ xét phần trên thân chữ thường
    def mep(c,phai):
        im=Image.new('L',(900,CAO)); ImageDraw.Draw(im).text((TRAI,NEN),c,font=net,fill=255,anchor='ls'); m=np.asarray(im)[:NEN-tran//O]>127; co=m.any(1)
        return np.where(co,(m.shape[1]-m[:,::-1].argmax(1) if phai else m.argmax(1))-TRAI,-9e3 if phai else 9e3)*O
    q=round(khe/O); phai={}
    for a in CHU_TRUOC: r=np.pad(mep(a,1),q,constant_values=-9e3); phai[a]=np.lib.stride_tricks.sliding_window_view(r,2*q+1).max(1)   # hở cả theo chiều dọc
    cap,lon={},0
    for b in VN:
        if goc(b)==b: continue
        trai=mep(b,0)
        for a in CHU_TRUOC:
            if a.islower() and b.isupper(): continue
            x,y=cm[ord(a)],cm[ord(b)]; them=math.ceil(khe-(f['hmtx'][x][0]+ke(x,y)+float((trai-phai[a]).min())))
            if them>0: cap[x,y]=(buildValue({'XAdvance':ke(x,y)+them}),None); lon=max(lon,them)
    tra=f['GPOS'].table.LookupList.Lookup[0]; tra.SubTable[:0]=buildPairPosGlyphs(cap,f.getReverseGlyphMap()); tra.SubTableCount=len(tra.SubTable)   # cặp riêng đứng trước nhóm
    return len(cap),lon

def dung(bo,kieu):
    C=bo.doc('font.json')[kieu]; goc_font=TTFont(bo.nguon/C['tu'],recalcTimestamp=False); f=instantiateVariableFont(goc_font,C['truc']); cm=f.getBestCmap()
    so={ord(c):cm[ord(c)]+C['duoi_so'] for c in '0123456789'}; doi={**so,**{ord(a):cm[ord(b)] for a,b in THAY.items()}}
    for t in f['cmap'].tables:
        if t.isUnicode(): t.cmap.update(doi)
    doi_net(f,C,set(so.values()),{n for c,n in cm.items() if chr(c).isalpha()},{cm[ord(c)]:v for cs,v in C['them_khe'].items() for c in cs}); f['hmtx'][cm[32]]=(C['cach'],0)   # chữ ghép dấu còn cần các dấu rời nên làm trước khi bỏ chữ thừa
    o=subset.Options(); o.layout_features=['kern']; o.hinting=False; o.glyph_names=True; o.notdef_outline=True; o.drop_tables+=['GDEF','STAT']
    s=subset.Subsetter(o); s.populate(unicodes=[ord(c) for c in CAN]); s.subset(f); phong_ke(f,C['phong'],C['ke_sat'])
    len_,xuong=C['dong']; h,q,ten,cu=f['hhea'],f['OS/2'],bo.font[kieu],f['name']
    h.ascent,h.descent,h.lineGap,h.caretSlopeRise,h.caretSlopeRun=len_,xuong,0,1000,round(1000*math.tan(math.radians(C['nghieng'])))
    q.sTypoAscender,q.sTypoDescender,q.sTypoLineGap,q.usWinAscent,q.usWinDescent=len_,xuong,0,len_,-xuong; q.sxHeight,q.sCapHeight=(round(v*C['phong']) for v in (q.sxHeight,q.sCapHeight)); q.fsSelection=0x40; f['head'].macStyle=0; f['post'].italicAngle=-C['nghieng']
    ho=f"{bo.font['ho']} {kieu}"; tin={0:cu.getDebugName(0),1:ho,2:'Regular',3:ten+'-2.0',4:ho,5:'Version 2.000',6:ten,10:'Modified from '+C['ten_goc'],13:C['giay_phep'][0],14:C['giay_phep'][1]}; cu.names=[]   # giữ bản quyền và giấy phép của font nguồn
    for i,v in tin.items(): cu.setName(v,i,3,1,0x409)
    ra=bo.tep_font(kieu); ra.parent.mkdir(parents=True,exist_ok=True); f.save(ra); so_cap,lon=gian_dau(f,ra,C['khe_dau']); f.save(ra)
    print(kieu,'từ',C['tu'],'| ký tự',len(f.getBestCmap()),'|',so_cap,'cặp giãn vì dấu, nhiều nhất',lon,'| KB',ra.stat().st_size//1024)

if __name__=='__main__': dung(Bo(sys.argv[1]),sys.argv[2])
