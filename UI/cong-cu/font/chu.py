"""Bộ ký tự mọi font phải có và cách đọc khoảng cách cặp, dùng chung cho lúc dựng và lúc kiểm."""
import unicodedata as U
T='\u0301\u0300\u0309\u0303\u0323'
VN=[U.normalize('NFC',b+t) for b in 'aăâeêioôơuưyAĂÂEÊIOÔƠUƯY' for t in ['']+list(T)]+list('đĐ')
goc=lambda c:U.normalize('NFD',c)[0]   # chữ không dấu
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
CAN=set(VN)|{chr(c) for c in range(32,127)}|set('Ð：（）')|set('…•·×−²‹›«»《》“”‘’–—')
