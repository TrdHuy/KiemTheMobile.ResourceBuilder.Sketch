extends RefCounted
# Lưới của 10 bậc tài phú: một ô chữ và vài chục hạt nhỏ. dung_luoi.gd gọi. Số loại mảnh khớp với asset/nhan-ten/tai-phu.gdshader.
const SHADER := "tai-phu.gdshader"
const LOAI := {"bui":1,"bay":1,"sao":2}
var P:PackedVector2Array
var U:PackedVector2Array
var A:PackedFloat32Array
var B:PackedFloat32Array
var I:PackedInt32Array
var rng := RandomNumberGenerator.new()

# d: cau-hinh/tai-phu.json gộp với "do": số đo từng chữ, do dung_anh.py trả về.
func dung(goi,d:Dictionary):
	var gui := {"nhieu":{"kieu":"anh","gia_tri":"nhieu"}}
	for m in ["tren","giua","duoi","vien","sang"]:
		gui[m] = {"kieu":"vec4[]","gia_tri":[]}
		for ten in d.bac:
			var c := Color(d.bac[ten].mau[m])
			var k:Dictionary = d.do[ten]
			gui[m].gia_tri.append([c.r,c.g,c.b,{"tren":k.rong/2,"giua":k.chan,"vien":d.day_vien}.get(m,1.0)])
	gui.goc_dien = {"kieu":"vec4[]","gia_tri":[]}
	for ten in d.bac:
		if d.do[ten].has("dien"): gui.goc_dien.gia_tri = d.do[ten].dien
	goi.vat_lieu("tai_phu",SHADER,"tai_phu",gui)
	var i := 0
	for ten in d.bac:
		rng.seed = 11+i
		var b:Dictionary = d.bac[ten]
		var k:Dictionary = d.do[ten]
		P = []; U = []; A = []; B = []; I = []
		var vung := Rect2(k.muc[0],k.muc[1],k.muc[2],k.muc[3])
		var hop := Rect2(k.hop[0],k.hop[1],k.hop[2],k.hop[3])
		if b.has("khung"):     # vẽ trước chữ nên nét khung luôn nằm sau chữ
			vung = vung.merge(khung(b.khung,vung.get_center()))
			hop = hop.merge(vung)
		var dv:float = k.uv[3]/k.hop[3]
		var noi:float = b.get("noi",0.0)        # nới ô chữ lên trên cho lửa cao; CUSTOM1.z là mép trên thật của chữ trong ảnh
		hop = hop.merge(Rect2(k.hop[0],k.hop[1]-noi,k.hop[2],k.hop[3]))
		o_vuong(Rect2(k.hop[0],k.hop[1]-noi,k.hop[2],k.hop[3]+noi),Rect2(k.uv[0],k.uv[1]-noi*dv,k.uv[2],k.uv[3]+noi*dv),[k.uv[2]/k.hop[2],dv,k.uv[1],0])
		if b.has("dien"):
			for j in int(b.dien): khe_dien(j)
		for h in b.hat:
			for j in int(h[1]):
				hat(h,j,k)
		goi.hieu_ung(ten,b.chu)
		goi.muc(ten,"nhe",[P,U,A,B,I],hop.grow(40),{"vat_lieu":"tai_phu","ma":i/16.0,"co":d.co,"nang":vung.end.y,"vung":[[vung.position.x,vung.position.y,vung.size.x,vung.size.y]],"hien":0.6,"chu_ky":6.0})
		i += 1

func them(p:Vector2,uv:Vector2,a:Array,b:Array):
	P.append(p); U.append(uv)
	A.append_array(PackedFloat32Array(a)); B.append_array(PackedFloat32Array(b))

func o_vuong(r:Rect2,uv:Rect2,b:Array):
	var d := P.size()
	for g in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
		them(r.position+r.size*g,uv.position+uv.size*g,[0,0,0,0],b)
	I.append_array([d,d+1,d+2,d,d+2,d+3])

# Một khe điện: thân 6 đốt, hai nhánh 3 đốt và một ô lóe ở gốc. Hình tia và lúc hiện do shader tính, lúc tắt thì không tô điểm nào.
# CUSTOM0: số nút dọc tia, bên, phần (0 thân, 1 và 2 nhánh, 3 lóe). CUSTOM1.x: số khe.
func khe_dien(khe:int):
	for phan in 3:
		var n := 6 if phan==0 else 3
		var dau := P.size()
		for i in n+1:
			for ben in [-1,1]: them(Vector2.ZERO,Vector2.ZERO,[i,ben,phan,7],[khe,n,0,0])
		for i in n:
			var j := dau+i*2
			I.append_array([j,j+1,j+3,j,j+3,j+2])
	var d := P.size()
	for g in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]: them(Vector2.ZERO,Vector2.ZERO,[g.x,g.y,3,7],[khe,1,0,0])
	I.append_array([d,d+1,d+2,d,d+2,d+3])

