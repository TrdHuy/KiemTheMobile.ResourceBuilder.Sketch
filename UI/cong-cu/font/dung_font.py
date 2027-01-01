#!/usr/bin/env python3
"""dung_font.py UI/<Style> [<kiểu font> ...]: dựng font vào asset/font từ bốn tấm nét gốc hoa, thuong, so, dau. Tên font ở mục font của bo.json, tham số từng font ở cau-hinh/font.json. Cần: pillow numpy scipy fonttools, lệnh potrace.
Mỗi chữ được đặt lên khung 1 px = 1 đơn vị font (1000/em), rồi potrace chuyển thành đường nét. Một lần chạy dựng một font, nhiều font thì lần lượt từng font."""
import subprocess,sys,tempfile,unicodedata as U
from pathlib import Path
from collections.abc import MutableMapping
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
BO=Bo(sys.argv[1]); CAP=680; TREN,DUOI=1150,-450; H=TREN-DUOI; LE=300
KIEU=sys.argv[2:] or list(BO.doc('font.json'))
if __name__=='__main__' and len(KIEU)>1:
    sys.exit(max(subprocess.run([sys.executable,__file__,sys.argv[1],b]).returncode for b in KIEU))   # lần lượt để đỡ tốn RAM
# Tham số mặc định, cau-hinh/font.json ghi đè từng khóa. Đơn vị font trừ khi ghi khác.
C={'net_goc':'net-goc',          # thư mục tấm nét trong nguon/
   'nghieng':.32,'goc':17,       # tan(góc nghiêng) lúc xếp chữ, góc ghi trong font
   'so':['0123456789','.,:;!?()/%','&@#*\'"[]+='],'dau':[['sac','huyen','hoi','nga'],['nang','trang','mu','gach'],'ơưƠƯ'],   # chữ ở từng hàng của tấm so và dau
   'cao_thuong':None,'cao_so':.97,   # cao chữ thường, chữ số so với chữ hoa; None là lấy theo tấm
   'co_chu_dau':1,               # chữ ơ ư Ơ Ư của tấm dau vẽ to hơn chữ gốc thì ghi tỉ lệ thu lại [thường, hoa]
   'phan':{},                   # ghi đè phần móc hoặc gạch lấy từ tấm dau, xem PHAN; null là không lấy, đ Đ thành chữ gốc thêm gạch; "ca" là dùng nguyên chữ của tấm dau
   'gach':[490,1,300,330],      # chỗ đặt gạch của đ, độ dày các dấu gạch, bề dài gạch của đ và Đ (bỏ trống là 300, 330)
   'phong_dau':1,                # cỡ các ký hiệu dựng từ tấm dau: ~ ` | ‹ › « » 《 》
   'tam':{},                     # {tấm: [phóng ngang, phóng dọc, gọt nét mỗi bên theo px của tấm, kéo nghiêng thêm (âm là bớt)]}, cân cỡ, độ đậm và góc giữa các tấm vẽ riêng
   'nang_ve':False,              # dấu nặng lấy hình vẽ riêng ở tấm dau; không thì dùng lại dấu chấm câu
   'dong':None,                 # [trên, dưới] chiều cao dòng; None là vừa khít chữ cao nhất
   'ti_le':1,                   # cỡ hiện so với cỡ chữ: 0.88 là nét và bề ngang nhỏ còn 0,88, chiều cao dòng giữ nguyên. Ghi vào unitsPerEm, không đụng đường nét
   'chinh':{},                   # {các chữ: [tỉ lệ phóng thêm, dịch dọc, gọt nét mỗi bên, phóng riêng bề ngang (bỏ trống là 1)]}
   'can_hang':None,              # {vuot, len, t, xuong}: co dọc từng chữ cho chân, đỉnh chạm đúng đường kẻ; chữ tròn vượt ra `vuot`, len là đỉnh b d h k l, t là đỉnh chữ t, xuong là đáy g p q y. None là giữ như tấm
   'sau':None,                   # đuôi chữ thường được xuống sâu nhất bao nhiêu; sâu hơn thì chỉ phần dưới đường chân bị nén lại. None là giữ như tấm
   'net':None,                   # độ đậm nét cần đạt {hoa, thuong, so, dau}; dau là phần gọt mỗi bên. None là giữ nét của tấm
   'muot':2.6,'nguong':127,'bo_hat':150,'lap_lo':120,'gop_diem':1.2,   # làm mượt, ngưỡng, bỏ hạt nhỏ, lấp lỗ nhỏ, sai số đường nét của potrace
   'do_min':1,                   # đồ nét ở khung lớn gấp mấy lần, để cạnh xiên thẳng và cung tròn đều; gop_diem tính theo điểm của khung lớn
   'khe_rieng':{},               # {các chữ: khe hai bên so với khe chung}
   'keo_so':15,                 # font có chữ số không đều thì cặp có chữ số chỉ kéo gần nhiều nhất từng này
   'khe':62,'cach':235,'khe_dau':[45,85],   # khe giữa hai chữ, dấu cách, khe tối thiểu giữa dấu và chữ thường, chữ hoa đứng trước
   'co_dau':{'sac':.42,'huyen':.42,'hoi':.40,'nga':.46,'trang':.50,'mu':.47,'nang':.95},   # cỡ dấu so với tấm dau, riêng nang so với dấu chấm
   'cho_dau':{'thuong':58,'hoa':45,'theo_nghieng':.75,'co_hoa':.94,'mu_lui':-12,'nang':[-55,-190],'nang_y':-45,'don':{'sac':18,'huyen':-12,'hoi':8,'nga':0},'chong':{'sac':118,'huyen':92,'hoi':112,'nga':22},'chong_cao':{'mu':.72,'trang':.92},'chong_len':{'hoi':4},'moc':[0,0]},   # chỗ đặt dấu: khe trên chữ, độ lệch ngang; chong_len là phần nâng thêm khi chồng trên mũ; moc là phần dời thêm trên ơ ư; nang_y là chỗ dấu nặng của ỵ so với mép phải chữ y
   }
