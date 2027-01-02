# Bố cục Phong Đô #369, khung 2580x2310. 1 m = 19,5 px khung ngang, 10,3 px khung sâu, 16,5 px khung cao. Người 1,8 m.
rd=random.Random(369);SI=math.sin(E)
M['co']=mat('co',(104,120,66));M['la']=mat('la',(50,74,56));M['la2']=mat('la2',(74,98,62));M['ngoi']=mat('ngoi',(70,70,80));M['ngoi2']=mat('ngoi2',(48,49,58));M['noc']=mat('noc',(150,146,140))
M['tuong']=mat('tuong',(176,168,154));M['da']=mat('da',(146,146,150));M['da2']=mat('da2',(112,116,122));M['san']=mat('san',(190,182,164));M['dat']=mat('dat',(170,148,116));M['nuoc']=mat('nuoc',(22,104,108));M['chu']=mat('chu',(168,168,166));M['cua']=mat('cua',(92,46,34));M['go']=mat('go',(104,62,42));M['vai']=mat('vai',(140,52,44))
for n,c,k in(('rung',(50,66,56),'chan'),('co_vang',(172,146,78),'co'),('dat_nau',(134,104,76),'co'),('san_phu',(116,114,126),'san'),('san_bai',(124,122,133),'san'),('reu',(98,114,70),'co'),('bai_doc',(164,158,112),'dat'),('bai_mo',(170,140,112),'dat'),('nui',(92,98,106),'da2'),('mo_dat',(150,138,70),'chan'),('dong',(74,96,84),'chan'),('ngoc',(150,236,206),'chan'),('gom',(132,106,84),'chan'),('nam',(226,214,190),'chan'),('gach',(150,92,66),'chan'),('lua',(255,150,40),'chan'),('den_bia',(44,46,52),'da'),('trang_bia',(222,220,212),'da'),('doc',(70,150,116),'nuoc')): them_mau(n,c,k)
M['vaico']=mat('vaico',(140,52,44));M['cotco']=mat('cotco',(104,62,42));them_mau('duong',(190,182,164),'san');KHONG_BONG|={'duong','bai_doc','bai_mo','san_bai','dat','reu','san_phu'}
them_mau('mat_cau',(190,182,164),'san')
[gach(k_,.95,.756) for k_ in('san_phu','san_bai','duong','mat_cau')];MAU+=[('viên lát',.756*PM*SI,None),('viên lát',None,.95*PM*.95)]
V3=lambda x,y,z=0:Vector((x,y,z))
TY=.75;_dv=dat_vat   # cỡ trong các hàm dưới là số của bản khung đầu; đặt xuống map thì thu theo chuẩn đo ở Làng Bến Trúc
def dat_vat(x,y,yaw=0,z=0,ty=TY): return _dv(x,y,yaw,z)@Matrix.Scale(ty,4)
MO_TA=[];DENX=[];_REC=[None];_mesh=mesh
def mesh(n,v,f,m,T=None):
    _mesh(n,v,f,m,T)
    if _REC[0] is not None: _REC[0]+=[PX(T@Vector(p) if T else Vector(p)) for p in v]
def ta(f,ten,mo):
    def g(*a,**k):
        cu=_REC[0];_REC[0]=[];q=f(*a,**k);p=_REC[0];_REC[0]=cu
        if p and cu is None: x=[i[0]/.3 for i in p];y=[i[1]/.3 for i in p];MO_TA.append([ten,round(min(x)),round(min(y)),round(max(x)),round(max(y)),mo])
        return q
    return g
import bmesh
def da_vo(T,x0,x1,y0,y1,z0,z1,m='da',cat=.24):   # khối đá tự nhiên: góc mẻ lệch nhau, mặt không vuông
    w=(x1-x0,y1-y0,z1-z0);p=[]
    for i in range(8):
        c=[(x0,x1)[i&1],(y0,y1)[i>>1&1],(z0,z1)[i>>2]];s=[1,-1][i&1],[1,-1][i>>1&1],[1,-1][i>>2]
        for k in range(3): q=list(c);q[k]+=s[k]*w[k]*rs.uniform(.03,cat*(1.5 if i>3 else .7));q=[v+rs.uniform(-.03,.03)*w[j] for j,v in enumerate(q)];p.append(q)
    b=bmesh.new();[b.verts.new(q) for q in p];o=bmesh.ops.convex_hull(b,input=b.verts);b.verts.index_update();F=[[v.index for v in q.verts] for q in b.faces];b.verts.ensure_lookup_table();mesh('dv',[tuple(v.co) for v in b.verts],F,m,T);b.free()
_I3=_ico(3);rs=random.Random(21)
def _da(x,y,r):   # tảng đá tự nhiên: bề mặt gồ ghề, dẹt, mỗi tảng một dáng, không phải khối đa diện đều
    g=G(x,y);u=[Vector((rs.gauss(0,1),rs.gauss(0,1),rs.gauss(0,1))).normalized() for _ in range(7)];k=[rs.uniform(.62,.95) for _ in u];a=rs.uniform(0,6.28);sx,sy,sz=rs.uniform(.9,1.3),rs.uniform(.5,.72),rs.uniform(.34,.66);v=[]
    for p in _I3[0]:
        d=min([1]+[c/max(.01,p.dot(n)) for n,c in zip(u,k) if p.dot(n)>.2]);d*=1+.05*math.sin(p.x*9+a)*math.sin(p.y*8+a*2)+rs.uniform(-.018,.018);q=Vector((p.x*d*sx,p.y*d*sy,0));v.append(g+V3(q.x*math.cos(a)-q.y*math.sin(a),q.x*math.sin(a)+q.y*math.cos(a),p.z*d*sz+.14)*r)
    mesh('da',v,_I3[1],'da2')
    if r>.45: q=[PX(u) for u in v];MAU.append(('đá',max(p[1] for p in q)-min(p[1] for p in q),max(p[0] for p in q)-min(p[0] for p in q)))
da=ghi('da',_da,lambda x,y,r:[x,y,r*.95])
# ---------- khung bố cục: đường, bãi, vùng
SONG=[(690,-60),(740,60),(800,150),(870,260),(935,385),(1030,540),(1060,680),(1010,800),(965,930),(955,1050),(1000,1190),(1130,1310),(1290,1420),(1420,1530),(1487,1660),(1540,1790),(1620,1950),(1760,2110),(1950,2260),(2080,2400)]
DUONG=[([(140,1496),(215,1490),(330,1462),(450,1462),(560,1480),(622,1494)],3.2),([(622,1494),(628,1350),(650,1220),(675,1125)],3.2),([(675,1125),(600,1040),(535,930),(516,804)],3),([(675,1125),(740,1060),(830,1050)],3.2),([(1076,1050),(1240,1050),(1480,1052),(1800,1042),(2100,1016),(2365,996),(2450,990)],3.3),
([(1366,90),(1366,150),(1345,300),(1325,385),(1308,520),(1270,760),(1245,960),(1240,1050)],3.2),([(1325,385),(1180,385),(1056,385)],3),([(814,385),(660,380),(530,392),(496,440),(494,560),(506,700),(516,804)],3),
([(622,1494),(580,1600),(496,1712)],2.8),([(622,1494),(790,1528),(880,1620),(988,1761)],2.8),([(988,1761),(1160,1765),(1330,1712)],3),([(1642,1606),(1790,1555)],3.2),([(1790,1555),(1870,1450),(1955,1308)],3),([(1955,1308),(1880,1190),(1800,1042)],3),([(1790,1555),(1920,1605),(2092,1699)],3),
([(496,1712),(600,1840),(739,1980)],2.6),([(988,1761),(860,1870),(739,1980)],2.6),([(739,1980),(830,2085),(950,2112),(1051,2110)],2.6),([(2092,1699),(2020,1840),(1930,1940),(1870,2005)],2.8),([(2092,1699),(2230,1600),(2325,1480),(2330,1345)],2.8),([(1920,1036),(1920,905),(1920,735),(1920,390)],3.4)]
BAI=[(q['x'],q['y'],q['r'],q['code']) for q in CF['quai']]
VUNG=dict(doc=[(165,165),(400,130),(740,120),(900,300),(1030,540),(1060,700),(960,900),(955,1120),(640,1120),(480,1010),(330,930),(165,700)],chien=[(140,1420),(215,1120),(480,1010),(640,1120),(955,1120),(1040,1240),(1300,1440),(1450,1600),(1500,1760),(1480,1930),(1290,2140),(1000,2190),(620,2120),(330,1960),(215,1760),(140,1560)],dong=[(950,335),(1290,325),(1300,90),(1432,90),(1432,895),(2460,895),(2460,1060),(1700,1110),(960,1120),(960,900),(1060,700),(1030,540)],mo=[(965,1100),(1700,1085),(2400,1045),(2420,1500),(2430,1740),(2440,1960),(2300,2040),(2120,2110),(1750,2100),(1540,1790),(1420,1530),(1290,1420),(1000,1190)],phu=[(1440,232),(2400,232),(2400,912),(1440,912)])
def trong_da_giac(x,y,p):
    k=False
    for (a,b),(c,d) in zip(p,p[1:]+p[:1]):
        if (b>y)!=(d>y) and x<(c-a)*(y-b)/(d-b)+a: k=not k
    return k
