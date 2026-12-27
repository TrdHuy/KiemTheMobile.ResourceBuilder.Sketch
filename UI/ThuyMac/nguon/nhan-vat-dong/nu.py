"""Chuyển động của nhân vật nữ. Tọa độ theo px của tranh."""
from chung import *
# --- tách ngọc bội khỏi áo
_tron=lambda cx,cy,r:((x-cx)**2+(y-cy)**2<r*r)
ngoc=(poly([(496,691),(511,691),(524,735),(532,765),(532,790),(527,801),(522,809),(516,822),(508,819),(507,827),(498,832),(462,821),(464,815),(470,805),(457,810),(454,806),(478,780),(487,750),(492,715)])>.5)
for q in ((486,532,8),(487,553,12.5),(489,577,10),(491,614,23.5),(497,648,8),(499,667,11)): ngoc|=_tron(*q)
ngoc|=poly([(483,518),(489,518),(492,590),(499,630),(508,676),(512,692),(495,692),(494,640),(487,605),(484,560)])>.5
ngoc=np.minimum(nd.gaussian_filter(ngoc.astype(np.float32),.7)*1.1,1)
lngoc=P*ngoc[...,None]
# vá áo phía sau: lót đỏ ở giữa, quần sẫm bên trái phần dưới, vạt trắng bên phải; mỗi lớp lấy màu của chính nó
lo=nd.binary_dilation(ngoc>.02,iterations=2); than=P.copy()
_xe=lambda v:np.interp(v,[520,550,580,610,660,720,745,800,845],[500,506,513,517,522,525.5,527,527,524]); _xm=lambda v:np.interp(v,[752,826],[483,505])
_do=np.median(P[U+660:U+735,L+468:L+482].reshape(-1,4),0)
for j in np.flatnonzero(lo.any(1)):
    v=j-U; i=np.flatnonzero(lo[j]); q=i-L; hang=lambda c:P[j,c+L-2:c+L+3].mean(0); tr=q.min()-5; ph=q.max()+5; e=int(round(_xe(v))); m=_do.copy(); trai=hang(tr)
    if v<700: m=trai if v>526 else P[U+545:U+556,L+470:L+474].mean((0,1))
    t=np.clip((v-690)/20,0,1); m=m*(1-t)+_do*t if v<710 else _do
    mau=np.repeat(m[None],len(q),0); t=np.clip((q-_xe(v)+.8)/1.6,0,1)[:,None]; mau=mau*(1-t)+(hang(max(ph,e+7)))*t
    if v>752:                                               # nếp gấp xám của vạt trắng chạy khuất sau sợi tua
        xg=np.interp(v,[752,765,800,850],[527,532.5,540,550]); xam=np.median(P[U+808:U+828,L+530:L+536].reshape(-1,4),0); t=np.clip((xg-q+.8)/1.6,0,1)[:,None]*np.clip((q-_xe(v)+.8)/1.6,0,1)[:,None]
        mau=mau*(1-t)+xam*t; mau[:,:3]*=1-.6*np.exp(-((q-xg)/1.3)**2)[:,None]
    if v>752: t=np.clip((_xm(v)-q+.8)/1.6,0,1)[:,None]; mau=mau*(1-t)+(np.median(P[U+845:U+880,L+470:L+495].reshape(-1,4),0) if v>770 else trai)*t; mau[:,:3]*=1-.55*np.exp(-((q-_xm(v))/1.5)**2)[:,None]
    mau[:,:3]*=1-.6*np.exp(-((q-_xe(v))/1.4)**2)[:,None]; than[j,i]=mau
