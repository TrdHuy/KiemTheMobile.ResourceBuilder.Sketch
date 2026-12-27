extends RefCounted
# Dựng lưới tĩnh và material cho quan hàm từ quan-ham.json. Mỗi bậc một lưới dùng chung, mỗi người một lệnh vẽ.
const DAY := 3.4
const HIEN := 1.3          # giây, khớp hằng số trong shader
const HIEN_DU := 2.4       # như trên, cho mức đầy đủ
const SAU := 260.0         # độ sâu của đường rồng, đơn vị quan hàm
const LOAI_HAT := {"tan":0.0,"la":1.0,"canh":2.0}
var anh:Texture2D
var vat_lieu:ShaderMaterial
var vat_lieu_du:ShaderMaterial   # mức đầy đủ: cùng tệp shader, bật thêm phần DAY_DU
var bang := {}
var thu_tu := []
var luoi := {}
var P:PackedVector2Array
var U:PackedVector2Array
var A:PackedFloat32Array
var B:PackedFloat32Array
var I:PackedInt32Array
var rng := RandomNumberGenerator.new()

func nap(anh_chu:Texture2D,nhieu:Texture2D,thong_so:Dictionary,shader:Shader):
	luoi.clear()
	vat_lieu = null
	vat_lieu_du = null
	anh = anh_chu
	bang = thong_so
	thu_tu = bang.get("bac",{}).keys()
	if not anh or not nhieu or not shader or not bang:
		return
	vat_lieu = ShaderMaterial.new()
	vat_lieu.shader = shader
	vat_lieu.set_shader_parameter("nhieu",nhieu)
	var gui := {"loi":[],"than":[],"mep":[],"hao":[],"chu_tren":[],"chu_giua":[],"chu_duoi":[],"vien":[],"toi":[]}
	for ten in thu_tu:
		var b:Dictionary = bang.bac[ten]
		var them := {"loi":b.nham,"than":b.rach,"mep":float(b.troi),"hao":b.nen,"chu_tren":LOAI_HAT[b.loai_hat],"chu_giua":bang.chu[ten].rong/2.0}
		for m in gui:
			var c := Color(b.mau[m])
			gui[m].append(Vector4(c.r,c.g,c.b,them.get(m,1.0)))
	for m in gui:
		vat_lieu.set_shader_parameter(m,gui[m])
	for ten in thu_tu:
		if bang.bac[ten].has("day_du"):   # hiện chỉ một bậc có mức này nên số đo của rồng là uniform chung
			nap_day_du(ten,gui,nhieu,shader)

func nap_day_du(ten:String,gui:Dictionary,nhieu:Texture2D,shader:Shader):
	var d:Dictionary = bang.bac[ten].day_du
	var sh := Shader.new()
	sh.code = shader.code.replace("shader_type canvas_item;","shader_type canvas_item;\n#define DAY_DU")
	vat_lieu_du = ShaderMaterial.new()
	vat_lieu_du.shader = sh
	vat_lieu_du.set_shader_parameter("nhieu",nhieu)
	for m in gui:
		vat_lieu_du.set_shader_parameter(m,gui[m])
	# chia lại đường bay thành 64 điểm cách đều để rồng không lúc nhanh lúc chậm theo điểm khai
	var c := Curve3D.new()
	var n:int = d.duong.size()
	for i in n+1:
		var p:Array = [d.duong[(i+n-1)%n],d.duong[i%n],d.duong[(i+1)%n]].map(func(v): return Vector3(v[0],v[1],v[2]*SAU))
		c.add_point(p[1],(p[0]-p[2])/6.0,(p[2]-p[0])/6.0)
	var diem := []
	var dai := c.get_baked_length()
	for i in 64:
		var v := c.sample_baked(dai*i/64.0,true)
		diem.append(Vector4(v.x,v.y,v.z,0))
	vat_lieu_du.set_shader_parameter("duong",diem)
	vat_lieu_du.set_shader_parameter("bay",Vector4(c.get_closest_offset(c.get_point_position(int(d.giua)))/dai-d.vong*d.dinh/12.0,d.vong,d.don,d.dinh))
	vat_lieu_du.set_shader_parameter("than_rong",Vector4(d.dai,d.day,dai,d.mo_net))
	for i in 6:
		bat_lop(i,true)

# Bật tắt từng lớp của mức đầy đủ: 0 vàng chảy, 1 lửa, 2 rồng, 3 hào quang, 4 màn xuất hiện, 5 cao trào.
func bat_lop(i:int,on:bool):
	vat_lieu_du.set_shader_parameter("lop_%d"%i,1.0 if on else 0.0)

func co(ten:String) -> bool:
	return vat_lieu!=null and bang.bac.has(ten)