def xa(x,y,p):   # khoảng cách mét tới đường gấp khúc
    m=99
    for (a,b),(c,d) in zip(p,p[1:]):
        ux,uy,px,py=(c-a)/PM,(d-b)/PM/SI,(x-a)/PM,(y-b)/PM/SI;t=max(0,min(1,(px*ux+py*uy)/(ux*ux+uy*uy)));m=min(m,math.hypot(px-t*ux,py-t*uy))
    return m
def go_ghe(p):   # viền vùng đất tự nhiên, không thẳng
    o=[]
    for (a,b),(c,d) in zip(p,p[1:]+p[:1]):
        n=max(1,round(math.hypot(c-a,d-b)/45));o+=[(a+(c-a)*i/n+rd.uniform(-16,16),b+(d-b)*i/n+rd.uniform(-11,11)) for i in range(n)]
    return o
for k_ in('doc','chien','dong','mo'): VUNG[k_]=go_ghe(VUNG[k_])
SD=[(muot(p,5),w) for p,w in DUONG];CAU=[([(814,385),(1056,385)],4.4),([(830,1050),(1076,1050)],4.4),([(1330,1712),(1642,1606)],5)];SD+=CAU;SS=muot(SONG,5);CHIEM=[]   # CHIEM: chỗ đã có vật lớn (x, y, bán kính mét)
def rong(x,y,r=.5,h=0,song=5.2):   # chỗ đặt vật bán kính r, cao h: không lấn đường, sông, vật khác và không che bãi quái
    if any(xa(x,y,p)<w/2+r+.3 for p,w in SD) or xa(x,y,SS)<song+r: return False
    if any(math.hypot((x-a)/PM,(y-b)/PM/SI)<r+s for a,b,s in CHIEM): return False
    for a,b,q,_ in BAI:
        k=q*.3+12;n=max(1,int(h*16.5/25))
        if any(((x-a)/(k*(1.35 if q>200 else 1)+r*PM))**2+((y-h*16.5*i/n-b)/(k+r*10))**2<1 for i in range(n+1)): return False
    return True
BAO_VE=[(120,1370,235,1515),(2350,870,2470,1015),(1295,20,1435,160),(2030,1780,2400,1965),(2275,1150,2395,1310),(800,1120,935,1205),(880,1890,1220,2130),(1445,590,1620,735),(2220,590,2400,735),(1820,800,2020,950)]   # khung nhìn của vật quan trọng, cây đá không được che
def che_vat(x,y,r,h): return any(x+r*PM>a and x-r*PM<c and y>b and y-h*16.5<d and y>d-60 for a,b,c,d in BAO_VE)
def thoang(x,y,h):   # thân và tán không che đường, cầu
    return not che_vat(x,y,1.8,h) and all(min(xa(x,y-h*16.5*i/4,p) for p,_ in SD)>2.6 for i in range(5))
def elip(g,rx,ry,rz,m,nhieu=.1,sub=1):
    mesh('e',[g+V3(p.x*rx,p.y*ry,p.z*rz)*(1+rd.uniform(-nhieu,nhieu)) for p in ICO[sub][0]],ICO[sub][1],m)
def nui(x,y,r,h,m='nui'):   # mỏm đá dựng
    elip(G(x,y)+V3(0,0,h*.15),r,r*.8,h*.9,m,.16)
    if r>1.2: a=rd.uniform(0,6);elip(G(x,y)+V3(r*.7*math.cos(a),r*.5*math.sin(a),0),r*.6,r*.5,h*.5,'da2',.16)
def _thong(x,y,h=6):   # thông cổ tán dẹt nhiều tầng
    g=G(x,y);s=rd.choice((-1,1));p=[g+V3(0,0,.25),g+V3(s*h*.07,0,h*.35),g+V3(-s*h*.05,0,h*.65),g+V3(s*h*.03,0,h*.9)]
    for i,(a,b) in enumerate(zip(p,p[1:])): thanh(a,b,(.2-.05*i)*h/6,'go',n=6)
    for k,(z,r) in enumerate(((.5,.3),(.62,.34),(.74,.28),(.86,.24),(.95,.15))): u=s*(-1)**k*h*.14*(1 if k<4 else 0);elip(g+V3(u,rd.uniform(-.4,.4),h*z),h*r,h*r*.75,h*.055,'la' if k%2 else 'la2',.14)
thong=ghi('cay',lop_lay('cay',_thong,6,True),lambda x,y,*a,**k:[x,y,.45])
THONG=lambda x,y,h=3.9,lay=True: thong(x,y,h,lay=lay,mau='thong')
def _kho(x,y,h=5):
    g=G(x,y);t=g+V3(.2,0,h*.5);thanh(g+V3(0,0,.25),t,.2,'go',n=6)
    for i in range(7): a=i*.9;q=t+V3(math.cos(a)*h*.3,math.sin(a)*h*.18,h*rd.uniform(.2,.48));thanh(t,q,.07,'go',n=5)
kho=ghi('cay',lop_lay('cay',_kho,5,True),lambda x,y,*a,**k:[x,y,.4])
def _bui(x,y,h=1):
    for i in range(4): elip(G(x,y)+V3(rd.uniform(-.5,.5),rd.uniform(-.3,.3),h*.58),h*.55,h*.45,h*.48,'la2')
bui=lop_lay('lau',_bui,1,True)
COTD=[]   # chân cột đèn: bụi, lau đứng ngay sau đỉnh cột trông như mọc trên cột
def tranh_cot(f): return lambda x,y,*a,**k: None if any(abs(x-u)<22 and v-72<y<v for u,v in COTD) else f(x,y,*a,**k)
bui=tranh_cot(bui);lau=tranh_cot(lau)
def dai_cong(ten,loai,x,y,z,cao,day=0,ty=TY): that(ten,loai,G(x,y,z),G(x,y,z+cao*ty),day*ty)
# ---------- đồ vật của map, cỡ mét
def bia(x,y,h=2.1,m='da',yaw=0,ten=None):
    T=dat_vat(x,y,yaw);hop(-.55,.55,-.3,.3,-.1,.28,m,T);hop(-.38,.38,-.11,.11,.28,h-.18,m,T);hop(-.44,.44,-.14,.14,h-.22,h,m,T);CHIEM.append((x,y,.7))
    if ten: dai_cong(ten,'bia',x,y,0,h,.4)
def den_da(x,y,h=1.8,ten=None,z=0):
    T=dat_vat(x,y,0,z);hop(-.3,.3,-.3,.3,0,.2,'chu',T);hop(-.11,.11,-.11,.11,.2,h-.75,'chu',T);hop(-.27,.27,-.27,.27,h-.75,h-.65,'chu',T);hop(-.19,.19,-.19,.19,h-.65,h-.3,'ngoc',T);non(T@V3(0,0,h-.15),.42*TY,.3*TY,6,'chu');CHIEM.append((x,y,.6));GOC['den'].append([x,y,.3])
    if ten: dai_cong(ten,'đèn đá',x,y,0,h,.5)