_doc=nd.gaussian_filter1d(than,5,axis=0); _doc=np.where((abs(x-_xe(y))<4)[...,None]|(((abs(x-_xm(y))<4)&(y>752))|((abs(x-np.interp(y,[752,765,800,850],[527,532.5,540,550]))<4)&(y>752)))[...,None],nd.gaussian_filter1d(than,1.2,axis=0),_doc)
_van=np.where(lo[...,None],0,P-nd.gaussian_filter(P,(6,6,0))); _van=np.clip(np.roll(_van,(0,45),(0,1)),-.05,.05)*(abs(x-_xe(y))>4)[...,None]
than=np.where(lo[...,None],_doc+_van*[1,1,1,0],than)
than=than.astype(np.float32); than[...,3]=np.where(lo,1,than[...,3]); than[...,:3]=np.clip(than[...,:3],0,than[...,3:])
# --- vùng cứng: kiếm, bàn tay, bao tay, giày; vùng mềm bám vào đó và bay dần ra
co=than[...,3]>.05
kiem=poly([(395,557),(432,570),(425,595),(365,655),(362,690),(330,708),(110,985),(78,1040),(45,1036),(45,1010),(82,955),(235,745),(300,650),(330,635)])>.5
tay=poly([(212,570),(225,550),(280,550),(280,650),(320,700),(318,735),(285,757),(238,735),(228,690)])>.5
giay=(poly([(198,1185),(312,1185),(308,1225),(262,1400),(272,1520),(175,1520)])>.5)|(poly([(398,1195),(504,1195),(495,1400),(575,1480),(575,1520),(405,1520),(415,1400)])>.5)
# tóc dài và dải lụa: ghim ở mép áo và gáy, bay ở ngọn
_toc=poly([(300,165),(285,215),(268,246),(243,283),(249,318),(240,355),(220,378),(216,412),(189,440),(149,478),(140,520),(-330,520),(-330,195),(240,195),(290,158)])>.5
_ghim=co&~_toc&(y>140); _xa=_toc&co&nd.binary_erosion(~_ghim,iterations=75)
_xa=nd.binary_dilation(_xa,iterations=8)
TOC=nd.gaussian_filter(lan([(_xa,1.),(_ghim,0.)],(slice(0,U+580),slice(0,L+420))),4)
# tay áo rộng: ghim ở bao tay và cánh tay, bay ở đuôi
_duoi=poly([(-60,740),(100,740),(130,870),(-60,870)])>.5
TAY=nd.gaussian_filter(lan([(_duoi,1.),(((x>205)&(y>530))|(y<500)|tay|kiem|(y>900),0.)],(slice(U+440,U+960),slice(L-200,L+300))),5)
# vạt váy: ghim ở thắt lưng, kiếm và giày
_gt=poly([(-120,1130),(110,1150),(150,1345),(-120,1345)])>.5; _gp=poly([(690,1080),(900,1080),(900,1330),(640,1290)])>.5; _gg=poly([(300,1290),(330,1290),(330,1320),(300,1320)])>.5
_gv=(poly([(375,1040),(395,1040),(395,1062),(375,1062)])>.5)|(poly([(482,1040),(500,1040),(500,1070),(482,1070)])>.5)
VAY=nd.gaussian_filter(lan([(_gt|_gp,1.),(_gg,.38),(_gv,.22),((y<640)|kiem|tay|giay|(y>1390),0.),(((x>570)&(y<830)),0.)],(slice(U+560,None),slice(L-250,None))),6)
def truong(t):
    """Trường dịch chuyển tại pha t: (dx,dy) của thân và (dx,dy) của ngọc bội. Chỉ gồm hằng số và sóng 1, 2 chu kỳ."""
    f=f1(t); th=(1-np.cos(pi2*t))/2; W1=ss((1150-y)/630)
    dy=-7.5*th*W1-2*th*ss((450-y)/120); dx=2.6*th*np.clip((x-425)/150,-1.3,1.3)*np.exp(-((y-340)/90)**2)
    dx=dx+3*f(1,.7)*ss((285-y)/110)
    # tóc dài, dải lụa
    s=np.minimum(np.hypot(x-300,y-165)/260,1.4)*TOC
    s0=np.hypot(x-300,y-165)/260
    dx=dx+9*s*f(1,2.4*s0-1.1)+2*s*f(2,3.4*s0+.6); dy=dy+12.5*s*f(1,2.4*s0)+3*s*f(2,3.4*s0)
    # lọn tóc trước mặt và tua trâm cài
    dx=dx+4.5*ss((x-453)/30)*ss((262-y)/45)*ss((y-70)/80)*f(1,1.6)
    k=np.clip((y-112)/70,0,1)*ss((232-y)/45)*ss((284-x)/18)*ss((x-185)/30); dx=dx+5*k*f(1,1.1)+1.5*k*f(2,1.6)
    # tay áo
    ph=(y-560)/300*2.; dx=dx+TAY*(16*f(1,ph)+4*f(2,ph*1.5)); dy=dy+TAY*(9*f(1,ph+1.1)+2*f(2,ph*1.5+.8))
    # vạt váy: gợn chạy từ thắt lưng ra gấu
    p2=(y-700)/500*1.8+np.sqrt((x-430)**2+3600)/300*1.2; dx=dx+VAY*(21*f(1,p2)+5*f(2,p2*1.4)); dy=dy+VAY*(13*f(1,p2+1.1)+2*f(2,p2*1.4+1))
    # ngọc bội: con lắc quanh khoen thắt lưng, phần tua trễ nhịp
    q=np.clip((y-512)/320,0,1.1); nx=5*q*f(1,.9)+7*np.clip(q-.55,0,1)*f(1,1.9)+4*np.clip(q-.55,0,1)*f(2,1.5)
    by=-7.5*th*float(ss(np.float32((1150-512)/630)))
    return dx,dy,np.broadcast_to(nx,(H,W)).astype(np.float32),np.full((H,W),by,np.float32)
TAM,CHAN=(375.,1470.),(375.,1502.)
if __name__=='__main__':     # ảnh kiểm vùng: đỏ là tóc, lục là tay áo, lam là váy; ghim tô xám
    g=lambda l:(l[U:U+h0,L:L+w0,:3]+(1-l[U:U+h0,L:L+w0,3:])*.85); m=np.stack([TOC,TAY,VAY],-1)[U:U+h0,L:L+w0]
    W_=np.concatenate([g(than)*.55+m*.45*.999,g(than)],1); _l=lambda l:Image.fromarray((np.clip(g(l),0,1)*255).astype('uint8')).crop((430,480,570,870)).resize((700,1950),Image.LANCZOS); o=Image.new('RGB',(1400,1950)); o.paste(_l(P),(0,0)); o.paste(_l(than),(700,0)); o.save('nu-vung.png')