TS=BO.doc('font.json'); RIENG=TS[KIEU[0]]; RIENG={**TS.get(RIENG.get('theo'),{}),**RIENG}   # theo: chép tham số của font khác rồi mới ghi đè
C.update({k:{**C[k],**v} if isinstance(v,dict) and C[k] else v for k,v in RIENG.items() if k!='theo'}); NGH=C['nghieng']
SO_DEU=KIEU[0] not in BO.font.get('so_khong_deu',[])   # mọi chữ số cùng bề rộng, để cột số thẳng hàng
def got(c,t):
    """Gọt (t dương) hay thêm (t âm) mỗi bên t px. Làm theo dải, lề đủ rộng nên kết quả không đổi mà không cần giữ khoảng cách của cả tấm."""
    if not t: return c
    r=np.empty(c.shape,np.float32); D=1024; Z=int(abs(t))+8
    for y in range(0,len(c),D):
        a=max(0,y-Z); b=c[a:y+D+Z]>128; d=np.float32(nd.distance_transform_edt(b)) if b.any() else np.zeros(b.shape,np.float32); b=~b
        d-=np.float32(nd.distance_transform_edt(b)) if not b.all() else Z; r[y:y+D]=(255*np.clip(d-t+.5,0,1))[y-a:y-a+D]
    return r
class Kho(MutableMapping):
    """Khung chữ cất phần có nét, lấy ra mới trải đủ khung: hơn một trăm khung đủ cỡ tốn trên 1 GB."""
    def __init__(s): s.d={}
    def __setitem__(s,k,c):
        ys,xs=np.flatnonzero(c.any(1)),np.flatnonzero(c.any(0)); y,x=(slice(v[0],v[-1]+1) if len(v) else slice(0,0) for v in (ys,xs)); s.d[k]=(c.shape,y,x,c[y,x].copy())
    def __getitem__(s,k): sh,y,x,v=s.d[k]; c=np.zeros(sh,v.dtype); c[y,x]=v; return c
    def __delitem__(s,k): del s.d[k]
    def __contains__(s,k): return k in s.d
    def __iter__(s): return iter(s.d)
    def __len__(s): return len(s.d)