def long_den_ngoc(T,x,y,z,ten=None):   # đèn lồng ngọc cao 1,2 m kể cả móc và chóp, bằng đèn lồng ở làng
    hop(x-.24,x+.24,y-.24,y+.24,z+.22,z+.9,'ngoc',T);hop(x-.29,x+.29,y-.29,y+.29,z+.14,z+.24,'dong',T);hop(x-.29,x+.29,y-.29,y+.29,z+.88,z+1.0,'dong',T);thanh((x,y,z),(x,y,z+1.25),.05,'dong',T,6)
    q=PX(T@V3(x,y,z+.56));DENX.append([round(q[0]/.3),round(q[1]/.3)])
    if ten: that(ten,'đèn lồng',T@V3(x,y,z),T@V3(x,y,z+1.25))
def cot_den(x,y,ten=None):
    COTD.append((x,y));g=G(x,y);T=dat_vat(x,y,ty=1);thanh(g,g+V3(0,0,3.65),.1,'go');thanh(g,g+V3(0,0,.8),.17,'go');thanh(g,g+V3(0,0,.12),.3,'chu',n=12);thanh(g+V3(-.75,0,3.3),g+V3(.85,0,3.3),.07,'go');long_den_ngoc(T,.62,0,2.05,ten and ten+'/đèn lồng');GOC['den'].append([x,y,.3]);CHIEM.append((x,y,2.6))
    if ten: dai_cong(ten,'cột đèn',x,y,0,3.65,ty=1)
def nguoi_tuong(x,y,yaw=0,h=1.9,m='gom',ten=None,the=''):   # tượng binh, tượng quan: thân, vai, đầu, búi tóc. the: nghieng, nga, vo
    T=dat_vat(x,y,yaw,ty=.84);s=h/1.9
    if the=='nghieng': T=T@Matrix.Rotation(rt.choice((-1,1))*rt.uniform(.17,.38),4,'Y')@Matrix.Rotation(rt.uniform(-.15,.2),4,'X')
    if the=='nga': T=T@Matrix.Translation((0,0,.3))@Matrix.Rotation(rt.choice((-1,1))*1.5,4,'Y')
    hop(-.34*s,.34*s,-.26*s,.26*s,0,.1,m,T);cao=1.02 if the=='vo' else 1.45;thanh((0,0,.1),(0,0,cao*s),.24*s,m,T)
    if the=='vo':   # gãy ngang hông, nửa trên nằm cạnh
        elip(T@V3(0,0,cao),.25,.25,.1,m,.25);U=dat_vat(x+rt.choice((-1,1))*.62*PM,y+5,rt.uniform(0,360))@Matrix.Translation((-.3,0,.18));hop(0,.5,-.3,.3,-.16,.16,m,U);mesh('dau',[(.66+p.x*.17,p.y*.16,p.z*.16) for p in ICO[2][0]],ICO[2][1],m,U);return
    hop(-.34*s,.34*s,-.16*s,.16*s,1.0*s,1.5*s,m,T);mesh('dau',[(p.x*.16*s,p.y*.17*s,(1.62+p.z*.19)*s) for p in ICO[2][0]],ICO[2][1],m,T);thanh((0,0,1.76*s),(0,0,h),.07*s,m,T);hop(-.27*s,.27*s,-.3*s,-.12*s,1.0*s,1.2*s,m,T)
    if ten: dai_cong(ten,'tượng người',x,y,0,h,.3,ty=.84)
rt=random.Random(5)
def doi_hinh(x,y,cot,hang,ten,yaw=0,dx=1.24,dy=2.3):   # đội tượng binh cũ nát: xê lệch, xoay vài độ, chừng 18% nghiêng, đổ hoặc vỡ
    d=-4 if ten in('tượng binh nam','tượng binh mép nam') else 0   # tượng đầu hai đội này bị cây rừng che, lấy tượng sau làm mốc đo
    for j in range(hang):
        for i in range(cot):
            u,v=(i-(cot-1)/2)*dx+(j%2-.5)*.45+rt.uniform(-.2,.2),(j-(hang-1)/2)*dy+rt.uniform(-.55,.55);X_,Y_=x+u*PM,y-v*PM*SI;r=rt.random();the='nghieng' if r<.08 else 'nga' if r<.13 else 'vo' if r<.18 else ''
            if rt.random()<.06 or not rong(X_,Y_,.9 if the in('nga','vo') else .35,1.9): continue
            nguoi_tuong(X_,Y_,yaw+rt.uniform(-13,13),ten=ten if not d and not the else None,the=the);d+=not the
    CHIEM.append((x,y,max(cot*dx,hang*dy)/2+.3))
def vac(x,y,h=1.35,ten=None):
    g=G(x,y);V3=lambda a,b,c=0:Vector((a,b,c))*TY
    for i in range(3): a=i*2.1+.5;thanh(g+V3(.38*math.cos(a),.38*math.sin(a),0),g+V3(.34*math.cos(a),.34*math.sin(a),h*.5),.08,'dong',n=6)
    v=[];n=16
    for z,r in((.32,.32),(.5,.6),(.78,.66),(.92,.56),(1,.66),(1,.54),(.85,.48)): v+=[g+V3(r*math.cos(i*math.tau/n),r*math.sin(i*math.tau/n),h*z) for i in range(n)]
    mesh('v',v,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(6) for i in range(n)]+[tuple(range(6*n,7*n))],'dong')
    for s in(-1,1): thanh(g+V3(s*.58,0,h*.95),g+V3(s*.58,0,h*1.0+.15),.06,'dong',n=6)
    CHIEM.append((x,y,1))
    if ten: dai_cong(ten,'vạc',x,y,0,h,1.1)
def nam(x,y,h=.9,ten=None):
    h*=TY;g=G(x,y);thanh(g,g+V3(.05,0,h*.75),h*.1,'nam',n=7);elip(g+V3(.05,0,h*.78),h*.5,h*.5,h*.22,'nam',.04)
    if ten: dai_cong(ten,'nấm',x,y,0,h,h*.5,ty=1)
bia=ta(bia,'blank stele','one weathered upright stone stele, completely blank face, chipped edges, a little moss')
den_da=ta(den_da,'stone lantern','small old stone lantern, pale jade light')
vac=ta(vac,'bronze cauldron','old green-patina bronze ding cauldron')
doi_hinh=ta(doi_hinh,'clay soldiers','ranks of weathered brown clay soldier statues, upright, each exactly the size of its block. NEVER repeat one figure: mix clearly different men, e.g. a helmeted officer with a broad beard, a bareheaded youth with a topknot, an old man in a soft cap, a scarfed man in scale armour, one with a hand on a sword hilt, one with both arms broken off, one headless, one holding a small round shield, one with a cloak; different heights of shoulder, head turns, cracks, moss, missing pieces; some leaning or fallen where the block leans; dignified, never cute, never identical neighbours')
def cong_da(ten,x,y,yaw):   # lòng rộng 2,3 m, cao 2,5 m; cả cổng 2,5 lần người
    T=dat_vat(x,y,yaw,ty=1);d,a0,a1,t_=.42,1.15,1.95,2.98
    for s in(-1,1): hop(min(s*a0,s*a1),max(s*a0,s*a1),-d,d,0,t_,'da',T);hop(min(s*(a0-.06),s*(a1+.1)),max(s*(a0-.06),s*(a1+.1)),-d-.1,d+.1,0,.34,'da',T)
    N=12;c=[(-a0+2*a0*i/N,1.6+.92*math.sin(math.pi*i/N)) for i in range(N+1)]
    for s in(-d,d): mesh('c',[q for a,z in c for q in((a,s,z),(a,s,t_))],[(2*i,2*i+1,2*i+3,2*i+2) for i in range(N)],'da',T)
    mesh('c',[q for a,z in c for q in((a,-d,z),(a,d,z))],[(2*i,2*i+1,2*i+3,2*i+2) for i in range(N)],'da2',T);hop(-a1,a1,-d,d,t_-.06,t_+.05,'da',T)
    zt=mai_ngoi(T,a1,d,t_,.42,.34);h=zt(0)+.55;w=a1+.34;that(ten,'cổng',T@V3(0,-d-.1,0),T@V3(0,0,h+.17),ngang=2*w+.3);that(ten+'/lòng','cổng lòng',T@V3(0,-d,0),T@V3(0,-d,2.52),ngang=2*a0);CHIEM.append((x,y,2.3))
    CHE.append(dict(ten=ten,hinh=[bao([PX(T@V3(s*a,b,z)) for a in(a0,a1+.1) for b in(-d,d) for z in(0,t_)]) for s in(-1,1)]+[bao([PX(T@V3(a,b,z)) for a in(-w,w) for b in(-d-.34,d+.34) for z in(2.6,3.1)]+[PX(T@V3(a,0,h)) for a in(-w,w)])],chan=[PX(T@V3(-a1,-d,0)),PX(T@V3(a1,-d,0))]))
