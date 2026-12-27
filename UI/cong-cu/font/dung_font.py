#!/usr/bin/env python3
"""dung_font.py UI/<Style> [Title] [Text]: dựng hai font vào asset/font từ bốn tấm nét gốc trong nguon/net-goc. Tên font và độ nghiêng lấy từ mục font của bo.json. Cần: pillow numpy scipy fonttools, lệnh potrace.
Mỗi chữ được đặt lên khung 1 px = 1 đơn vị font (1000/em), rồi potrace chuyển thành đường nét."""
import subprocess,sys,tempfile,unicodedata as U
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.svgLib.path import SVGPath
from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
sys.path.insert(0,str(Path(__file__).resolve().parents[1])); from bo import Bo
BO=Bo(sys.argv[1]); CAP=680; TREN,DUOI=1150,-350; H=TREN-DUOI; LE=300; NGH=BO.font['nghieng']  # NGH = tan(góc nghiêng)
def tach(ten,hang):
    a=255-np.array(Image.open(BO.nguon/'net-goc'/f'{ten}.png').convert('L')).astype(float); m=a>128
    ys=np.flatnonzero(m.any(1)); c=np.flatnonzero(np.diff(ys)>1); g=sorted(c,key=lambda i:ys[i+1]-ys[i])[-(len(hang)-1):]
    cat=[0]+sorted((ys[i]+ys[i+1])//2 for i in g)+[a.shape[0]]; out={}
    for r,ch in enumerate(hang):
        b=a[cat[r]:cat[r+1]]; mm=b>128; lab,n=nd.label(mm); bx=nd.find_objects(lab); sz=nd.sum(mm,lab,range(1,n+1))
        iv=sorted((s[1].start,s[1].stop) for s,z in zip(bx,sz) if z>40); gop=[list(iv[0])]
        for p,q in iv[1:]:
            if p<=gop[-1][1]: gop[-1][1]=max(q,gop[-1][1])
            else: gop.append([p,q])
        while len(gop)>len(ch): i=min(range(len(gop)-1),key=lambda i:gop[i+1][0]-gop[i][1]); gop[i][1]=gop.pop(i+1)[1]
        assert len(gop)==len(ch),(ten,r,len(gop),len(ch))
        for k,(p,q) in zip(ch,gop):
            s=b[:,max(0,p-4):q+4]; y=np.flatnonzero((s>128).any(1)); out[k]=(s[max(0,y[0]-4):y[-1]+5],cat[r]+max(0,y[0]-4),cat[r]+y[-1]+1)
    return out
def net(m): d=nd.distance_transform_edt(m); s=d[(d==nd.maximum_filter(d,5))&(d>4)]; return 2*float(np.median(s))
def trong(): return np.zeros((H,1700),np.float32)
def dat(anh,k,day=0,x=LE,xoay=0,rong=None):
    """Đặt ảnh lên khung, phóng k lần, mép dưới ở cao độ day."""
    im=Image.fromarray(np.uint8(np.clip(anh,0,255)))
    if xoay: im=im.rotate(xoay,expand=True,resample=Image.BICUBIC)
    im=im.resize((max(1,round(im.width*(rong or k))),max(1,round(im.height*k))),Image.BICUBIC); c=trong(); y=TREN-round(day)-im.height
    A=np.array(im,np.float32); y0=max(0,y); c[y0:y+im.height,x:x+im.width]=A[y0-y:]; return c
def khit(c): m=c>128; ys=np.flatnonzero(m.any(1)); xs=np.flatnonzero(m.any(0)); return xs[0],xs[-1]+1,TREN-ys[-1]-1,TREN-ys[0]
def cat_o(c): x0,x1,y0,y1=khit(c); return c[TREN-y1:TREN-y0,x0:x1]
hoa=tach('hoa',['ABCDEFG','HIJKLMN','OPQRSTU','VWXYZ']); thuong=tach('thuong',['abcdefg','hijklmn','opqrstu','vwxyz'])
so=tach('so',['0123456789','.,:;!?()/%','&@#*\'"[]+=']); dau=tach('dau',[['sac','huyen','hoi','nga'],['nang','trang','mu','gach'],'ơưƠƯ'])
cao=lambda d,ks:float(np.median([d[k][0].shape[0]-8 for k in ks]))
kH=CAP/cao(hoa,'BDEHIKLMNRXZ'); kT=kH; kS=CAP*.97/cao(so,'0123456789'); g={}
def nap(d,hang,k,chan):
    for h in hang:
        day=float(np.median([d[c][2] for c in h if c in chan]))
        for c in h: g[c]=dat(d[c][0],k,(day-d[c][2]-4)*k)
nap(hoa,['ABCDEFG','HIJKLMN','OPQRSTU','VWXYZ'],kH,'BCDEHIKLMNORSUWXZ'); nap(thuong,['abcdefg','hijklmn','opqrstu','vwxyz'],kT,'abcdehiklmnorsuvwxz')
nap(so,['0123456789','.,:;!?()/%','&@#*\'"[]+='],kS,'0123456789.:!?%&@#')
for c in '.:!?': g[c]=np.roll(g[c],khit(g[c])[2],0)   # chân dấu câu nằm đúng đường chân chữ
for c in ',;': g[c]=np.roll(g[c],khit(g[c])[2]+95,0)
XH=khit(g['x'])[3]; D=lambda t:dau[t][0]; DR=0.62*kT
for c,goc in zip('ơưƠƯ','ouOU'):   # móc lấy từ tấm dấu, thân dùng đúng chữ gốc
    b=dat(D(c),(khit(g[goc])[3]-khit(g[goc])[2])/ (0.80*(D(c).shape[0]-8)),0); x0,x1,y0,y1=khit(b); u=khit(g[goc]); ch=u[3]-u[2]
    f=D(c); hh,ww=f.shape; mm=f[:int(hh*.40),int(ww*.60):].copy(); L,n=nd.label(mm>128); mm[L!=1+int(np.argmax(nd.sum(mm>128,L,range(1,n+1))))]=0
    mk=cat_o(dat(mm,(0.42 if c in 'ơư' else 0.36)*ch/mm.shape[0])); t=g[goc].copy(); y=TREN-round(u[3]+ch*.17); x=u[1]-round(mk.shape[1]*(.42 if c in 'ơƠ' else .62 if c=='ư' else .45))
    t[y:y+mk.shape[0],x:x+mk.shape[1]]=np.maximum(t[y:y+mk.shape[0],x:x+mk.shape[1]],mk); g[c]=t
def gop(*l): r=l[0].copy(); [np.maximum(r,q,out=r) for q in l[1:]]; return r
def dich(c,dx,dy=0): return np.roll(np.roll(c,round(dx),1),-round(dy),0)
gach=lambda w,y,h=1.: dat(D('gach'),0.40*kT*h,y,rong=w/(D('gach').shape[1]-8))
b=gach(300,490,.8); x=khit(g['d']); g['đ']=gop(g['d'],dich(b,x[1]-LE-262)); x=khit(g['D']); g['Đ']=gop(g['D'],dich(gach(330,300),x[0]-LE-55))
g['-']=gach(230,230); g['−']=gach(360,280); g['–']=gach(420,230); g['—']=gach(720,230); g['_']=gach(480,-110)
cham=cat_o(g['.']); ck=khit(g['.']); g['·']=dich(g['.'],0,250); g['…']=gop(*[dich(g['.'],i*165) for i in range(3)]); g['•']=dat(cham,1.75,190)
nhon=lambda k,y,q,r=None: dat(np.pad(D('mu'),6),k,y,xoay=q,rong=r)
g['‹']=nhon(.5*kT,90,90); g['›']=nhon(.5*kT,90,-90); g['<']=nhon(.62*kT,60,90); g['>']=nhon(.62*kT,60,-90)
g['《']=gop(nhon(.72*kT,0,90,.5*kT),dich(nhon(.72*kT,0,90,.5*kT),150)); g['》']=gop(nhon(.72*kT,0,-90,.5*kT),dich(nhon(.72*kT,0,-90,.5*kT),150))
g['«']=gop(g['‹'],dich(g['‹'],150)); g['»']=gop(g['›'],dich(g['›'],150)); g['×']=dat(cat_o(dat(np.pad(cat_o(g['+']),20),1,0,xoay=45)),.95,60)
g['²']=dat(cat_o(g['2']),.55,CAP*.48); g['~']=dat(D('nga'),.62*kT,240); g['^']=dat(D('mu'),.7*kT,420); g['`']=dat(D('huyen'),.6*kT,460)
ph=cat_o(g[',']); g['’']=dat(ph,1.05,450); g['‘']=dat(ph[::-1,::-1],1.05,450); g['”']=gop(g['’'],dich(g['’'],165)); g['“']=gop(g['‘'],dich(g['‘'],165))
g['\\']=dat(cat_o(g['/'])[:,::-1],1,khit(g['/'])[2]); doc=dat(np.pad(D('gach'),4),1.25*kT,-90,xoay=90-17,rong=.8*kT); g['|']=doc
s=khit(g['S']); v=dat(cat_o(doc),1); w=khit(v); v=dat(cat_o(doc),(CAP+150)/(w[3]-w[2]),-75,rong=.62); w=khit(v); g['$']=gop(g['S'],dich(v,(s[0]+s[1]-w[0]-w[1])/2))
def ngoac(l):
    im=Image.new('L',(1700,H),0); d=ImageDraw.Draw(im); P=[(250,760),(150,730),(140,560),(120,380),(30,320),(120,260),(100,80),(90,-60),(180,-100)]; q=[]
    for (a,b),(c,e) in zip(P,P[1:]): q+=[(a+(c-a)*t/12,b+(e-b)*t/12) for t in range(12)]
    for x,y in q: x=x if l else 280-x; x+=LE+(y-320)*NGH*.35; d.ellipse((x-36,TREN-y-36,x+36,TREN-y+36),fill=255)
    return np.array(im,np.float32)
g['{'],g['}']=ngoac(1),ngoac(0)
# i không chấm để đặt dấu
i=g['i']; L,n=nd.label(i>128); z=[TREN-c[0] for c in nd.center_of_mass(i>128,L,range(1,n+1))]; k=1+int(np.argmax(nd.sum(i>128,L,range(1,n+1)))); g['ı']=np.where(nd.binary_dilation(L==k,iterations=6),i,0)
MARK={'sac':.42,'huyen':.42,'hoi':.40,'nga':.46,'trang':.50,'mu':.47}
for t,k in MARK.items(): g['_'+t]=dat(D(t),k*kT*1.12,0)
g['_nang']=dat(cham,.95,0)
def ve(c,ban):
    s=2.6 if ban=='Title' else 9.; m=nd.gaussian_filter(np.pad(c,60),s)[60:-60,60:-60]>(127 if ban=='Title' else 116)
    L,n=nd.label(m); z=nd.sum(m,L,range(1,n+1)); m=np.isin(L,1+np.flatnonzero(z>(150 if ban=='Title' else 700)))
    L,n=nd.label(~m); z=nd.sum(~m,L,range(1,n+1)); return m|np.isin(L,1+np.flatnonzero(z<(120 if ban=='Title' else 500)))
def vector(m,ban):
    with tempfile.TemporaryDirectory() as t:
        Image.fromarray(np.uint8(~m)*255).convert('1').save(t+'/a.pbm'); subprocess.run(['potrace','-s','-r','72','-t','20','-a','1.1','-O',{'Title':'1.2','Text':'2'}[ban],t+'/a.pbm','-o',t+'/a.svg'],check=True)
        pen=TTGlyphPen(None); SVGPath(t+'/a.svg',transform=(.1,0,0,.1,0,DUOI)).draw(Cu2QuPen(pen,1.0,reverse_direction=False)); return pen.glyph()
TOM={'\u0301':'sac','\u0300':'huyen','\u0309':'hoi','\u0303':'nga','\u0323':'nang','\u0306':'trang','\u0302':'mu'}
VN=[a for b in 'aăâeêioôơuưyAĂÂEÊIOÔƠUƯY' for a in [b]+[U.normalize('NFC',b+t) for t in '\u0301\u0300\u0309\u0303\u0323']]
ten=lambda c:{'_':'underscore'}.get(c,'m'+c if c[0]=='_' else 'uni%04X'%ord(c))
def bien(m):  # biên trái, phải theo từng dải cao độ, đã khử nghiêng
    r={}
    for y in range(-200,900,20):
        q=np.flatnonzero(m[TREN-y-20:TREN-y].any(0))
        if len(q): r[y]=(q[0]-y*NGH,q[-1]+1-y*NGH)
    return r
def le_quang(b,vung):  # khoảng trống quang học trung bình mỗi bên
    ys=[y for y in range(*vung,20)]; x0=min(b[y][0] for y in b if vung[0]<=y<vung[1]) if any(vung[0]<=y<vung[1] for y in b) else min(v[0] for v in b.values())
    x1=max([b[y][1] for y in b if vung[0]<=y<vung[1]] or [v[1] for v in b.values()]); S=70
    return x0+np.mean([min(S,b[y][0]-x0) if y in b else S for y in ys])*.75, x1-np.mean([min(S,x1-b[y][1]) if y in b else S for y in ys])*.75
HO=(45,85)   # khe tối thiểu giữa dấu và chữ bên cạnh khi chữ trước là chữ thường, chữ hoa, đơn vị font
TREN_X=36   # chỉ xét vùng dấu: các hàng nằm trên thân chữ thường
def G0(c): d=U.normalize('NFD',c); return U.normalize('NFC',d[0]+('\u031b' if '\u031b' in d else ''))
def ke_dau(tep,nhom,adv,KE):
    """Khoảng cách cặp theo nhóm chỉ xét chữ gốc. Trả các cặp có dấu chạm chữ bên cạnh kèm khoảng cách riêng."""
    from PIL import Image,ImageDraw,ImageFont
    F=ImageFont.truetype(str(tep),500); vien={}
    for c in {x for v in nhom.values() for x in v if x.isalpha()}:
        im=Image.new('L',(900,760)); ImageDraw.Draw(im).text((200,560),c,font=F,fill=255,anchor='ls'); m=np.asarray(im)>127; r=np.full(76,-1e4); l=np.full(76,1e4)
        for y in range(76):
            x=np.flatnonzero(m[y*10:y*10+10].any(0))
            if len(x): r[y],l[y]=(x[-1]-200)*2,(x[0]-200)*2
        q=[np.concatenate([[k],r[:-1]]) for k in (-1e4,)]+[np.concatenate([r[1:],[-1e4]])]; vien[c]=(np.maximum.reduce([r,*q]),l)
    ra={}
    for a in vien:
        for b in vien:
            ga,gb=G0(a),G0(b)
            if (a==ga and b==gb) or (b.isupper() and a.islower()): continue
            h=lambda x,y:adv[ga]+KE.get((ga,gb),0)+float((vien[y][1]-vien[x][0])[:TREN_X].min())
            k,can=h(a,b),HO[a.isupper()]
            if k<can and k<h(ga,gb)-1: ra[a,b]=round(KE.get((ga,gb),0)+can-k)
    return ra
BI_DANH={'Ð':'Đ','：':':','（':'(','）':')'}   # dữ liệu game có vài chữ gõ bằng mã khác
def dung(ban):
    ks=list(g); M=dict(zip(ks,ThreadPoolExecutor(8).map(lambda k:ve(g[k],ban),ks))); GL=dict(zip(ks,ThreadPoolExecutor(8).map(lambda k:vector(M[k],ban),ks)))
    B={k:bien(M[k]) for k in ks if not (k[0]=='_' and len(k)>1)}; E=62 if ban=='Title' else 74; adv={}; dx={}
    for k,b in B.items():
        vung=(0,CAP) if k.isupper() or k in '0123456789&@#%/()[]{}$!?|\\' else (0,int(XH)) if k.isalpha() else (min(b),max(b)+20); l,r=le_quang(b,vung); e=E*(1.15 if k in '.,:;\'’‘"”“' else 1.4 if k.isupper() else 1.3 if not k.isalnum() else 1.08)
        dx[k]=e/2-l; adv[k]=round(r-l+e)
    W=max(adv[k] for k in '0123456789')
    for k in '0123456789+−=': dx[k]+=(max(W,adv[k])-adv[k])/2; adv[k]=max(W,adv[k])
    glyf={}; hm={}; cm={}; order=['.notdef','space']; p=TTGlyphPen(None); [p.moveTo((60,0)),p.lineTo((60,680)),p.lineTo((420,680)),p.lineTo((420,0)),p.closePath()]
    glyf['.notdef']=p.glyph(); hm['.notdef']=(480,60); glyf['space']=TTGlyphPen(None).glyph(); hm['space']=(235 if ban=='Title' else 250,0); cm[32]=cm[160]='space'; box={}
    for k in ks:
        n=ten(k); G_=GL[k]; mk=k[0]=='_' and len(k)>1; o=round(-khit(np.float32(M[k])*255)[0] if mk else dx[k]); G_.coordinates.translate((o,0)); G_.recalcBounds(None)
        glyf[n]=G_; hm[n]=(0 if mk else adv[k],G_.xMin); order.append(n); box[k]=(G_.xMin,G_.yMin,G_.xMax,G_.yMax)
        if not mk: cm[ord(k)]=n
    for c,k in BI_DANH.items(): cm[ord(c)]=ten(k)
    nhom={k:[k] for k in B}
    for c in VN:
        d=U.normalize('NFD',c); goc=d[0]; ds=[TOM[t] for t in d[1:] if t in TOM]
        if '\u031b' in d: goc=U.normalize('NFC',goc+'\u031b')
        if not ds: continue
        nen='ı' if goc=='i' else goc; hoa_=goc.isupper(); body={'ơ':'o','ư':'u','Ơ':'O','Ư':'U'}.get(goc,goc); body='ı' if body=='i' else body; bx=box[body]; dl=dx[nen]-dx[body]
        day=(CAP+45 if hoa_ else XH+58); giua=(bx[0]+bx[2])/2+dl+(day+60-(bx[1]+bx[3])/2)*NGH*.75-(10 if goc!='y' else 0)
        if goc=='y': giua=box['u'][0]*.5+box['u'][2]*.5+dl+45+ (day-XH/2)*NGH*.4
        p=TTGlyphPen(glyf); p.addComponent(ten(nen),(1,0,0,1,0,0)); mu=next((t for t in ds if t in('mu','trang')),None); thanh=next((t for t in ds if t not in('mu','trang')),None); k2=.94 if hoa_ else 1.
        def them(t,x,y): z=box['_'+t]; p.addComponent(ten('_'+t),(k2,0,0,k2,round(x-k2*(z[0]+z[2])/2),round(y-k2*z[1])))
        if mu: them(mu,giua-(12 if thanh and thanh!='nang' else 0),day)
        if thanh=='nang': them('nang',(bx[0]+bx[2])/2+dl-55 if goc!='y' else box['y'][2]-45,-190 if goc!='y' else -190)
        elif thanh and mu:
            z=box['_'+mu]; hm_=(z[3]-z[1])*k2
            if thanh=='nga': them('nga',giua+22,day+hm_+22)
            else: them(thanh,giua+{'sac':118,'huyen':92,'hoi':112}[thanh],day+hm_*(.72 if mu=='mu' else .92)+(0 if thanh!='hoi' else 4))
        elif thanh: them(thanh,giua+{'sac':18,'huyen':-12,'hoi':8,'nga':0}[thanh],day)
        n=ten(c); glyf[n]=p.glyph(); hm[n]=(adv[nen],0); order.append(n); cm[ord(c)]=n; nhom.setdefault(goc,[goc]).append(c)
    fb=FontBuilder(1000,isTTF=True); fb.setupGlyphOrder(order); fb.setupCharacterMap(cm); fb.setupGlyf(glyf); gt=fb.font['glyf']
    for n in order: gt[n].recalcBounds(gt)
    fb.setupHorizontalMetrics({n:(hm[n][0],getattr(gt[n],'xMin',0) or 0) for n in order}); mx=max(getattr(gt[n],'yMax',0) or 0 for n in order); mn=min(getattr(gt[n],'yMin',0) or 0 for n in order)
    asc,des=max(1000,mx+10),min(-290,mn-5); fb.setupHorizontalHeader(ascent=asc,descent=des)
    fb.setupNameTable({'familyName':BO.font['ho']+' '+ban,'styleName':'Regular','uniqueFontIdentifier':BO.font[ban]+'-1.0','fullName':BO.font['ho']+' '+ban,'psName':BO.font[ban],'version':'Version 1.000'})
    fb.setupOS2(sTypoAscender=asc,sTypoDescender=des,sTypoLineGap=0,usWinAscent=asc,usWinDescent=-des,sxHeight=int(XH),sCapHeight=CAP,fsType=0,fsSelection=0x40,usWeightClass=600); fb.setupPost(italicAngle=-17)
    # cặp chữ: so khe hở nhỏ nhất với khe chuẩn, theo nhóm chữ gốc
    chu=[k for k in B if k.isalpha() and k!='ı']+list('.,-'); fea=['languagesystem DFLT dflt;','languagesystem latn dflt;','feature kern {']; nk=0
    P={k:{y:(v[0]+dx[k],v[1]+dx[k]) for y,v in B[k].items()} for k in chu}
    def khe(a,b):
        v=[];
        for y in range(-60,CAP+60,20):
            r=max((P[a][q][1] for q in (y-20,y,y+20) if q in P[a]),default=None); l=min((P[b][q][0] for q in (y-20,y,y+20) if q in P[b]),default=None)
            if r is not None and l is not None: v.append(adv[a]+l-r)
        return min(v) if v else 200
    chuan=float(np.median([khe(a,b) for a in 'nhmuaoe' for b in 'nhmuaoe']))
    KE={}
    for a in chu:
        for b in chu:
            if b.isupper() and a.islower(): continue
            d=khe(a,b)-chuan; v=-min(130 if a.isupper() else 60,(d-22)*.8) if d>22 else (min(60,-d-12) if d<-12 else 0)
            KE[a,b]=round(v) if abs(v)>=8 else 0
            if abs(v)>=8: q=lambda c:'['+' '.join(ten(t) for t in nhom.get(c,[c]))+']'; fea.append(f' enum pos {q(a)} {q(b)} {round(v)};' if 0 else f' pos {q(a)} {q(b)} {round(v)};'); nk+=1
    fea.append('} kern;'); o=BO.tep_font(ban); o.parent.mkdir(parents=True,exist_ok=True); fb.save(o)
    rieng=ke_dau(o,nhom,adv,KE); fea[3:3]=[f' pos {ten(a)} {ten(b)} {v};' for (a,b),v in rieng.items()]   # cặp riêng phải đứng trước nhóm
    addOpenTypeFeaturesFromString(fb.font,'\n'.join(fea)); fb.save(o); print(ban,len(rieng),'cặp giãn vì dấu, nhiều nhất',max((v-KE.get((G0(a),G0(b)),0) for (a,b),v in rieng.items()),default=0))
    print(ban,'ky tu',len(cm),'asc',asc,'des',des,'cap kern',nk,'net hoa/thuong/so %.0f %.0f %.0f'%tuple(np.median([net(M[c]) for c in s]) for s in ('HNOE','nohe','0358')),'KB',o.stat().st_size//1024,flush=True)
if __name__=='__main__':
    print('xheight',XH,'k',round(kH,2),round(kS,2)); 
    from multiprocessing import get_context
    with get_context('fork').Pool(2) as p: p.map(dung,sys.argv[2:] or ['Title','Text'])