def tach(ten,hang):
    im=Image.open(BO.nguon/C['net_goc']/f'{ten}.png').convert('L'); fx,fy,bo,keo=C['tam'].get(ten,(1,1,0,0)); fx,fy,bo,keo=(fx*3,fy*3,bo*3,keo) if C['tam'] else (fx,fy,bo,keo)   # gọt ở cỡ gấp ba cho mép mịn
    w,h=round(im.width*fx)+round(abs(keo)*im.height*fy),round(im.height*fy)
    if ten in C['tam']: im=im.transform((w,h),Image.AFFINE,(1/fx,keo/fx,-max(keo,0)*h/fx,0,1/fy,0),Image.BICUBIC,fillcolor=255)
    a=255-np.array(im,np.float32); del im; a=nd.gaussian_filter(got(a,bo),2) if bo else a; m=a>128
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
            s=b[:,max(0,p-4):q+4]; y=np.flatnonzero((s>128).any(1)); out[k]=(s[max(0,y[0]-4):y[-1]+5].copy(),cat[r]+max(0,y[0]-4),cat[r]+y[-1]+1)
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
so=tach('so',C['so']); dau=tach('dau',C['dau'])
cao=lambda d,ks:float(np.median([d[k][0].shape[0]-8 for k in ks]))
g=Kho(); NET=C['net'] or {}; do_net=lambda d,ks:float(np.median([net(d[k][0]>128) for k in ks]))
def ti_le(d,ks,can,mau,nhom):
    """Tỉ lệ phóng và phần gọt mỗi bên, để chữ cao đúng `can` và nét đậm đúng cấu hình."""
    if not NET: return can/cao(d,ks),0.
    n=do_net(d,mau); k=(can-NET[nhom])/(cao(d,ks)-n); return k,(n*k-NET[nhom])/2
kH,tH=ti_le(hoa,'BDEHIKLMNRXZ',CAP,'HNOE','hoa'); kT,tT=(kH,tH) if not C['cao_thuong'] else ti_le(thuong,'acemnorsuvwxz',CAP*C['cao_thuong'],'nohe','thuong'); kS,tS=ti_le(so,'0123456789',CAP*C['cao_so'],'0358','so')
def nap(d,hang,k,chan,t=0.):
    hang=[[c for c in h if not any(c in x for x in hang[i+1:])] for i,h in enumerate(hang)]   # chữ vẽ lại ở hàng sau thay chữ ở hàng trước
    for i,h in enumerate(hang):
        q=[d[c][2] for c in h if c in chan]; day=float(np.median(q)) if q else (i+.68)*1024/len(hang)   # hàng không có chữ đứng trên chân thì lấy theo ô
        for c in h: g[c]=got(dat(d[c][0],k,(day-d[c][2]-4)*k-t),t)
nap(hoa,['ABCDEFG','HIJKLMN','OPQRSTU','VWXYZ'],kH,'BCDEHIKLMNORSUWXZ',tH); nap(thuong,['abcdefg','hijklmn','opqrstu','vwxyz'],kT,'abcdehiklmnorsuvwxz',tT)
nap(so,C['so'],kS,'0123456789.:!?%&@#',tS); CO_SAN=set(g)
if C['sau']:
    for c in thuong:
        m=g[c]; y=khit(m)[2]
        if y<-C['sau']: p=m[TREN:TREN-y]; n=round(C['sau']); q=np.array(Image.fromarray(np.uint8(p)).resize((p.shape[1],n),Image.BICUBIC),np.float32); m=m.copy(); m[TREN:]=0; m[TREN:TREN+n]=q; g[c]=m