def tuong_da(a,b,h=1.5,che=True):
    M_=tuong_rao;M_(a,b,h)
    if che: CHE.append(dict(ten='tường',hinh=[bao([PX(G(*p,z)) for p in(a,b) for z in(0,h+.6)])],chan=[list(a),list(b)]))
def cau_da(ten,a,b,cao,nhip,rong_=2.15):   # cầu vòm đá, a b là hai đầu theo px khung
    a,b=G(*a),G(*b);t=b-a;L=t.length;T=Matrix.Translation(a)@Matrix.Rotation(math.atan2(t.y,t.x),4,'Z');N=12*nhip;w=rong_;zc=lambda u:.1+cao*math.sin(math.pi*u)
    mesh('c',[(L*i/N,s*w,zc(i/N)) for i in range(N+1) for s in(-1,1)],[(2*i,2*i+2,2*i+3,2*i+1) for i in range(N)],'mat_cau',T)
    for a_,b_ in((0,-.6),(L,L+.6)): mesh('c',[(a_,s*w,.1) for s in(-1,1)]+[(b_,s*w,.055) for s in(-1,1)],[(0,1,3,2) if b_<0 else (0,2,3,1)],'duong',T)   # bản dẫn: không để hở mép mặt cầu với đường
    def duoi(u):
        q=(u-.12)/.76*nhip
        if not 0<=q<=nhip: return -.2
        q=(q%1-.08)/.84;return -.2 if not 0<=q<=1 else -.2+(zc(u)-.25)*math.sin(math.pi*q)**.6
    K=N*3
    for s in(-1,1):
        v=[]
        for i in range(K+1): u=i/K;v+=[(L*u,s*w,zc(u)+.04),(L*u,s*w,duoi(u))]
        mesh('c',v,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(K)],'da2',T);n=round(L/1.5);tr=[]
        for i in range(n+1):
            u=i/n;e=.14 if i not in(0,n) else .2;hop(L*u-e,L*u+e,s*w-e,s*w+e,zc(u)-.1,zc(u)+(1.38 if e>.15 else .98),'chu',T);tr.append(u)
        for i in range(n):
            u,u2=i/n,(i+1)/n
            for z0,z1,d in((.52,.66,.1),(.08,.4,.05)): mesh('lc',[(L*p,s*w+e,zc(p)+z) for z in(z0,z1) for e in(-d,d) for p in(u,u2)],[(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3)],'chu',T)
        tren=[PX(T@V3(L*u,s*w,zc(u)+.8)) for u in tr];ch=[PX(T@V3(L*u,s*w,zc(u))) for u in tr]
        CHE.append(dict(ten=ten+' lan can',hinh=[[tren[i],tren[i+1],ch[i+1],ch[i]] for i in range(n)]+[bao([PX(T@V3(L*u+p*(.2 if i in(0,n) else .14),s*w,zc(u)+z)) for p in(-1,1) for z in(0,1.5 if i in(0,n) else 1.1)]) for i,u in enumerate(tr)],chan=ch))
    that(ten+'/lan can','lan can',T@V3(L/2,-w,zc(.5)),T@V3(L/2,-w,zc(.5)+.66));n=round(L/1.5);u=(n//2)/n;that(ten+'/trụ','trụ cầu',T@V3(L*u,-w,zc(u)),T@V3(L*u,-w,zc(u)+.98));MAU.append(('mặt cầu',None,2*w*PM))
    for u in(0,1):
        for s in(-1,1): q=T@V3(L*u,s*(w+1.15),0);p=PX(q);den_da(p[0],p[1],1.8,ten+'/đèn' if (u,s)==(0,-1) else None)
def can_cau(ten,x,y,s=1):   # cần cẩu gỗ 6,5 m
    g=G(x,y);V3=lambda a,b,c=0:Vector((a,b,c))*TY
    for a in(-1,1):
        for b in(-1,1): thanh(g+V3(a*1.1,b*.9,0),g+V3(a*.25,b*.2,3.7),.12,'go')
    for z,r in((1.1,.85),(2.3,.55)):
        for b in(-1,1): thanh(g+V3(-r,b*r*.8,z),g+V3(r,b*r*.8,z),.07,'go');thanh(g+V3(b*r,-r*.8,z),g+V3(b*r,r*.8,z),.07,'go')
    thanh(g+V3(-s*1.6,0,3.1),g+V3(s*3.3,0,6.4),.14,'go');hop(-.3,.3,-.3,.3,3.55,3.8,'go',dat_vat(x,y));e=g+V3(s*3.2,0,6.35);thanh(e,e-V3(0,0,4.4),.03,'luon',n=5);da_vo(Matrix.Translation(g+V3(s*3.2,0,0))@Matrix.Scale(TY,4),-.45,.45,-.35,.35,1.2,1.95);that(ten,'cần cẩu',g+V3(0,-.9,0),g+V3(s*3.2,0,6.45));CHIEM.append((x,y,1.6));CHIEM.append((x+s*2.4*PM,y,.7))
def khoi_da_(x,y,n=5,r=1.5):   # đống đá mỏ: tảng vỡ cạnh, to nhỏ lẫn nhau, có vụn quanh chân
    for _ in range(n+2):
        a,b=x+rd.uniform(-r,r)*PM,y+rd.uniform(-r,r)*.7*PM*SI;T=dat_vat(a,b,rd.uniform(-50,50));u=rd.uniform(.35,.8);k_=rd.uniform(.4,.85);da_vo(T,-u,u,-.45,.45,0,k_,rd.choice(('da','da2')))
        if rd.random()<.25: da_vo(T,-u*.7,u*.6,-.34,.34,k_*.9,k_*.9+.5)
    for _ in range(5): da(x+rd.uniform(-r,r)*1.25*PM,y+rd.uniform(-r,r)*.9*PM*SI,rd.uniform(.12,.28))
    CHIEM.append((x,y,r+.5))
def bac_da_(p,cao=1.5):   # vách mỏ đá: tảng vỡ so le ba tầng, không thành bậc đều
    q=muot(p,6)
    for (a,b),(c,d) in zip(q,q[1:]):
        for t in(.0,.34,.67):
            x,y=a+(c-a)*t,b+(d-b)*t
            for k,(u,h) in enumerate(((-9,cao*1.35),(0,cao*.85),(8,cao*.42))):
                X_,Y_=x+rs.uniform(-9,9),y+u+rs.uniform(-3.5,3.5)
                if rs.random()<(.12,.16,.3)[k] or not rong(X_,Y_,.8,h): continue
                w=rs.uniform(.45,1.25);da_vo(dat_vat(X_,Y_,rs.uniform(-26,26)),-w,w,-.75,.75,-.1,h*rs.uniform(.6,1.15),'da2' if rs.random()<.45 else 'da',.3)
            if rs.random()<.45 and rong(x,y+17,.4,.5): da(x+rs.uniform(-10,10),y+17+rs.uniform(-3,5),rs.uniform(.15,.5))
khoi_da=ta(khong_che(khoi_da_),'rough quarry rubble','pile of irregular broken natural rock, cracked uneven faces, never square blocks')
bac_da=ta(khong_che(bac_da_),'broken quarry face','low old quarry cliff of irregular fractured rock slabs, uneven broken steps, rubble at the foot, never cut blocks')
def go_mo(x,y,r=1.7,h=1.1,tb=True):
    r*=.8;h*=.8;elip(G(x,y),r,r*.85,h,'mo_dat',.05,2);CHIEM.append((x,y,r+.2))
    if tb: bia(x,y+r*.95*PM*SI,1.1)
# ---------- nền, vùng, sông, đường
phang([(-400,-600),(W+400,-600),(W+400,H+700),(-400,H+700)],'rung',-.03)
phang(VUNG['doc'],'co',0);phang(VUNG['chien'],'co_vang',.004);phang(VUNG['dong'],'reu',.008);phang(VUNG['mo'],'dat_nau',.012)
dai(SONG,10.2,'da2',.018);dai(SONG,8.8,'nuoc',.05)
for p,w in DUONG: dai(p,w,'duong',.022)
phang(VUNG['phu'],'san_phu',.016)
dai([(1920,905),(1920,390)],3,'duong',.035)
def bai(x,y,m,rx=142,ry=98,z=.041):
    pt=[rd.uniform(-.5,.5) for _ in range(9)];CAO[0]+=1;z+=CAO[0]*.0001;phang([(x+rx*k*math.cos(a),y+ry*k*math.sin(a)) for a in(i*math.tau/56 for i in range(56)) for k in(1+.045*sum(p*math.sin((j+2)*a+p*9) for j,p in enumerate(pt)),)],m,z)
for x,y,r,c in BAI:
    if c==2271:   # bãi trong sân phủ: không vẽ viền, chỉ vài mảng gạch mòn
        for _ in range(9): a,k=rd.uniform(0,6.28),rd.random()**.5;bai(x+110*k*math.cos(a),y+72*k*math.sin(a),'san_bai',rd.uniform(16,34),rd.uniform(8,16),.0168)
    elif r>200: bai(x,y,rx=130 if c==2269 else 140,m={2269:'bai_doc',2270:'bai_mo',2271:'san_bai',2272:'dat'}[c])
    else: bai(x,y,'duong',46,34)
for _ in range(24):   # mảng rêu giữa gạch sân phủ
    x,y=rd.uniform(1465,2375),rd.uniform(330,890)
    if rong(x,y,1): bai(x,y,'reu',rd.uniform(14,38),rd.uniform(7,18),.0172)
# ---------- ba cổng đá, ba cầu
cong_da('cổng Bến Trúc',170,1492,48);cong_da('cổng Tam Hiệp',1366,122,0);cong_da('cổng Thần Nữ',2414,988,-48)
cau_da('cầu bắc',(814,385),(1056,385),1.1,1);cau_da('cầu giữa',(830,1050),(1076,1050),1.2,1);cau_da('cầu nam',(1330,1712),(1642,1606),1.7,3,2.4)
# ---------- phủ phán quan
for a,b in(((1440,232),(1772,232)),((2068,232),(2400,232)),((1440,912),(1440,232)),((2400,232),(2400,912)),((1440,912),(1864,912)),((1976,912),(2400,912))): tuong_da(a,b)
for x_,n_ in((1600,'tường phủ'),(2100,'tường phủ đông'),(1800,'tường phủ tây')): that(n_,'tường rào',G(x_,912),G(x_,912,2.1),.3)
phang([(1770,240),(2070,240),(2070,332),(1770,332)],'da',.85,.85);phang([(1776,243),(2064,243),(2064,328),(1776,328)],'san_bai',.79)
for i in range(5): hop(-1.9,1.9,-.33*(i+1),-.33*i,0,.72-.145*i,'da',Matrix.Translation(G(1920,332)))
for s in(-1,1): hop(min(s*1.9,s*2.25),max(s*1.9,s*2.25),-1.75,.2,0,.95,'da',Matrix.Translation(G(1920,332)))
ZD=.85+.75*(.3+3.5+.95)
nha('chính điện',1920,280,14.4,7,0,3.5,1.7,.3,.85,ty=.75,cua_cao=2.4);nha('tầng trên chính điện',1920,277,10.5,4.6,0,1.1,2,0,ZD,cua=0,ghi=False,ty=.75);THAT.pop('tầng trên chính điện/mặt tiền');THAT['chính điện']['y0']=PX(G(1920,277,ZD+.75*(1.1+2+.8)))[1]
for s in(-1,1): den_da(1920+s*128,322,1.8,z=.85);long_den_ngoc(dat_vat(1920+s*42,280+32,ty=1),0,0,.85+1.4)
CHIEM+=[(1920,290,8),(1790,290,3),(2050,290,3)]
for n,x,y,l in(('miếu tây',1535,700,5),('miếu đông',2305,700,5),('nhà phụ tây',1610,296,5.4),('nhà phụ đông',2230,296,5.4)): nha(n,x,y,l,3.6,0,3.75,1.5,.35,ty=.75,cua_cao=2.4);CHIEM.append((x,y,2.6))
def cong_phu(x,y):   # cổng phủ đi lọt: lòng cao 2,34 m, rộng 2,5 m, hai cánh cửa mở
    T=dat_vat(x,y,ty=1);l,d,o,h,a0=2.85,1.05,.35,2.8,1.25
    for s in(-1,1):
        hop(min(s*(a0+.1),s*l),max(s*(a0+.1),s*l),-d,d,0,h-.1,'tuong',T);hop(min(s*a0,s*(l+.15)),max(s*a0,s*(l+.15)),-d-.16,d+.16,0,.36,'da',T)
        for a in(a0+.1,l):
            for b in(-d,d): thanh((s*a,b,0),(s*a,b,h-.15),.13,'go',T)
        hop(s*a0-.04,s*a0+.04,-d-.95,-d+.05,.05,2.2,'cua',T);long_den_ngoc(T,s*2.06,-d-.34,1.0,'cổng phủ/đèn lồng' if s<0 else None)
    for b in(-d,d): hop(-l,l,b-.1,b+.1,2.36,h-.15,'go',T)
    zt=mai_ngoi(T,l,d,h,.52,o)
    w=l+o+.15;that('cổng phủ','cổng phủ',T@V3(0,-d-.16,0),T@V3(0,0,zt(0)+.72),ngang=2*w);that('cổng phủ/lòng cửa','cổng lòng',T@V3(0,-d,0),T@V3(0,-d,2.34));CHIEM.append((x,y,3.6));e=l+o
    CHE.append(dict(ten='cổng phủ',hinh=[bao([PX(T@V3(a*e,b*(d+o),zt(d+o))) for a in(-1,1) for b in(-1,1)]+[PX(T@V3(a*(e+.15),0,zt(0)+.5)) for a in(-1,1)])]+[bao([PX(T@V3(s*a,b,z)) for a in(a0,l) for b in(-d,d) for z in(0,h)]) for s in(-1,1)],chan=[PX(T@V3(-l,-d,0)),PX(T@V3(l,-d,0))]))
cong_phu(1920,912)
for i,y in enumerate(range(412,630,31)):   # hàng tượng quan hai bên thần đạo
    for s in(-1,1): nguoi_tuong(1920+s*52,y,0,1.9,'da','tượng quan' if (i,s)==(0,-1) else None)
for s in(-1,1): vac(1920+s*100,392,1.5,'vạc sân phủ' if s<0 else None);den_da(1920+s*90,640,1.8,'đèn đá sân phủ' if s<0 else None);den_da(1920+s*105,862)
for i,y in enumerate((300,360,420,600,800,850)):
    for s,x in((-1,1478),(1,2362)): bia(x,y,(2.3,1.9,2.5,2.1,2.4,2.0)[i],ten='bia sân phủ' if (i,s)==(2,-1) else None);bia(x+s*-26,y+17,(1.9,2.2)[i%2]) if i in(1,2,3,5) else None
for i,x in enumerate((1560,1625,1690,1755,2085,2150,2215,2280)): bia(x,872-(i%2)*22,(2.2,1.9)[i%2]);
for i,x in enumerate((1478,1510,1700,1735,2105,2140,2330,2362)): bia(x,382-(i%2)*12,(2.4,2.0)[i%2])
for x,y in((1478,480),(1478,545),(2362,480),(2362,545),(1785,372),(2055,372),(1650,690),(2190,690),(1700,800),(2140,800)): den_da(x,y)
for x,Y_ in((1480,268),(2360,268),(1610,812),(2230,812),(1476,612),(2364,612),(1822,566),(2018,566),(1790,440),(2050,440)):   # bồn cây góc sân
    for y in(Y_,): [phang(q_,'da',.13,.2) for q_ in([(x-26,y-16),(x+26,y-16),(x+26,y-12),(x-26,y-12)],[(x-26,y+12),(x+26,y+12),(x+26,y+16),(x-26,y+16)],[(x-26,y-12),(x-21,y-12),(x-21,y+12),(x-26,y+12)],[(x+21,y-12),(x+26,y-12),(x+26,y+12),(x+21,y+12)])];phang([(x-21,y-12),(x+21,y-12),(x+21,y+12),(x-21,y+12)],'reu',.045);MO_TA.append(['tree bed',round((x-26)/.3),round((y-22)/.3),round((x+26)/.3),round((y+17)/.3),'low square bed with a narrow grey stone edge, filled with dark bare soil, dead leaves and a little moss; no tree is drawn'])
    THONG(x,y,3.6);CHIEM.append((x,y,1.7))
# ---------- bờ đông: bia đen, bia trắng, đường vào phủ
bia(1235,506,2.5,'den_bia',ten='bia đen');bia(1348,868,2.5,'trang_bia',ten='bia trắng')
for x,y in((1862,1010),(1978,1010),(1300,1095),(1140,1095),(2250,958),(1560,1010),(1700,1010),(2110,972)): cot_den(x,y,'cột đèn đường phủ' if x==1862 else None)
# ---------- thung lũng thuốc độc
for i,(x,y) in enumerate(((190+60,402),(820,650),(300,905),(770,255))): vac(x,y,1.4,'vạc thuốc '+str(i+1))
for x,y,r in((745,770,2.6),(335,700,2.1),(720,900,2),(260,780,1.6),(850,500,1.6)):
    bai(x,y,'da2',r*PM*1.12,r*PM*SI*1.15,.03);bai(x,y,'doc',r*PM,r*PM*SI,.06);CHIEM.append((x,y,r+.3))
    for i in range(int(r*5)): a=i*math.tau/int(r*5);da(x+math.cos(a)*r*1.1*PM,y+math.sin(a)*r*1.1*PM*SI,rd.uniform(.25,.45))
for x,y in((690,690),(800,840),(620,930),(840,720),(400,650),(200+60,640),(455,232)):   # luống thuốc có kè đá thấp
    if rong(x,y,1.6,.5):
        T=dat_vat(x,y,rd.uniform(-10,10));hop(-1.8,1.8,-.8,.8,0,.4,'da2',T);hop(-1.6,1.6,-.62,.62,.3,.43,'vuon',T);CHIEM.append((x,y,1.9))
        for i in range(7): elip(T@V3(-1.35+i*.45,rd.uniform(-.3,.3),.55),.2,.2,.25,'la2')
m0=0
for _ in range(400):
    x,y=rd.uniform(225,930),rd.uniform(170,1080)
    if m0<15 and trong_da_giac(x,y,VUNG['doc']) and rong(x,y,1,1): nam(x,y,rd.uniform(.75,1),'nấm '+str(m0+1) if m0%4==0 else None);nam(x+15,y+6,.55);nam(x-13,y+8,.4);CHIEM.append((x,y,3.4));m0+=1;MO_TA.append(['pale mushrooms',round((x-22)/.3),round((y-24)/.3),round((x+22)/.3),round((y+14)/.3),'small cluster of pale grey-ivory wild mushrooms, slightly sickly, not glowing, never cute'])
g=G(868,1165)   # giếng trăng
bai(868,1165,'da',2.25*PM,2.25*PM*SI,.05);tron(868,1165,1.65,.12,'doc')
for i in range(20): a=i*math.tau/20;hop(-.29,.29,-.15,.15,0,.48,'chu',Matrix.Translation(g+V3(1.84*math.cos(a),1.84*math.sin(a)))@Matrix.Rotation(a+math.pi/2,4,'Z'))
CHIEM.append((868,1165,3));den_da(800,1122,1.8);bia(752,1128,1.9)
# ---------- chiến trường cổ
elip(G(1051,1985),5.7,5,3.2,'mo_dat',.03,2);CHIEM+=[(1051,1985,6.2),(968,1997,2.3),(1134,1997,2.3)]   # đại mộ: cố ý lớn
for a in range(-60,241,12):
    if 62<(a%360)<118 and False: pass
    t=math.radians(a);x,y=1051+6.25*PM*math.cos(t),1985+5.7*PM*SI*math.sin(t)
    if not(80-22<a<80+42): hop(-.85,.85,-.16,.16,0,.9,'chu',Matrix.Translation(G(x,y))@Matrix.Rotation(-math.atan2(5.7*math.cos(t),-6.25*math.sin(t)),4,'Z')@Matrix.Scale(.75,4))
bia(1051,2046,2.6,ten='bia đại mộ')
for s in(-1,1): den_da(1051+s*46,2062,1.8,'đèn đại mộ' if s<0 else None);[nguoi_tuong(1051+s*u,v,0,1.9,'da') for u,v in((72,2068),(72,2092),(72,2118),(100,2058))]
for x,y,c,h,n in((262,1352,7,3,'tượng binh trại tây'),(470,1120,9,2,'tượng binh bắc'),(1010,1500,8,3,'tượng binh giữa'),(365,1890,7,3,'tượng binh nam'),(760,1690,6,3,'tượng binh ngã ba'),(1230,1620,7,2,'tượng binh cầu nam'),(560,2040,8,2,'tượng binh mép nam'),(1330,1880,5,3,'tượng binh đông')): doi_hinh(x,y,c+1,h+1,n)
for x,y,r in((560,1310,1.7),(300,1590,1.9),(690,1620,1.6),(900,1470,2),(660,1740,1.8),(1180,1540,1.8),(360,1480+90,1.3),(740,1850,1.7),(1240,1990,2),(480,1850,1.5),(1160,1400,1.5),(290,1180,1.6)):
    if rong(x,y,r,1.1): ta(go_mo,'grave mound','low round EARTH burial mound covered with the same withered yellow grass, never a rock, with one small blank stele in front')(x,y,r,r*.62)
def giao(x,y):   # cụm giáo gãy cắm nghiêng
    for i in range(4): a=G(x+rd.uniform(-22,22),y+rd.uniform(-8,8));thanh(a,a+V3(rd.uniform(-.8,.8),rd.uniform(-.2,.2),rd.uniform(1.1,1.9)),.035,'go',n=5)
n_=0
for _ in range(600):
    x,y=rd.uniform(190,1460),rd.uniform(1130,2120)
    if n_<22 and trong_da_giac(x,y,VUNG['chien']) and rong(x,y,1.2,1.5): giao(x,y);CHIEM.append((x,y,1.6));n_+=1
# ---------- mỏ đá
can_cau('cần cẩu bắc',2105,1185,1);can_cau('cần cẩu nam',1940,1490,1)
g=G(2335,1262);N=20   # lò nung: cố ý lớn
pr=((0,2.45),(.5,2.5),(1.5,2.3),(2.4,1.8),(3.1,1.1),(3.5,.55),(5.2,.48));K_=Matrix.Translation(g)@Matrix.Scale(.75,4);mesh('lo',[.75*V3(r*math.cos(i*math.tau/N),r*math.sin(i*math.tau/N),z)+g for z,r in pr for i in range(N)],[(j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i) for j in range(len(pr)-1) for i in range(N)]+[tuple(range(6*N,7*N))],'gach')
hop(-.85,.85,-2.75,-1.6,0,1.75,'da2',K_);hop(-.5,.5,-2.8,-2.7,.15,1.25,'lua',K_);that('lò nung','lò nung',g-V3(0,1.9,0),g+V3(0,0,3.9));CHIEM.append((2335,1262,2.5))
T=dat_vat(2205,1888,20,ty=1);s=.9   # tượng đá khổng lồ nằm ngửa, áo thụng liền thân, tay áo khoanh trước ngực, dài ~17 m; cố ý lớn
def than(L,m='da',n=20):   # thân đẽo theo lát cắt: (x dọc thân, tâm y, nửa rộng, đáy, đỉnh)
    v=[]
    for x,y,b,z0,z1 in L:
        for i in range(n): c,q=math.cos(i*math.tau/n),math.sin(i*math.tau/n);v.append((x*s,(y+b*math.copysign(abs(c)**.7,c))*s,((z0+z1)/2+(z1-z0)/2*math.copysign(abs(q)**.7,q))*s))
    mesh('t',v,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(L)-1) for i in range(n)]+[tuple(range(n)),tuple(range(len(v)-n,len(v)))],m,T)