# Nét khung sét: một dải mảnh men theo đường cong, lòng khung không có mặt nào. Trả vùng phủ của đường cong.
# CUSTOM1: vị trí dọc cả khung 0..1, khoảng cách ra ngoài, tổng chiều dài, độ đậm của nét ở đó (đầu nét thon về 0).
func khung(d:Dictionary,tam:Vector2) -> Rect2:
	var net := []
	if d.dang=="enso": net = [cung(d,tam,-3.55,2.38,0.0,0.0)]
	else: net = [cung(d,tam,-2.08,0.42,1.0,1.0),cung(d,tam,1.10,3.55,1.0,1.0)]
	var tong := 0.0
	for q in net:
		for i in q.size()-1: tong += q[i].distance_to(q[i+1])
	var r := Rect2(tam,Vector2.ZERO)
	var di := 0.0
	for q in net:
		var dau := P.size()
		var n:int = q.size()
		for i in n:
			var h:Vector2 = (q[mini(i+1,n-1)]-q[maxi(i-1,0)]).normalized()
			var s := i/(n-1.0)
			var dam:float
			if d.dang=="enso": dam = smoothstep(0.0,0.05,s)*(1.0-0.75*smoothstep(0.15,1.0,s))*(1.0-smoothstep(0.93,1.0,s))   # ấn bút đậm rồi khô dần
			else: dam = pow(sin(PI*pow(s,0.8)),0.7)*(0.85+0.15*sin(s*17.0))
			for xa in [-8.0,11.0]:
				var x:float = xa*(0.45+0.55*dam)
				them(q[i]+Vector2(h.y,-h.x)*x,Vector2.ZERO,[0,0,0,6],[di/tong,x,tong,dam])
			r = r.expand(q[i])
			if i<n-1: di += q[i].distance_to(q[i+1])
		for i in n-1:
			var j := dau+i*2
			I.append_array([j,j+1,j+3,j,j+3,j+2])
	return r

# Một cung của đường cong phồng (superelip), góc tăng theo chiều kim đồng hồ trên màn hình. m0, m1: hai đầu cuộn ra ngoài nhiều hay ít.
func cung(d:Dictionary,tam:Vector2,g0:float,g1:float,m0:float,m1:float) -> Array:
	var q := []
	for i in 57:
		var g := lerpf(g0,g1,i/56.0)
		var c := cos(g)
		var s := sin(g)
		var k := pow(pow(absf(c),d.phong)+pow(absf(s),d.phong),-1.0/d.phong)
		if d.dang=="enso": k *= lerpf(1.05,0.95,i/56.0)      # hai đầu lệch nhau như vòng bút chưa khép
		q.append(tam+Vector2(c*d.nua[0],s*d.nua[1])*k)
	if m1>0: q = cuon(q)
	if m0>0:
		q.reverse(); q = cuon(q); q.reverse()
	return q

# Kéo dài đầu nét rồi cuộn dần ra phía ngoài.
func cuon(q:Array) -> Array:
	var h:Vector2 = (q[-1]-q[-2]).normalized()
	var p:Vector2 = q[-1]
	var ben := signf(h.cross(q[-2]-q[-6]))*-1.0
	if ben==0.0: ben = 1.0
	for i in 12:
		h = h.rotated(-ben*0.032*i)
		p += h*3.2
		q.append(p)
	return q

func hat(h:Array,j:int,k:Dictionary):
	var n:int = h[1]
	var loai:int = LOAI[h[0]]
	var ds:Array = {"sao":k.goc,"bui":k.dinh,"bay":k.ben}.get(h[0],k.net)
	var x:Array = ds[j%ds.size()] if h[0]=="sao" else ds[int((j+rng.randf())*ds.size()/n)%ds.size()]
	var so:Array
	match h[0]:
		"bui": so = [fmod(j*0.618,1.0),h[2]*rng.randf_range(0.8,1.1),h[3]*rng.randf_range(0.75,1.0),rng.randf_range(-3,6)]
		"bay": so = [fmod(j*0.618,1.0),h[2]*rng.randf_range(0.8,1.1),h[3]*rng.randf_range(0.8,1.0),rng.randf_range(3,9)]
		"sao": so = [fmod(j*0.382,1.0),h[2]*rng.randf_range(0.8,1.1),h[3],rng.randf_range(-0.2,0.2)]
	var dau := P.size()
	for g in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		them(Vector2(x[0],x[1]),Vector2.ZERO,[g.x,g.y,0,loai],so)
	I.append_array([dau,dau+1,dau+2,dau,dau+2,dau+3])
