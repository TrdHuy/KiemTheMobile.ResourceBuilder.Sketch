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
	goi.vat_lieu("tai_phu",SHADER,"tai_phu",gui)
	var i := 0
	for ten in d.bac:
		rng.seed = 11+i
		var b:Dictionary = d.bac[ten]
		var k:Dictionary = d.do[ten]
		P = []; U = []; A = []; B = []; I = []
		o_vuong(Rect2(k.hop[0],k.hop[1],k.hop[2],k.hop[3]),Rect2(k.uv[0],k.uv[1],k.uv[2],k.uv[3]),[k.uv[2]/k.hop[2],k.uv[3]/k.hop[3],0,0])
		for h in b.hat:
			for j in int(h[1]):
				hat(h,j,k)
		goi.hieu_ung(ten,b.chu)
		var hop := Rect2(k.hop[0],k.hop[1],k.hop[2],k.hop[3])
		goi.muc(ten,"nhe",[P,U,A,B,I],hop.grow(40),{"vat_lieu":"tai_phu","ma":i/16.0,"co":d.co,"nang":k.muc[1]+k.muc[3],"vung":[k.muc],"hien":0.6,"chu_ky":6.0})
		i += 1

func them(p:Vector2,uv:Vector2,a:Array,b:Array):
	P.append(p); U.append(uv)
	A.append_array(PackedFloat32Array(a)); B.append_array(PackedFloat32Array(b))

func o_vuong(r:Rect2,uv:Rect2,b:Array):
	for g in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
		them(r.position+r.size*g,uv.position+uv.size*g,[0,0,0,0],b)
	I.append_array([0,1,2,0,2,3])

func hat(h:Array,j:int,k:Dictionary):
	var n:int = h[1]
	var loai:int = LOAI[h[0]]
	var ds:Array = k.goc if h[0]=="sao" else k.net.filter(func(v): return v[1]<k.chan-(28 if h[0]=="bui" else 0))   # bụi tách ra từ nửa trên của nét
	var x:Array = ds[j%ds.size()] if h[0]=="sao" else ds[int((j+rng.randf())*ds.size()/n)%ds.size()]
	var so:Array
	match h[0]:
		"bui": so = [fmod(j*0.618,1.0),h[2]*rng.randf_range(0.75,1.25),h[3]*rng.randf_range(0.7,1.0),rng.randf_range(2,16)]
		"sao": so = [fmod(j*0.382,1.0),h[2]*rng.randf_range(0.8,1.1),h[3],rng.randf_range(-0.2,0.2)]
		"tung": so = [rng.randf_range(-PI*0.95,-PI*0.05),h[2]*rng.randf_range(0.7,1.2),h[3]*rng.randf_range(0.7,1.0),rng.randf()*0.12]
	var dau := P.size()
	for g in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		them(Vector2(x[0],x[1]),Vector2.ZERO,[g.x,g.y,0,loai],so)
	I.append_array([dau,dau+1,dau+2,dau,dau+2,dau+3])