hop(3.7*s,7.4*s,-1.5*s,1.5*s,-.1,.5*s,'da2',T)   # bệ gối đầu
than([(-7.2,0,1.5,0,1.0),(-6.9,0,1.75,0,1.35),(-5,0,1.5,0,1.35),(-2.5,0,1.5,0,1.55),(-.5,0,1.65,0,1.8),(1.2,0,1.95,0,2.0),(2.6,0,2.1,0,1.95),(3.3,0,1.7,.1,1.7),(3.7,0,.75,.5,1.5),(4.2,0,.68,.6,1.5)])
than([(4.0,0,.55,.7,1.6),(4.25,0,.85,.5,2.0),(4.8,0,1.02,.45,2.2),(5.5,0,1.06,.45,2.25),(6.1,0,.98,.5,2.2),(6.5,0,.8,.6,2.0),(6.8,0,.66,.7,1.85),(7.05,0,.46,.9,1.65)])
than([(4.75,0,.13,1.9,2.55),(5.05,0,.17,1.9,2.6),(5.55,0,.09,1.9,2.35),(5.75,0,.05,1.9,2.25)],n=8)   # mũi
for y_ in(-1,1):
    than([(5.42,y_*.42,.3,2.05,2.3),(5.55,y_*.42,.3,2.05,2.3)],n=8);than([(4.5,y_*1.05,.1,.9,1.5),(5.5,y_*1.1,.13,.8,1.75)],n=8)   # mắt nhắm, tai dài
    than([(3.0,y_*1.95,.3,.2,1.5),(1.2,y_*2.15,.45,0,1.75),(.3,y_*1.9,.5,.1,1.9)],n=12)