for c in '.:!?': g[c]=np.roll(g[c],khit(g[c])[2],0)   # chân dấu câu nằm đúng đường chân chữ
for c in ',;': g[c]=np.roll(g[c],khit(g[c])[2]+95,0)
if C['can_hang']:   # hai đường kẻ dưới, trên của từng nhóm chữ
    V,LN,DT,XU=(C['can_hang'][k] for k in ('vuot','len','t','xuong')); XM=CAP*C['cao_thuong']
    for ks_,d0,d1 in (('ABDEFHIKLMNPRTVWXYZ147',0,CAP),('CGOS03689',-V,CAP+V),('UJ5',-V,CAP),('2',0,CAP+V),('vwxz',0,XM),('aceos',-V,XM+V),('mnr',0,XM+V),('u',-V,XM),('bd',-V,LN),('hkl',0,LN),('f',0,LN+V),('t',-V,DT),('gpq',XU,XM+V),('y',XU,XM),('Q',None,CAP+V),('i',0,None)):
        for c in ks_:
            m=g[c]; b=khit(m); k=(d1-d0)/(b[3]-b[2]) if None not in (d0,d1) else kQ if c=='Q' else 1
            if c=='O': kQ=k
            if c=='i': L,n=nd.label(m>128); q=[khit(np.float32(L==j)*255) for j in range(1,n+1)]; k=XM/max(v[3]-v[2] for v in q)   # thân i cao bằng chữ thường
            o=np.array(Image.fromarray(np.uint8(np.pad(cat_o(m),4))).resize((b[1]-b[0]+8,round((b[3]-b[2]+8)*k)),Image.BICUBIC),np.float32); day=d0 if d0 is not None else d1-(b[3]-b[2])*k; g[c]=np.roll(dat(o,1,day-4*k),b[0]-4-LE,1)
XH=khit(g['x'])[3]; D=lambda t:dau[t][0]; DR=0.62*kT
PHAN={'ơ':('o',.78,9,.84),'ư':('u',.7,9,.80),'Ơ':('O',.78,9,.88),'Ư':('U',.75,9,.86),'đ':('d',0,9,.70),'Đ':('D',-9,.60,.30,.68),**C['phan']}   # chữ gốc; phần lấy từ tấm dau: từ x, tới x, từ y, tới y theo khổ chữ gốc
for c in C['dau'][2] if C['cao_thuong'] else '':   # tấm dau vẽ sẵn cả chữ, cùng cỡ với hai tấm chữ: thân giữ chữ gốc, chỉ lấy móc hoặc gạch
    if not PHAN[c]: continue
    ca=PHAN[c]=='ca'; goc,x0,x1,y0,y1=('ouOUdD'['ơưƠƯđĐ'.index(c)],0,0,0,0) if ca else (*PHAN[c],9)[:5]; n='hoa' if c.isupper() else 'thuong'; k=(kH if c.isupper() else kT)*(C['co_chu_dau'] if C['co_chu_dau']==1 else C['co_chu_dau'][c.isupper()]); t=(do_net(dau,c)*k-NET[n])/2 if NET else 0
    m=got(dat(D(c),k,-4*k-t),t); u,b=khit(g[goc]),khit(m); m=np.roll(m,u[1]-b[1] if c=='Đ' else u[0]-b[0],1); m=np.roll(m,b[2]-u[2],0); w,h=u[1]-u[0],u[3]-u[2]
    if ca: g[c]=m; continue
    vung=np.zeros_like(m); vung[max(0,TREN-round(u[2]+y1*h)):TREN-round(u[2]+y0*h),max(0,round(u[0]+x0*w)):round(u[0]+x1*w)]=1; g[c]=got(got(np.maximum(g[goc],m*vung),-14),14)   # khép khe nhỏ ở chỗ nối
for c,goc in zip('ơưƠƯ','ouOU'):   # móc lấy từ tấm dấu, thân dùng đúng chữ gốc
    if c in g: continue
    b=dat(D(c),(khit(g[goc])[3]-khit(g[goc])[2])/ (0.80*(D(c).shape[0]-8)),0); x0,x1,y0,y1=khit(b); u=khit(g[goc]); ch=u[3]-u[2]
    f=D(c); hh,ww=f.shape; mm=f[:int(hh*.40),int(ww*.60):].copy(); L,n=nd.label(mm>128); mm[L!=1+int(np.argmax(nd.sum(mm>128,L,range(1,n+1))))]=0
    mk=cat_o(dat(mm,(0.42 if c in 'ơư' else 0.36)*ch/mm.shape[0])); t=g[goc].copy(); y=TREN-round(u[3]+ch*.17); x=u[1]-round(mk.shape[1]*(.42 if c in 'ơƠ' else .62 if c=='ư' else .45))
    t[y:y+mk.shape[0],x:x+mk.shape[1]]=np.maximum(t[y:y+mk.shape[0],x:x+mk.shape[1]],mk); g[c]=t
