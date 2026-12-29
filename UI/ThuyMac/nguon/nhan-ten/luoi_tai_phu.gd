extends RefCounted
# Lưới của 10 bậc tài phú: một ô chữ và vài chục hạt nhỏ. dung_luoi.gd gọi. Số loại mảnh khớp với asset/nhan-ten/tai-phu.gdshader.
const SHADER := "tai-phu.gdshader"
const LOAI := {"bui":1,"sao":2,"tung":3}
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
	gui.bien = {"kieu":"vec4[]","gia_tri":[]}
	gui.chay = {"kieu":"vec4[]","gia_tri":[]}
	for ten in d.bac:
		var v:Dictionary = d.bac[ten].vien_chay
		var c := Color(v.mau)
		gui.bien.gia_tri.append([c.r,c.g,c.b,v.nen])
		gui.chay.gia_tri.append([v.vet,v.vong,v.dai,v.rang])
	gui.than_rong = {"kieu":"vec4","gia_tri":[d.rong.nua_duong,d.rong.cao,d.rong.dai,d.rong.day]}
	goi.vat_lieu("tai_phu",SHADER,"tai_phu",gui)
	var i := 0
	for ten in d.bac:
		rng.seed = 11+i
		var b:Dictionary = d.bac[ten]
		var k:Dictionary = d.do[ten]
		P = []; U = []; A = []; B = []; I = []
		if ten=="tiem_long": rong(d.rong)     # vẽ trước chữ nên rồng luôn nằm sau nét, chỉ lộ ra ở phía trên
		o_vuong(Rect2(k.hop[0],k.hop[1],k.hop[2],k.hop[3]),Rect2(k.uv[0],k.uv[1],k.uv[2],k.uv[3]),[k.uv[2]/k.hop[2],k.uv[3]/k.hop[3],0,0])
		for h in b.hat:
			for j in int(h[1]):
				hat(h,j,k)
		var vung := Rect2(k.muc[0],k.muc[1],k.muc[2],k.muc[3])
		var hop := Rect2(k.hop[0],k.hop[1],k.hop[2],k.hop[3])
		if b.has("khung"):
			vung = vung.grow_individual(b.khung.le[0],b.khung.le[1],b.khung.le[2],b.khung.le[3])
			hop = hop.merge(vung)
			khung(vung,b.khung.vat)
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

# Khung sét: chỉ một dải mảnh men theo hình chữ nhật vát góc, lòng khung không có mặt nào. CUSTOM1: vị trí dọc khung 0..1, khoảng cách ra ngoài, chu vi.
func khung(r:Rect2,v:float):
	var a := r.position
	var z := r.end
	var goc := [Vector2(a.x+v,a.y),Vector2(z.x-v,a.y),Vector2(z.x,a.y+v),Vector2(z.x,z.y-v),Vector2(z.x-v,z.y),Vector2(a.x+v,z.y),Vector2(a.x,z.y-v),Vector2(a.x,a.y+v)]
	var dai := 0.0
	for i in 8: dai += goc[i].distance_to(goc[(i+1)%8])
	var dau := P.size()
	var di := 0.0
	for i in 9:
		var p:Vector2 = goc[i%8]
		var h0:Vector2 = (p-goc[(i+7)%8]).normalized()
		var h1:Vector2 = (goc[(i+1)%8]-p).normalized()
		var n := (h0+h1).normalized()
		n = Vector2(n.y,-n.x)/n.dot(h1)         # ghép mí ở góc
		for xa in [-7.0,12.0]:
			them(p+n*xa,Vector2.ZERO,[0,0,0,6],[di/dai,xa,dai,0])
		di += p.distance_to(goc[(i+1)%8])
	for i in 8:
		var j := dau+i*2
		I.append_array([j,j+1,j+3,j,j+3,j+2])

# Rồng: dải thân 28 đốt và một ô đầu. Đường bay tính trong shader. CUSTOM1 của thân: vị trí dọc thân 0..1, bên, lượt trước/sau chữ.
func rong(d:Dictionary):
	var dau := P.size()
	for i in 29:
		for ben in [-1,1]:
			them(Vector2(0,d.cao),Vector2.ZERO,[0,0,0,4],[i/28.0,ben,0,0])
	for i in 28:
		var j := dau+i*2
		I.append_array([j,j+1,j+3,j,j+3,j+2])
	dau = P.size()
	for g in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
		them(Vector2(0,d.cao),Vector2(d.uv[0]+d.uv[2]*g.x,d.uv[1]+d.uv[3]*g.y),[(g.x-0.5)*d.dau,(g.y-0.5)*d.dau*d.ti_le,0,5],[0,0,0,0])
	I.append_array([dau,dau+1,dau+2,dau,dau+2,dau+3])

func hat(h:Array,j:int,k:Dictionary):
	var n:int = h[1]
	var loai:int = LOAI[h[0]]
	var ds:Array = {"sao":k.goc,"bui":k.dinh}.get(h[0],k.net)
	var x:Array = ds[j%ds.size()] if h[0]=="sao" else ds[int((j+rng.randf())*ds.size()/n)%ds.size()]
	var so:Array
	match h[0]:
		"bui": so = [fmod(j*0.618,1.0),h[2]*rng.randf_range(0.8,1.1),h[3]*rng.randf_range(0.75,1.0),rng.randf_range(-3,6)]
		"sao": so = [fmod(j*0.382,1.0),h[2]*rng.randf_range(0.8,1.1),h[3],rng.randf_range(-0.2,0.2)]
		"tung": so = [rng.randf_range(-PI*0.95,-PI*0.05),h[2]*rng.randf_range(0.7,1.2),h[3]*rng.randf_range(0.7,1.0),rng.randf()*0.12]
	var dau := P.size()
	for g in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		them(Vector2(x[0],x[1]),Vector2.ZERO,[g.x,g.y,0,loai],so)
	I.append_array([dau,dau+1,dau+2,dau,dau+2,dau+3])