than([(4.42,0,.3,1.95,2.16),(4.5,0,.3,1.95,2.2)],n=8);than([(-.35,0,1.95,.6,2.2),(.1,0,2.05,.5,2.45),(.7,0,1.95,.6,2.35)])   # miệng, tay áo khoanh
for x_ in(-5.6,-4.2,-2.8,-1.5): than([(x_,0,1.55,0,1.62),(x_+.18,0,1.57,0,1.68),(x_+.36,0,1.55,0,1.62)])   # nếp áo
that('tượng nằm','tượng nằm',T@V3(5.5*s,-1.7*s,0),T@V3(5.5*s,0,3.3*s));CHIEM+=[(2205+u*13.2,1888-u*2.7,2.3) for u in(-8,-5,-2,1,4,7,9)]
bac_da([(1970,1112),(2090,1096),(2230,1090),(2390,1084)],1.6);bac_da([(2115,1425),(2190,1450),(2265,1440)],1.3);bac_da([(1560,1390),(1640,1420),(1740,1400)],1.2);bac_da([(2290,1640),(2340,1660),(2390,1640)],1.7);bac_da([(1150,1150),(1260,1135),(1330,1150)],1.3)
for x,y,n in((1640,1180,6),(1690,1300,5),(1840,1350,4),(2110,1340,5),(1800,1690,7),(1890,1760,6),(1950,1660-90,4),(2230,1740,6),(1750,1900,7),(1960,2040,5),(2060,2000,5),(1710,1500,5),(1600,1480,4),(2200,1530,5),(1830,1850,5),(1290,1330,4),(2150,1560,3)):
    if rong(x,y,1.5,1.2): khoi_da(x,y,n)