def gop(*l): r=l[0].copy(); [np.maximum(r,q,out=r) for q in l[1:]]; return r
def dich(c,dx,dy=0): return np.roll(np.roll(c,round(dx),1),-round(dy),0)
gach=lambda w,y,h=1.: dat(D('gach'),0.40*kT*h*C['gach'][1],y,rong=w/(D('gach').shape[1]-8))
GD,GH=C['gach'][2:] or (300,330)
if 'đ' not in g: g['đ']=gop(g['d'],dich(gach(GD,C['gach'][0],.8),khit(g['d'])[1]-LE+38-GD))
if 'Đ' not in g: x=khit(g['D']); g['Đ']=gop(g['D'],dich(gach(GH,300),x[0]-LE-55))
g['-']=gach(230,230); g['−']=gach(360,280); g['–']=gach(420,230); g['—']=gach(720,230); g['_']=gach(480,-110)
cham=cat_o(g['.']); MAU_TAM=Kho(); [MAU_TAM.__setitem__(c,g[c]) for c in CO_SAN]; ck=khit(g['.']); g['·']=dich(g['.'],0,250); g['…']=gop(*[dich(g['.'],i*165) for i in range(3)]); g['•']=dat(cham,1.75,190)
PD=C['phong_dau']; nhon=lambda k,y,q,r=None: dat(np.pad(D('mu'),6),k*PD,y+(1-PD)*150,xoay=q,rong=r and r*PD)
g['‹']=nhon(.5*kT,90,90); g['›']=nhon(.5*kT,90,-90); g['<']=nhon(.62*kT,60,90); g['>']=nhon(.62*kT,60,-90)
g['《']=gop(nhon(.72*kT,0,90,.5*kT),dich(nhon(.72*kT,0,90,.5*kT),150)); g['》']=gop(nhon(.72*kT,0,-90,.5*kT),dich(nhon(.72*kT,0,-90,.5*kT),150))
g['«']=gop(g['‹'],dich(g['‹'],150)); g['»']=gop(g['›'],dich(g['›'],150)); g['×']=dat(cat_o(dat(np.pad(cat_o(g['+']),20),1,0,xoay=45)),.95,60)
g['²']=dat(cat_o(g['2']),.55,CAP*.48); g['~']=dat(D('nga'),.62*kT*PD,240); g['^']=dat(D('mu'),.7*kT,420); g['`']=dat(D('huyen'),.6*kT*PD,460)
ph=cat_o(g[',']); g['’']=dat(ph,1.05,450); g['‘']=dat(ph[::-1,::-1],1.05,450); g['”']=gop(g['’'],dich(g['’'],165)); g['“']=gop(g['‘'],dich(g['‘'],165))
g['\\']=dat(cat_o(g['/'])[:,::-1],1,khit(g['/'])[2]); doc=dat(np.pad(D('gach'),4),1.25*kT,-90,xoay=90-C['goc'],rong=.8*kT*PD); g['|']=doc
s=khit(g['S']); v=dat(cat_o(doc),1); w=khit(v); v=dat(cat_o(doc),(CAP+150)/(w[3]-w[2]),-75,rong=.62); w=khit(v); g['$']=gop(g['S'],dich(v,(s[0]+s[1]-w[0]-w[1])/2))
def ngoac(l):
    im=Image.new('L',(1700,H),0); d=ImageDraw.Draw(im); P=[(250,760),(150,730),(140,560),(120,380),(30,320),(120,260),(100,80),(90,-60),(180,-100)]; q=[]
    for (a,b),(c,e) in zip(P,P[1:]): q+=[(a+(c-a)*t/12,b+(e-b)*t/12) for t in range(12)]
    for x,y in q: x=x if l else 280-x; x+=LE+(y-320)*NGH*.35; d.ellipse((x-36,TREN-y-36,x+36,TREN-y+36),fill=255)
    return np.array(im,np.float32)