# Màu vẽ gửi cho shader. tien: 0..1 của màn xuất hiện, 1 là đã xong.
func ma(ten:String,tien:float,pha:float) -> Color:
	return Color(minf(tien,1.0),pha,thu_tu.find(ten)/16.0,1)

func lay(ten:String,du:=false) -> ArrayMesh:
	var khoa := ten+("+" if du else "")
	if not luoi.has(khoa):
		luoi[khoa] = dung(ten,du)
	return luoi[khoa]

func them(p:Vector2,uv:Vector2,a:Array,b:Array):
	P.append(p); U.append(uv)
	A.append_array(PackedFloat32Array(a)); B.append_array(PackedFloat32Array(b))

func o_vuong(p:Vector2,uv:Rect2,nua:Vector2,hat:float,loai:int,b:Array,lech:=true):
	var n := P.size()
	for g in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var d:Vector2 = g*nua
		them(p if lech else p+d,uv.position+uv.size*(g+Vector2.ONE)/2,[d.x if lech else 0.0,d.y if lech else 0.0,hat,loai],b)
	I.append_array([n,n+1,n+2,n,n+2,n+3])

func muot(diem:Array) -> PackedVector2Array:
	var c := Curve2D.new()
	for i in diem.size():
		var g:Vector2 = (diem[mini(i+1,diem.size()-1)]-diem[maxi(i-1,0)])/6.0
		c.add_point(diem[i],-g,g)
	var ra := PackedVector2Array()
	var dai := c.get_baked_length()
	var n := maxi(12,int(dai/11))
	for i in n+1:
		ra.append(c.sample_baked(dai*i/n,true))
	return ra

func net(p:PackedVector2Array,k:Dictionary,day:float):
	var n := p.size()
	var goc := P.size()
	var hat := rng.randf()
	var phap := PackedVector2Array(); var cong := PackedFloat32Array(); var dai := 0.0
	for i in n:
		phap.append((p[mini(i+1,n-1)]-p[maxi(i-1,0)]).normalized().orthogonal())
	for i in n:
		var a := maxi(i-1,0); var b := mini(i+1,n-1)
		cong.append(phap[a].angle_to(phap[b])/maxf(p[a].distance_to(p[b]),0.01))
		if i: dai += p[i-1].distance_to(p[i])
	for i in n:
		var tb := (cong[maxi(i-1,0)]+cong[i]+cong[mini(i+1,n-1)])/3.0
		for ben in [-1.0,1.0]:
			# phía trong khúc cong không vượt bán kính cong, nếu không dải tự gập và lộ gai
			var r := minf(day*DAY,0.8/maxf(-tb*ben,0.0001))
			them(p[i],Vector2(float(i)/(n-1),ben*r/(day*DAY)),[phap[i].x*r*ben,phap[i].y*r*ben,hat,1],[k.dinh,k.sang,dai/1000.0,k.luc])
		if i<n-1:
			I.append_array([goc+i*2,goc+i*2+1,goc+i*2+2,goc+i*2+1,goc+i*2+3,goc+i*2+2])