for x,y in((1770,1770),(1720,1240),(2210,1380)):   # xe kéo đá
    if rong(x,y,1.2,1): T=dat_vat(x,y,20);hop(-1,1,-.5,.5,.5,.62,'go',T);[thanh((a,b,.42),(a,b*1.1,.42),.42,'go',T,12) for a in(-.5,.5) for b in(-.6,.6)];thanh((1,.3,.55),(2,.3,.3),.04,'go',T);thanh((1,-.3,.55),(2,-.3,.3),.04,'go',T);da_vo(T,-.55,.45,-.38,.38,.6,1.15);CHIEM.append((x,y,1.7))
bx,by=1870,1962;ban_=G(bx,by);hop(-1,1,-.38,.38,.68,.85,'da',dat_vat(bx,by));[hop(a-.16,a+.16,-.3,.3,0,.7,'da',dat_vat(bx,by)) for a in(-.7,.7)];that('bàn phán quan','bàn đá',ban_,ban_+V3(0,0,.64),.57);CHIEM.append((bx,by,1.3))
den_da(1822,1972,1.8,'đèn bàn phán quan');den_da(1918,1972,1.8);bia(1800,2010,2.3);bia(1942,2012,2.3);THONG(1790,1955,4.4);CHIEM.append((1790,1955,1))
# ---------- bờ sông, đá ven đường
def ke_bo(x,y,r):   # bờ đá: chỗ dày chỗ thưa, tảng lớn kèm đá con
    w=.5+.5*math.sin(x*.021+y*.013)
    if rs.random()<.28*(1-w): [da(x+rs.uniform(-16,16),y+rs.uniform(-6,6),rs.uniform(.18,.34)) for _ in range(4)];return
    R_=r*(.65+.75*w*rs.random()+.15);da(x,y,R_)
    for _ in range(rs.randint(1,3)): da(x+rs.uniform(-1,1)*R_*24,y+rs.uniform(-.2,1)*R_*10,rs.uniform(.2,.5)*R_)
c=[G(*q) for q in muot(SONG,8)]
for i in range(1,len(c)-1):
    t=(c[i+1]-c[i-1]).normalized();n=Vector((-t.y,t.x,0))
    for s_ in(-1,1):
        q=c[i]+n*s_*(5+rd.random()*.8);p=PX(q)
        if min(xa(p[0],p[1],k) for k,_ in SD)>2.9 and min(xa(p[0],p[1],k) for k,_ in CAU)>3.9 and all(math.hypot((p[0]-a)/PM,(p[1]-b)/PM/SI)>e+.6 for a,b,e in CHIEM): ke_bo(p[0],p[1],rd.uniform(.55,1.2))
# ---------- cây rời, lau, cờ, bụi (vật lay)
def rai(n,f,vung,r,h,cach,x0=(200,2390),y0=(120,2190),song=5.4):
    k=0
    for _ in range(9000):
        if k>=n: break
        x,y=rd.uniform(*x0),rd.uniform(*y0)
        if trong_da_giac(x,y,VUNG[vung]) and rong(x,y,r,h,song) and (h<4 or thoang(x,y,h)): f(x,y);CHIEM.append((x,y,cach));k+=1