g['{'],g['}']=ngoac(1),ngoac(0); g.update(MAU_TAM)   # chữ nào tấm đã vẽ thì dùng đúng chữ đó
for ks_,(k,y,t,*ng) in C['chinh'].items():
    for c in ks_: b=khit(g[c]); g[c]=got(dat(np.pad(cat_o(g[c]),4),k,b[2]+y-4*k,rong=k*ng[0] if ng else None),t)
# i không chấm để đặt dấu
i=g['i']; L,n=nd.label(i>128); z=[TREN-c[0] for c in nd.center_of_mass(i>128,L,range(1,n+1))]; k=1+int(np.argmax(nd.sum(i>128,L,range(1,n+1)))); g['ı']=np.where(nd.binary_dilation(L==k,iterations=6),i,0)
for t,k in C['co_dau'].items(): g['_'+t]=dat(cham,k,0) if t=='nang' and not C['nang_ve'] else got(dat(D(t),k*kT*1.12,0),NET.get('dau',0))
def ve(c,S=1):
    m=nd.gaussian_filter(np.pad(c,60),C['muot'])[60:-60,60:-60]; m=(np.asarray(Image.fromarray(m).resize((m.shape[1]*S,m.shape[0]*S),Image.BICUBIC)) if S>1 else m)>C['nguong']
    L,n=nd.label(m); z=nd.sum(m,L,range(1,n+1)); m=np.isin(L,1+np.flatnonzero(z>C['bo_hat']*S*S))
    L,n=nd.label(~m); z=nd.sum(~m,L,range(1,n+1)); return m|np.isin(L,1+np.flatnonzero(z<C['lap_lo']*S*S))
def vector(m,S=1,goc=(0,DUOI)):
    with tempfile.TemporaryDirectory() as t:
        Image.fromarray(np.uint8(~m)*255).convert('1').save(t+'/a.pbm'); subprocess.run(['potrace','-s','-r','72','-t','20','-a','1.1','-O',str(C['gop_diem']),t+'/a.pbm','-o',t+'/a.svg'],check=True)
        pen=TTGlyphPen(None); SVGPath(t+'/a.svg',transform=(.1/S,0,0,.1/S,*goc)).draw(Cu2QuPen(pen,1.0,reverse_direction=False)); return pen.glyph()
