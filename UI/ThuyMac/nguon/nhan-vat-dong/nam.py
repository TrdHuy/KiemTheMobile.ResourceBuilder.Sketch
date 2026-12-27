"""Chuyển động của nhân vật nam. Tọa độ theo px của tranh."""
from chung import *
toc=poly([(-60,-60),(400,-60),(400,40),(383,62),(376,95),(368,130),(362,165),(352,200),(358,236),(330,246),(290,252),(248,268),(236,272),(238,300),(222,350),(100,360),(-60,360)])
do=poly([(415,695),(447,695),(440,770),(424,860),(355,850),(336,822),(336,800),(372,760),(400,722)])*((r-g)>.10)
ngoc=np.maximum.reduce([do,((x-432)**2+(y-628)**2<31**2)*1.,((x-431)**2+(y-580)**2<13**2)*1.,((x-431)**2+(y-687)**2<14**2)*1.,((abs(x-431)<8)&(y>508)&(y<712))*1.])
ngoc=nd.binary_closing(ngoc>0,iterations=2); ngoc=nd.binary_dilation(ngoc,iterations=1).astype(np.float32); ngoc=np.minimum(nd.gaussian_filter(ngoc,.7)*1.1,1)
lngoc=P*ngoc[...,None]; than=va(P,nd.binary_dilation(ngoc>.02,iterations=2))
# nền sau tua ngọc: làm mịn vệt ngang, thêm vân vải, nối lại đường viền áo bị che
_lo=nd.binary_dilation(ngoc>.02,iterations=2)&(y>592); _t=nd.gaussian_filter(_lo.astype(np.float32),1.5)*nd.binary_dilation(_lo,iterations=2)
_min=nd.gaussian_filter(than,(7,3,0)); _van=np.where(_lo[...,None],0,P-nd.gaussian_filter(P,(6,6,0))); _van=np.clip(np.roll(_van,(0,-38),(0,1)),-.045,.045)
than=than*(1-_t[...,None])+(_min+_van*[1,1,1,0])*_t[...,None]
_vx=lambda v:400-(v-655)*.145
for _j in range(752,856):          # chép đoạn viền thấy được ở phía trên xuống theo đúng hướng viền
    _s=_j-95; _x=np.arange(-9,10); _m=(np.exp(-(_x/5.)**4)*ss((_j-752)/10)*ss((856-_j)/10))[:,None]
    _q=nd.map_coordinates(P[_s+U],[np.repeat(_x+_vx(_s)+L,4),np.tile(np.arange(4),19)],order=1).reshape(19,4); _i=np.round(_x+_vx(_j)+L).astype(int); _m=_m*_lo[_j+U,_i][:,None]; than[_j+U,_i]=than[_j+U,_i]*(1-_m)+_q*_m
than=than.astype(np.float32); than[...,:3]=np.clip(than[...,:3],0,than[...,3:])
_vai=(than[...,3]>.5)&(toc==0); _bay=(poly([(-330,-130),(300,-130),(330,165),(255,215),(190,262),(178,345),(-330,345)])>.5)
_dai=nd.binary_dilation(_bay&~_vai&(than[...,3]>.05),iterations=9)&~nd.binary_dilation(_vai,iterations=12)
GIAM=nd.gaussian_filter(lan([(_dai,1.),(_vai,0.)],(slice(0,U+470),slice(0,L+520))),3.5)*.67
# tua kiếm bay, chuôi và tay ghim: hệ số tăng dần trong khoảng trống giữa hai bên
_xe=np.interp(y,[535,560,600,626,645,670],[703,690,678,678,670,662]); _xt=np.interp(y,[535,560,600,650,720],[708,705,702,694,690]); TUA=(ss((x-_xe)/(_xt-_xe))*ss((790-y)/70)*(y>534)).astype(np.float32)
def truong(t):
    """Trường dịch chuyển tại pha t: (dx,dy) của thân và (dx,dy) của ngọc bội. Chỉ gồm hằng số và sóng 1, 2 chu kỳ."""
    f=f1(t)
    th=(1-np.cos(pi2*t))/2; W1=ss((1150-y)/630)
    dy=-8*th*W1-2*th*ss((480-y)/120); dx=3.2*th*np.clip((x-440)/150,-1.3,1.3)*np.exp(-((y-380)/95)**2)
    dau=ss((290-y)/90); dx=dx+3*f(1,.7)*dau; nen=(dx,dy)
    # tóc, dải buộc
    s=np.hypot(x-385,y-75)/250*ss((388-x)/60); s=np.minimum(s,1.35)*GIAM
    hx=9*s*f(1,3.1*s-1.1)+4*s**1.5*f(2,4.6*s+.6); hy=21*s**1.35*f(1,3.1*s)+7*s**1.6*f(2,4.6*s)
    dx=dx+hx; dy=dy+hy
    # lọn tóc trước, tay áo, vạt áo, tua kiếm
    dx=dx+4*ss((x-497)/35)*ss((200-y)/20)*ss((y-85)/60)*f(1,1.6)
    ta=ss((214-x)/125)*ss((y-470)/260)*ss((930-y)/100); ph=(y-500)/300*2.1
    dx=dx+15*ta*f(1,ph)+4*ta*f(2,ph*1.6); dy=dy+7*ta*f(1,ph+1.2)
    chan=(1-ss((y-1165)/85)*ss((x-150)/50)*ss((610-x)/25))*(1-ss((y-1235)/60))   # dưới gối ghim hẳn, kể cả mũi giày
    v=ss((y-600)/560)*chan; tr=ss((225-x)/210); ph2=(y-700)/500*1.8+(300-x)/300*1.3; ph3=(y-700)/500*2+.9
    ph_=ss((x-560)/80)*ss((y-820)/170)
    dx=dx+v*(5*f(1,ph2)+22*tr*f(1,ph2)+6*tr*f(2,ph2*1.5))+v*13*ph_*f(1,ph3); dy=dy+v*(2*f(1,ph2+1)+15*tr*f(1,ph2+1.1)+5*ph_*f(1,ph3+1))
    k=np.clip((y-534)/130,0,1.1); dx=dx+TUA*(13*k**1.3*f(1,1.4*k+.4)+3*k**1.5*f(2,2*k)); dy=dy-2*k*th*TUA
    # ngọc bội: con lắc quanh nút dây, phần tua trễ nhịp
    q=np.clip((y-508)/330,0,1.1); nx=6*q*f(1,.9)+9*np.clip(q-.55,0,1)*f(1,1.9)+5*np.clip(q-.55,0,1)*f(2,1.5)
    c=5.; by=-8*th*float(ss(np.float32((1150-508)/630)))
    return dx,dy,np.broadcast_to(nx,(H,W)).astype(np.float32),np.full((H,W),by,np.float32)
TAM,CHAN=(410.,1470.),(410.,1505.)