DOI=[(1688.7,1652.7,1712,1664),(1192.5,1684.2,1232,1702),(1359.3,1362,1385,1350),(1563,1405.8,1480,1446),(2249.2,1964.6,2238.1,1994.9),(987.2,2074.9,905.9,2058.1),(2118.5,910.4,2058,930)]
doi_cho=lambda x,y:next(((c,d) for a,b,c,d in DOI if math.hypot(x-a,y-b)<9),(x,y))
COR=lambda x,y:co(*doi_cho(x,y),rd.uniform(2.9,3.3))
rai(14,COR,'chien',.4,3.2,3.5);rai(3,COR,'mo',.4,3.2,8)
CHIEM+=[(x,y,3.5) for x,y in((814,385),(1056,385),(830,1050),(1076,1050),(1330,1712),(1400,1690),(1642,1606),(1570,1640))]
for n,v,cach in((15,'dong',2.6),(13,'doc',3.2),(11,'chien',5),(13,'mo',4.2)): rai(n,lambda x,y:THONG(*doi_cho(x,y),rd.uniform(3.1,4.8)),v,.7,3.8,cach)
for n,v in((11,'chien'),(5,'doc'),(7,'mo')): rai(n,lambda x,y:kho(*doi_cho(x,y),rd.uniform(3.2,4.4),mau='kho'),v,.6,3.5,4.5)
def B_(x,y): h=rd.uniform(.85,1.45);bui(x,y,h,mau='bui',lay=False);MAU.append(('bụi',h*1.06*PM*math.cos(E),None))
MAU.append(('hàng ngói',None,2*NGOI*PM))
# ---------- lấp chỗ trống bằng vật thật đúng cỡ, dính nền
CHIEM+=[(1440,y,1.3) for y in range(240,915,20)]+[(x,912,1.3) for x in range(1440,2401,20) if abs(x-1920)>60]
def nen_nha(x,y,yaw):   # nền nhà đổ: bệ đá, chân tường gãy, cột cụt, ngói vụn
    T=dat_vat(x,y,yaw,ty=1);da_vo(T,-2.1,2.1,-1.4,1.4,-.1,.22,'da2',.05);CHIEM.append((x,y,2.7))
    for i in range(6):
        u=-1.9+i*.76
        if rd.random()<.8: da_vo(T,u-.36,u+.36,1.12,1.36,.2,.2+rd.uniform(.3,1.15),'tuong',.2)
    for i in range(3):
        for s in(-1,1):
            if rd.random()<.7: v=-.9+i*.75;da_vo(T,s*1.9-.12,s*1.9+.12,v-.36,v+.36,.2,.2+rd.uniform(.2,.85),'tuong',.2)
    for u in(-1.7,-.55,.6,1.7): thanh((u,-1.1,.2),(u+rd.uniform(-.06,.06),-1.1,.2+rd.choice((.25,.5,1.1,1.5))),.11,'go',T)
    for _ in range(16): u,v=rd.uniform(-1.6,1.6),rd.uniform(-.9,.9);da_vo(T,u-.16,u+.16,v-.1,v+.1,.2,.3,'ngoi',.15)
def tuong_do(x,y,yaw,n=5):   # đoạn tường thấp đổ dở
    T=dat_vat(x,y,yaw,ty=1);CHIEM.append((x,y,n*.42+.3))
    for i in range(n):
        u=(i-(n-1)/2)*.8;da_vo(T,u-.42,u+.42,-.2,.2,0,.35,'da',.06)
        if rd.random()<.85: da_vo(T,u-.4,u+.4,-.14,.14,.33,.4+rd.uniform(.15,1.05),'tuong',.22)
    for _ in range(4): da(x+rd.uniform(-n*.4,n*.4)*PM,y+rd.uniform(4,10),rd.uniform(.1,.24))
def thu_da(x,y,s=1):   # thú đá ngồi trên bệ, cao gần bằng người
    T=dat_vat(x,y,ty=.8);hop(-.55,.55,-.4,.4,0,.35,'chu',T)
    for c_,q in(((0,0,.78),(.42,.3,.42)),((s*.16,-.05,1.15),(.3,.27,.36)),((s*.3,-.1,1.5),(.27,.25,.25)),((s*.52,-.12,1.44),(.14,.16,.12))): mesh('th',[(c_[0]+p.x*q[0],c_[1]+p.y*q[1],c_[2]+p.z*q[2]) for p in ICO[2][0]],ICO[2][1],'da',T)
    for a in(-.1,.3): hop(s*a-.08,s*a+.08,-.36,-.18,.33,.95,'da',T)
    CHIEM.append((x,y,.7))
nen_nha=ta(nen_nha,'ruined house base','stone floor of a collapsed house, stumps of broken plaster wall, snapped timber posts, scattered dark tiles')
tuong_do=ta(tuong_do,'broken wall','short crumbling stretch of low grey plaster wall on a stone footing, lower than a person')
thu_da=ta(thu_da,'stone beast','seated weathered stone guardian beast on a low plinth, head turned, solemn')
for x,y in((1874,958),(1966,958),(1872,366),(1968,366),(1862,660),(1978,660)): thu_da(x,y,1 if x<1920 else -1)
for x,y,a,n in((1700,655,12,5),(2150,650,-14,5),(1500,790,35,4),(2345,775,-30,4),(1745,845,-8,4),(2105,850,10,4)): tuong_do(x,y,a,n)
for x,y in((1590,395),(2250,395),(1560,612),(2275,612),(1745,620),(2100,618),(1690,730),(2160,735)): bia(x,y,rd.uniform(1.6,2.3),yaw=rd.uniform(-12,12))
for v,n in(('doc',2),('chien',5),('mo',3),('dong',2)): rai(n,lambda x,y:nen_nha(x,y,rd.choice((-38,-20,0,18,40))),v,2.5,1.2,2.9)
for v,n in(('doc',4),('chien',7),('mo',5),('dong',5)): rai(n,lambda x,y:tuong_do(x,y,rd.choice((-40,-15,10,35)),rd.choice((4,5,6))),v,2.1,1,2.4)
for v,n in(('doc',6),('chien',14),('mo',8),('dong',10)): rai(n,lambda x,y:bia(x,y,rd.uniform(1.7,2.5),yaw=rd.uniform(-9,9)),v,.6,1.6,1.3)
for v,n in(('mo',10),): rai(n,lambda x,y:khoi_da(x,y,4,1.1),v,1.4,.8,1.7)
rai(34,B_,'dong',.7,1,1.5);rai(34,B_,'doc',.7,1,1.6);rai(22,B_,'chien',.7,1,2);rai(20,B_,'mo',.7,1,2.2)
k=0
for i in range(2,len(c)-3):   # lau mọc ngoài kè đá
    t=(c[i+1]-c[i-1]).normalized();n=Vector((-t.y,t.x,0))
    for s_ in(-1,1):
        p=PX(c[i]+n*s_*(6.3+rd.random()))
        if k<36 and rd.random()<.42 and rong(p[0],p[1],.6,1.7,5.6): lau(p[0],p[1],rd.uniform(2.0,2.9));CHIEM.append((p[0],p[1],1.4));k+=1
# ---------- đá nhỏ rải trong vùng, rừng và núi dính nền
for v,n in(('doc',50),('chien',60),('dong',50),('mo',66)): rai(n,lambda x,y:[da(x+rd.uniform(-16,16),y+rd.uniform(-6,6),rd.uniform(.3,.75)) for _ in range(3)],v,1,.8,2)
TRONG=lambda x,y:any(trong_da_giac(x,y,p) for p in VUNG.values())
y=-70
while y<H+190:
    x=-40+rd.uniform(0,30)
    while x<W+60:
        a,b=x+rd.uniform(-16,16),y+rd.uniform(-10,10);gan=min(a,b,W-a,H-b)
        if not TRONG(a,b) and not TRONG(a,b+14) and xa(a,b,SS)>6.2 and min(xa(a,b,p) for p,_ in SD)>2.6 and all(math.hypot((a-u)/PM,(b-v)/PM/SI)>k_+1 for u,v,k_ in CHIEM):
            mep=any(TRONG(a+u,b+v) for u,v in((60,0),(-60,0),(0,45),(0,-45),(0,-90)));h=rd.uniform(1.3,2.3) if mep else rd.uniform(2.3,4.8)
            if rong(a,b,1,h) and not che_vat(a,b,2.5,h+1.5):
                if rd.random()<(.3 if mep else .5): THONG(a,b,rd.uniform(3.4,5.2) if not any(TRONG(a,b-v) for v in(50,80)) else 3.1,lay=False)
                else: nui(a,b,rd.uniform(1,1.6) if mep else rd.uniform(1.5,2.5),h)
            elif rong(a,b,1,1): da(a,b,rd.uniform(.7,1.2))
        x+=rd.uniform(34,50)
    y+=24

import json as _j;open(OUT+"/mo-ta.json","w").write(_j.dumps(dict(vat=MO_TA,den=DENX)))
# lau rơi đúng chỗ rừng vẽ sẵn: nhìn như mọc trên ngọn thông, đỉnh đá nên bỏ
BO_LAU=[(1514.5,1994.8),(1610.8,2100.4),(1695.2,2187.8),(1728,2205.6),(1801.6,2261.3),(1833.6,2296.3)]
VAT_LAY[:]=[v for v in VAT_LAY if v['loai']!='lau' or all(math.hypot(v['x']-x,v['y']-y)>3 for x,y in BO_LAU)]