def do_min(c,S):
    """Đồ nét ở khung lớn gấp S lần, chỉ lấy phần có nét để đỡ tốn RAM."""
    m=c>30; ys,xs=np.flatnonzero(m.any(1)),np.flatnonzero(m.any(0)); y0,y1,x0,x1=max(0,ys[0]-16),min(len(c),ys[-1]+17),max(0,xs[0]-16),xs[-1]+17
    return vector(ve(c[y0:y1,x0:x1],S),S,(int(x0),int(TREN-y1)))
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
HO=C['khe_dau']   # khe tối thiểu giữa dấu và chữ bên cạnh khi chữ trước là chữ thường, chữ hoa, đơn vị font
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
    ks=list(g); DO={'hoa':'HNOE','thuong':'nohe','so':'0358'}
    def mot(k):   # xong chữ nào chỉ giữ số đo và đường nét, bỏ ngay mặt nạ
        m=ve(g[k]); dau_=k[0]=='_' and len(k)>1; return do_min(g[k],C['do_min']) if C['do_min']>1 else vector(m),khit(np.float32(m)*255)[0] if dau_ else bien(m),net(m) if k in ''.join(DO.values()) else None
    with ThreadPoolExecutor(4) as e: R=dict(zip(ks,e.map(mot,ks)))
    GL={k:R[k][0] for k in ks}; B={k:R[k][1] for k in ks if not (k[0]=='_' and len(k)>1)}; E=C['khe']; KR={c:v for cs,v in C['khe_rieng'].items() for c in cs}; adv={}; dx={}
    for k,b in B.items():
        vung=(0,CAP) if k.isupper() or k in '0123456789&@#%/()[]{}$!?|\\' else (0,int(XH)) if k.isalpha() else (min(b),max(b)+20); l,r=le_quang(b,vung); e=E*KR.get(k,1.15 if k in '.,:;\'’‘"”“' else 1.4 if k.isupper() else 1.3 if not k.isalnum() else 1.08)
        dx[k]=e/2-l; adv[k]=round(r-l+e)
    W=max(adv[k] for k in '0123456789')
    for k in '0123456789+−=' if SO_DEU else '': dx[k]+=(max(W,adv[k])-adv[k])/2; adv[k]=max(W,adv[k])
    glyf={}; hm={}; cm={}; order=['.notdef','space']; p=TTGlyphPen(None); [p.moveTo((60,0)),p.lineTo((60,680)),p.lineTo((420,680)),p.lineTo((420,0)),p.closePath()]
    glyf['.notdef']=p.glyph(); hm['.notdef']=(480,60); glyf['space']=TTGlyphPen(None).glyph(); hm['space']=(C['cach'],0); cm[32]=cm[160]='space'; box={}
    for k in ks:
        n=ten(k); G_=GL[k]; mk=k[0]=='_' and len(k)>1; o=round(-R[k][1] if mk else dx[k]); G_.coordinates.translate((o,0)); G_.recalcBounds(None)
        glyf[n]=G_; hm[n]=(0 if mk else adv[k],G_.xMin); order.append(n); box[k]=(G_.xMin,G_.yMin,G_.xMax,G_.yMax)
        if not mk: cm[ord(k)]=n
    for c,k in BI_DANH.items(): cm[ord(c)]=ten(k)
    nhom={k:[k] for k in B}; Q=C['cho_dau']
    for c in VN:
        d=U.normalize('NFD',c); goc=d[0]; ds=[TOM[t] for t in d[1:] if t in TOM]
        if '\u031b' in d: goc=U.normalize('NFC',goc+'\u031b')
        if not ds: continue
        nen='ı' if goc=='i' and ds!=['nang'] else goc; hoa_=goc.isupper(); body={'ơ':'o','ư':'u','Ơ':'O','Ư':'U'}.get(goc,goc); body='ı' if body=='i' else body; bx=box[body]; dl=dx[nen]-dx[body]
        day=(CAP+Q['hoa'] if hoa_ else XH+Q['thuong']); giua=(bx[0]+bx[2])/2+dl+(day+60-(bx[1]+bx[3])/2)*NGH*Q['theo_nghieng']-(10 if goc!='y' else 0)
        if '\u031b' in d: giua+=Q['moc'][0]; day+=Q['moc'][1]
        if goc=='y': giua=box['u'][0]*.5+box['u'][2]*.5+dl+45+ (day-XH/2)*NGH*.4
        p=TTGlyphPen(glyf); p.addComponent(ten(nen),(1,0,0,1,0,0)); mu=next((t for t in ds if t in('mu','trang')),None); thanh=next((t for t in ds if t not in('mu','trang')),None); k2=Q['co_hoa'] if hoa_ else 1.
        def them(t,x,y): z=box['_'+t]; p.addComponent(ten('_'+t),(k2,0,0,k2,round(x-k2*(z[0]+z[2])/2),round(y-k2*z[1])))
        if mu: them(mu,giua+(Q['mu_lui'] if thanh and thanh!='nang' else 0),day)
        if thanh=='nang': them('nang',(bx[0]+bx[2])/2+dl+Q['nang'][0] if goc!='y' else box['y'][2]+Q['nang_y'],Q['nang'][1])
        elif thanh and mu:
            z=box['_'+mu]; hm_=(z[3]-z[1])*k2
            if thanh=='nga': them('nga',giua+Q['chong']['nga'],day+hm_+22+Q['chong_len'].get('nga',0))
            else: them(thanh,giua+Q['chong'][thanh],day+hm_*Q['chong_cao'][mu]+Q['chong_len'].get(thanh,0))
        elif thanh: them(thanh,giua+Q['don'][thanh],day)
        n=ten(c); glyf[n]=p.glyph(); hm[n]=(adv[nen],0); order.append(n); cm[ord(c)]=n; nhom.setdefault(goc,[goc]).append(c)
    fb=FontBuilder(1000,isTTF=True); fb.setupGlyphOrder(order); fb.setupCharacterMap(cm); fb.setupGlyf(glyf); gt=fb.font['glyf']
    for n in order: gt[n].recalcBounds(gt)
    fb.setupHorizontalMetrics({n:(hm[n][0],getattr(gt[n],'xMin',0) or 0) for n in order}); mx=max(getattr(gt[n],'yMax',0) or 0 for n in order); mn=min(getattr(gt[n],'yMin',0) or 0 for n in order)
    asc,des=C['dong'] or (max(1000,mx+10),min(-290,mn-5)); fb.setupHorizontalHeader(ascent=asc,descent=des)
    fb.setupNameTable({'familyName':BO.font['ho']+' '+ban,'styleName':'Regular','uniqueFontIdentifier':BO.font[ban]+'-1.0','fullName':BO.font['ho']+' '+ban,'psName':BO.font[ban],'version':'Version 1.000'})
    fb.setupOS2(sTypoAscender=asc,sTypoDescender=des,sTypoLineGap=0,usWinAscent=asc,usWinDescent=-des,sxHeight=int(XH),sCapHeight=CAP,fsType=0,fsSelection=0x40,usWeightClass=600); fb.setupPost(italicAngle=-C['goc'])
    # cặp chữ: so khe hở nhỏ nhất với khe chuẩn, theo nhóm chữ gốc
    chu=[k for k in B if k.isalpha() and k!='ı']+list('.,-'+('' if SO_DEU else '0123456789')); fea=['languagesystem DFLT dflt;','languagesystem latn dflt;','feature kern {']; nk=0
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
            if a.isdigit() or b.isdigit(): v=max(v,-C['keo_so'])
            KE[a,b]=round(v) if abs(v)>=8 else 0
            if abs(v)>=8: q=lambda c:'['+' '.join(ten(t) for t in nhom.get(c,[c]))+']'; fea.append(f' enum pos {q(a)} {q(b)} {round(v)};' if 0 else f' pos {q(a)} {q(b)} {round(v)};'); nk+=1
    fea.append('} kern;'); o=BO.tep_font(ban); o.parent.mkdir(parents=True,exist_ok=True); fb.save(o)
    rieng=ke_dau(o,nhom,adv,KE); fea[3:3]=[f' pos {ten(a)} {ten(b)} {v};' for (a,b),v in rieng.items()]   # cặp riêng phải đứng trước nhóm
    addOpenTypeFeaturesFromString(fb.font,'\n'.join(fea))
    if C['ti_le']!=1:   # tăng số đơn vị mỗi cỡ, bù lại chân và đỉnh dòng
        q=lambda v:round(v/C['ti_le']); h2,o2=fb.font['hhea'],fb.font['OS/2']; fb.font['head'].unitsPerEm=q(1000); h2.ascent,h2.descent=o2.sTypoAscender,o2.sTypoDescender=q(asc),q(des); o2.usWinAscent,o2.usWinDescent=q(asc),q(-des)
    fb.save(o); print(ban,len(rieng),'cặp giãn vì dấu, nhiều nhất',max((v-KE.get((G0(a),G0(b)),0) for (a,b),v in rieng.items()),default=0))
    print(ban,'ky tu',len(cm),'asc',asc,'des',des,'cap kern',nk,'net hoa/thuong/so %.0f %.0f %.0f'%tuple(np.median([R[c][2] for c in s]) for s in DO.values()),'KB',o.stat().st_size//1024,flush=True)
if __name__=='__main__':
    print(KIEU[0],'xheight',XH,'k',round(kH,2),round(kT,2),round(kS,2)); dung(KIEU[0])