func dung(ten:String,du:bool) -> ArrayMesh:
	var b:Dictionary = bang.bac[ten]
	var d_du:Dictionary = b.day_du if du else {}
	var nua:float = bang.chu[ten].rong/2.0
	var lat := -1.0 if b.lat else 1.0
	P = PackedVector2Array(); U = PackedVector2Array(); A = PackedFloat32Array(); B = PackedFloat32Array(); I = PackedInt32Array()
	rng.seed = 7+thu_tu.find(ten)
	# nét khai cho chữ rộng 800; ngoài chữ thì tịnh tiến, trên dưới chữ thì co giãn theo chữ
	var duong := {}
	var ten_net:Array = b.net.filter(func(t): return not t in d_du.get("bo_net",[]))
	for t in ten_net:
		var ds := []
		for v in bang.net[t].diem:
			var x:float = v[0]*nua/400.0 if absf(v[0])<400.0 else signf(v[0])*(nua+absf(v[0])-400.0)
			ds.append(Vector2(x*lat,v[1]))
		duong[t] = muot(ds)
	var luoi_khi := []
	var me := []
	for t in ["than_trai","cuon_phai","bung_trai","duoi_phai","than_trai","cuon_phai","mep_tren_trai","mep_tren_phai"]:
		if duong.has(t): me.append(t)
	for i in int(b.luoi):
		var t:String = me[i%me.size()]
		var d:PackedVector2Array = duong[t]
		var k := int((0.12+0.72*rng.randf())*(d.size()-2))
		var h := (d[k+1]-d[k]).normalized()
		if h.x*d[k].x<0: h = -h                          # lưỡi lửa vút ra phía ngoài
		luoi_khi.append([d[k],h*(75.0+80.0*rng.randf())*(0.7 if t.begins_with("mep") else 1.0),[b.bay_len*(0.6+0.4*rng.randf()),(8.0+7.0*rng.randf())*b.day,rng.randf(),0.5+0.5*rng.randf()],rng.randf()])
	o_vuong(Vector2(0,-10),Rect2(0,0,1,1),Vector2(nua+480,320),0,0,[0,0,0,0],false)
	if du:
		o_vuong(Vector2(0,-230),Rect2(0,0,1,1),Vector2(430,300),0,12,[0,0,0,0],false)
		o_vuong(Vector2(0,-290),Rect2(0,0,1,1),Vector2(330,560),0,13,[0,0,0,0],false)
		rong(d_du,-1.0)
	# hạt nằm sau chữ để không lẫn với dấu
	for i in int(b.hat):
		var lon:bool = b.loai_hat!="tan"
		var x := rng.randf_range(-1,1)
		var cho := Vector2(x*(nua+330),rng.randf_range(-20,140))
		if lon: cho = Vector2((1.0 if i%2 else -1.0)*(nua+rng.randf_range(10,260)),rng.randf_range(-130,60))   # lá, cánh hoa không bay qua chữ kẻo giống dấu
		o_vuong(cho,Rect2(0,0,1,1),Vector2.ONE,rng.randf(),6,[rng.randf_range(9,22) if not lon else rng.randf_range(24,38),rng.randf_range(150,300),rng.randf(),[2.0,2.0,4.0][i%3] if not lon else [1.0,2.0][i%2]])
		if b.nen>0.7 and i%2==0:
			var a := rng.randf()*TAU
			var f := rng.randf()
			o_vuong(Vector2(cos(a)*(nua*0.65+520*f),sin(a)*(110+190*f)),Rect2(0,0,1,1),Vector2.ONE,rng.randf(),7,[rng.randf_range(10,24),rng.randf_range(0.55,0.95),a,0])
	for truoc in [false,true]:
		for t in ten_net:
			if bang.net[t].truoc==truoc:
				net(duong[t],bang.net[t],bang.net[t].day*b.day)
		for i in luoi_khi.size():
			if (i%4==0)==truoc:
				var x:Array = luoi_khi[i]
				var goc := P.size()
				for j in 9:
					for ben in [-1.0,1.0]:
						them(x[0],Vector2(j/8.0,ben),[x[1].x,x[1].y,x[3],2],x[2])
					if j<8:
						I.append_array([goc+j*2,goc+j*2+1,goc+j*2+2,goc+j*2+1,goc+j*2+3,goc+j*2+2])
		if not truoc:
			var c:Dictionary = bang.chu[ten]
			var h := Rect2(c.hop[0],c.hop[1],c.hop[2],c.hop[3])
			if du:
				chu_day_du(d_du,c,h)
			else:
				o_vuong(h.get_center(),o_anh(c.o),h.size/2,0,3,[0,0,0,0],false)
	if du:
		rong(d_du,1.0)
	for x in b.trang_tri:
		var o:Array = bang.hinh[x[0]].o
		var cao:float = x[3]
		var n2 := Vector2(cao*o[2]/o[3],cao)/2
		var ben:float = x[1]
		var tam := Vector2(ben*(nua+n2.x*0.62),x[2])
		var uv := o_anh(o)
		if x[0]=="truc" and ben<0: uv = Rect2(uv.position,uv.size)
		elif x[0]=="truc": uv = Rect2(uv.position+Vector2(uv.size.x,0),Vector2(-uv.size.x,uv.size.y))
		o_vuong(tam,uv,n2,0,4,[0.62 if ben==0 else 0.5,tam.x,n2.x*2,tam.y])
	for x in b.sao:
		o_vuong(Vector2(x[1]*nua+x[2],x[3]+(-158.0 if x[0]=="mien" else 0.0)),Rect2(0,0,1,1),Vector2.ONE,0,5,[x[5],x[4]+1.2,0,0])
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = P
	m[Mesh.ARRAY_TEX_UV] = U
	m[Mesh.ARRAY_CUSTOM0] = A
	m[Mesh.ARRAY_CUSTOM1] = B
	m[Mesh.ARRAY_INDEX] = I
	var ra := ArrayMesh.new()
	var dang := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	ra.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,m,[],{},dang|Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	ra.custom_aabb = AABB(Vector3(-nua-620,-900,0),Vector3(nua*2+1240,1300,1))
	return ra

# Từng chữ một mảnh để đóng xuống riêng, sau lưng có lửa, sóng xung kích và mực văng.
func chu_day_du(d:Dictionary,c:Dictionary,h:Rect2):
	var uv := o_anh(c.o)
	var cao_lua := 120.0
	o_vuong(h.get_center()-Vector2(0,cao_lua/2),Rect2(uv.position-Vector2(0,cao_lua/h.size.y*uv.size.y),uv.size*Vector2(1,1+cao_lua/h.size.y)),Vector2(h.size.x,h.size.y+cao_lua)/2,0,11,[uv.position.x,uv.position.y,uv.end.x,uv.end.y],false)
	o_vuong(Vector2(0,40),Rect2(0,0,1,1),Vector2(760,190),0,14,[-1,1.1,0.5,0],true)   # sóng nhẹ ở cao trào
	var cat:Array = [[h.position.x,h.position.x]]+c.cat+[[h.end.x,h.end.x]]
	for i in cat.size()-1:
		var manh:float = 1.6 if i==cat.size()-2 else (1.3 if i in [0,5] else 1.0)
		var tam := Vector2((cat[i][0]+cat[i][1]+cat[i+1][0]+cat[i+1][1])/4.0,20)
		if i==0: tam.x = -c.rong/2.0+70
		if i==cat.size()-2: tam.x = c.rong/2.0-60
		o_vuong(tam+Vector2(0,40),Rect2(0,0,1,1),Vector2(190,95)*manh*(1.6 if i==cat.size()-2 else 1.0),0,14,[d.nhip[i],0.42*manh,0.55*manh,0],true)
		for j in int(9*manh):
			var goc := rng.randf_range(-PI*0.98,-PI*0.02) if j%3 else rng.randf_range(0.1,PI-0.1)
			o_vuong(tam+Vector2(rng.randf_range(-40,40),45),Rect2(0,0,1,1),Vector2.ONE,rng.randf(),15,[d.nhip[i],goc,rng.randf_range(90,250)*manh,rng.randf_range(6,17)*manh])
		var n := P.size()
		for v in [[cat[i][0],0.0],[cat[i+1][0],0.0],[cat[i+1][1],1.0],[cat[i][1],1.0]]:
			var p := Vector2(v[0],h.position.y+h.size.y*v[1])
			them(p,uv.position+uv.size*(p-h.position)/h.size,[0,0,i/7.0,3],[d.nhip[i],tam.x,tam.y,manh])
		I.append_array([n,n+1,n+2,n,n+2,n+3])

# Rồng vẽ hai lượt, sau chữ và trước chữ. Shader chỉ tô phần thân có độ sâu thuộc lượt đó nên đổi lớp không nhảy.
func rong(d:Dictionary,luot:float):
	var co:float = d.co_rong
	var chan := func(cho:float,pha:float,to:float):
		hinh_rong("rong_chan",cho*d.dai,co*to,luot,1.0+pha)
	for x in [[0.225,0.5,0.86],[0.575,0.2,0.80],[0.185,0.0,1.02],[0.535,0.7,0.94]]:
		chan.call(x[0],x[1],x[2])
	hinh_rong("rong_duoi",d.dai*0.965,co*0.95,luot,0)
	var n := 110
	var goc := P.size()
	for i in n+1:
		for ben in [-1.0,1.0]:
			them(Vector2.ZERO,Vector2(d.dai*1.4*i/n,ben),[luot,0,0,8],[0,0,0,0])
		if i<n:
			I.append_array([goc+i*2,goc+i*2+1,goc+i*2+2,goc+i*2+1,goc+i*2+3,goc+i*2+2])
	rau(d,luot,-1.0,150)
	hinh_rong("rong_dau",0,co,luot,0)
	rau(d,luot,1.0,240)

func hinh_rong(ten:String,cho:float,co:float,luot:float,lac:float):
	var k:Array = bang.hinh[ten].khung
	var uv := o_anh(bang.hinh[ten].o)
	var n := P.size()
	for g in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
		them(Vector2((k[0]+k[2]*g.x)*co,(k[1]+k[3]*g.y)*co),uv.position+uv.size*g,[luot,cho,lac,9],[0,0,0,0])
	I.append_array([n,n+1,n+2,n,n+2,n+3])

func rau(d:Dictionary,luot:float,ben:float,dai:float):
	var goc := P.size()
	for i in 17:
		for s in [-1.0,1.0]:
			them(Vector2(170,-14 if ben<0 else 0)*d.co_rong,Vector2(i/16.0,s),[luot,ben,dai*d.co_rong,10],[0,0,0,0])
		if i<16:
			I.append_array([goc+i*2,goc+i*2+1,goc+i*2+2,goc+i*2+1,goc+i*2+3,goc+i*2+2])

func o_anh(o:Array) -> Rect2:
	var c := anh.get_size()
	return Rect2(o[0]/c.x,o[1]/c.y,o[2]/c.x,o[3]/c.y)
