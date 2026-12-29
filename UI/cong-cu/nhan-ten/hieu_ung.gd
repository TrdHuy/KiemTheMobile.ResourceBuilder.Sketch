extends RefCounted
# Phát hiệu ứng từ gói dữ liệu: hieu-ung.json, lưới, shader dạng chữ và ảnh. Mọi thứ riêng của từng hiệu ứng nằm trong gói,
# nên thêm hay đổi hiệu ứng không phải sửa tệp này. Mỗi lần vẽ là một lệnh, lưới và vật liệu dùng chung.
# Cách dùng và định dạng gói: README.md cùng thư mục.
const PHIEN_BAN := 1
const DAU_LUOI := 0x31554c48    # "HLU1"
const TRAN := {"tep":8388608,"anh":4096,"dinh":65535,"chi_so":393216,"vat_lieu":16}
const KIEU := {"float":[TYPE_FLOAT,1],"vec4":[TYPE_VECTOR4,4],"vec4[]":[TYPE_PACKED_VECTOR4_ARRAY,4]}
var loi := PackedStringArray()   # vì sao từng phần bị từ chối
var vat_lieu := {}               # tên -> {"vl": ShaderMaterial, "hinh": Texture2D, "gio": [tên uniform, chu kỳ] hoặc []}
var hieu_ung := {}               # tên -> {"chu": chữ thay thế, "muc": {tên mức: số liệu}}

# tep: tên tệp -> bytes. Phần nào hỏng thì chỉ hiệu ứng dùng nó bị bỏ. Trả về false nếu không còn hiệu ứng nào.
func nap(tep:Dictionary) -> bool:
	loi.clear(); vat_lieu = {}; hieu_ung = {}
	var doc := JSON.new()
	var chu = tep.get("hieu-ung.json")
	if not chu is PackedByteArray or doc.parse(chu.get_string_from_utf8())!=OK:
		return tu_choi("hieu-ung.json","không đọc được")
	var bang := td(doc.data)
	if not so(bang.get("phien_ban"),PHIEN_BAN,PHIEN_BAN):
		return tu_choi("hieu-ung.json","phiên bản không hỗ trợ")
	var anh := {}
	for ten in td(bang.get("anh")):
		var a := nap_anh(ten,td(bang.anh[ten]),tep)
		if a: anh[ten] = a
	for ten in td(bang.get("vat_lieu")):
		if vat_lieu.size()<TRAN.vat_lieu:
			var v := nap_vat_lieu(ten,td(bang.vat_lieu[ten]),anh,tep)
			if v: vat_lieu[ten] = v
	for ten in td(bang.get("hieu_ung")):
		var h := td(bang.hieu_ung[ten])
		var muc := {}
		for m in td(h.get("muc")):
			var x := nap_muc("%s/%s"%[ten,m],td(h.muc[m]),tep)
			if not x:
				muc = {}
				break
			muc[m] = x
		if muc: hieu_ung[ten] = {"chu":str(h.get("chu","")),"muc":muc}
		else: tu_choi(ten,"bỏ cả hiệu ứng")
	return not hieu_ung.is_empty()

func co(ten:String,muc:String) -> bool:
	return hieu_ung.has(ten) and hieu_ung[ten].muc.has(muc)

# Số liệu một mức: co, nang, vung, hien, vat_lieu. Chỉ gọi khi co() đúng.
func lay(ten:String,muc:String) -> Dictionary:
	return hieu_ung[ten].muc[muc]

# Đặt đồng hồ cho các vật liệu cần, gọi mỗi khung hình.
func dat_gio(gio:float):
	for v in vat_lieu.values():
		if v.gio: v.vl.set_shader_parameter(v.gio[0],fposmod(gio,v.gio[1]))

# Pha để vòng lặp bắt đầu đúng lúc này. Vật liệu chạy theo TIME thì giữ pha riêng đang có.
func pha_dau(ten:String,muc:String,gio:float,rieng:float) -> float:
	var g:Array = vat_lieu[lay(ten,muc).vat_lieu].gio
	return fposmod(-gio/g[1],1.0) if g else rieng

# Vẽ vào một canvas item đã gắn vật liệu của mức này. tien: 0..1 của màn xuất hiện, 1 là đã xong. mo: độ mờ.
# Mức có `gom` được vẽ bằng ô chữ nhật, Godot tự gom các ô cùng vật liệu vào một lệnh; cho chỉ được dời và co giãn.
func ve(r:RID,ten:String,muc:String,cho:Transform2D,tien:float,pha:float,mo:=1.0):
	var m := lay(ten,muc)
	var mau := Color(clampf(tien,0,1),pha,m.ma,mo)
	var hinh:Texture2D = vat_lieu[m.vat_lieu].hinh
	if m.gom:
		hinh.draw_rect_region(r,cho*m.gom[0],m.gom[1],mau,false,false)
	else:
		RenderingServer.canvas_item_add_mesh(r,m.luoi.get_rid(),cho,mau,hinh.get_rid())

# Vẽ thử mọi hiệu ứng vào khung nhỏ ngoài màn hình. Gọi lúc đang tải: shader được biên dịch trước, và hiệu ứng không ra hình
# trên máy này thì bị bỏ để dùng chữ thay thế. nut phải đang hiện trong cây: mỗi vật liệu còn được vẽ một chấm nhỏ ở góc nut,
# vì trình điều khiển có thể dịch lại shader cho màn hình chính.
func lam_nong(nut:Node):
	var khung := []
	var cham := {}
	for ten in hieu_ung:
		for muc in hieu_ung[ten].muc:
			var m := lay(ten,muc)
			var v := SubViewport.new()
			var c := Node2D.new()
			v.size = Vector2i(256,128)
			v.transparent_bg = true
			v.render_target_update_mode = SubViewport.UPDATE_ONCE
			c.material = vat_lieu[m.vat_lieu].vl
			v.add_child(c)
			nut.add_child(v)
			var hop:AABB = m.luoi.custom_aabb
			var ti := minf(256/hop.size.x,128/hop.size.y)
			ve(c.get_canvas_item(),ten,muc,Transform2D(0,Vector2(ti,ti),0,-Vector2(hop.position.x,hop.position.y)*ti),1,0)
			khung.append([ten,v])
			if not cham.has(m.vat_lieu):
				var d := Node2D.new()
				d.material = c.material
				nut.add_child(d)
				ve(d.get_canvas_item(),ten,muc,Transform2D(0,Vector2.ONE*0.002,0,Vector2(4,4)),1,0)
				cham[m.vat_lieu] = d
	await RenderingServer.frame_post_draw
	for k in khung:
		var a:Image = k[1].get_texture().get_image()
		if (a==null or not a.get_used_rect().has_area()) and hieu_ung.erase(k[0]):
			tu_choi(k[0],"máy này không vẽ được")
		k[1].queue_free()
	for d in cham.values():
		d.queue_free()

func tu_choi(ten:String,vi:String) -> bool:
	loi.append("%s: %s"%[ten,vi])
	return false

func td(v) -> Dictionary:
	return v if v is Dictionary else {}

func so(v,tu:float,den:float) -> bool:
	return (v is float or v is int) and is_finite(v) and v>=tu and v<=den

func mang(v,n:int) -> bool:
	return v is Array and v.size()==n and v.all(func(x): return so(x,-1e7,1e7))

# Lấy một tệp trong gói, đúng cỡ và đúng mã băm ghi ở bảng kê.
func lay_tep(d:Dictionary,tep:Dictionary) -> PackedByteArray:
	var b = tep.get(d.get("tep"))
	if b is PackedByteArray and b.size()>0 and b.size()<=TRAN.tep and so(d.get("byte"),1,TRAN.tep) and int(d.byte)==b.size():
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		h.update(b)
		if h.finish().hex_encode()==str(d.get("sha256")):
			return b
	tu_choi(str(d.get("tep")),"thiếu, sai cỡ hoặc sai mã băm")
	return PackedByteArray()

func nap_anh(ten:String,d:Dictionary,tep:Dictionary) -> Texture2D:
	var b := lay_tep(d,tep)
	if not b: return null
	var a := Image.new()
	var ma := a.load_webp_from_buffer(b) if b.slice(0,4).get_string_from_ascii()=="RIFF" else a.load_png_from_buffer(b)
	if ma!=OK or a.get_width()>TRAN.anh or a.get_height()>TRAN.anh or not mang(d.get("co"),2) or Vector2i(d.co[0],d.co[1])!=a.get_size():
		tu_choi(ten,"ảnh hỏng hoặc sai cỡ")
		return null
	if d.get("mipmap")==true: a.generate_mipmaps()
	return ImageTexture.create_from_image(a)

func nap_vat_lieu(ten:String,d:Dictionary,anh:Dictionary,tep:Dictionary) -> Dictionary:
	var b := lay_tep(td(d.get("shader")),tep)
	if not b or not anh.has(d.get("hinh")):
		tu_choi(ten,"thiếu shader hoặc ảnh")
		return {}
	var chen := ""
	for x in d.get("bien_the",[]) if d.get("bien_the") is Array else []:
		if str(x).is_valid_ascii_identifier(): chen += "\n#define %s"%x
	var ma := b.get_string_from_utf8()
	var dau := ma.find(";")+1       # sau dòng shader_type
	var vl := ShaderMaterial.new()
	vl.shader = dich(ma.insert(dau,chen))
	if not vl.shader:
		tu_choi(ten,"shader không biên dịch được")
		return {}
	var gio := []
	var dh := td(d.get("dong_ho"))
	if dh and dh.get("uniform") is String and so(dh.get("chu_ky"),0.01,3600): gio = [dh.uniform,float(dh.chu_ky)]
	var co_mang := {}               # vec4 ten[n] -> n
	var tim := RegEx.create_from_string("uniform\\s+vec4\\s+(\\w+)\\s*\\[\\s*(\\d+)\\s*\\]")
	for k in tim.search_all(ma): co_mang[k.get_string(1)] = int(k.get_string(2))
	var bang := td(d.get("uniform"))
	for u in vl.shader.get_shader_uniform_list():
		if u.name=="da_dich_" or gio and u.name==gio[0]: continue
		var x := td(bang.get(u.name))
		var v = x.get("gia_tri")
		var ra = null
		if x.get("kieu")=="anh":
			if u.type==TYPE_OBJECT and v is String: ra = anh.get(v)
		elif KIEU.has(x.get("kieu")) and KIEU[x.kieu][0]==u.type:
			if x.kieu=="float":
				if so(v,-1e7,1e7): ra = float(v)
			elif x.kieu=="vec4":
				if mang(v,4): ra = Vector4(v[0],v[1],v[2],v[3])
			elif v is Array and v.size()==co_mang.get(u.name,-1) and v.all(mang.bind(4)):
				ra = PackedVector4Array(v.map(func(o): return Vector4(o[0],o[1],o[2],o[3])))
		if ra==null:
			tu_choi(ten,"uniform %s thiếu hoặc sai kiểu, sai số lượng"%u.name)
			return {}
		vl.set_shader_parameter(u.name,ra)
	return {"vl":vl,"hinh":anh[d.hinh],"gio":gio}

# Dịch shader dạng chữ, trả về null nếu sai cú pháp. Godot không trả lỗi, nên gài một uniform rồi xem nó có trong danh sách không.
static func dich(ma:String) -> Shader:
	var s := Shader.new()
	s.code = ma+"\nuniform float da_dich_;\n"
	return s if s.get_shader_uniform_list().any(func(u): return u.name=="da_dich_") else null

func nap_muc(ten:String,d:Dictionary,tep:Dictionary) -> Dictionary:
	var vung := []
	for v in d.get("vung",[]) if d.get("vung") is Array else []:
		if mang(v,4): vung.append(Rect2(v[0],v[1],v[2],v[3]))
	if not vung or not vat_lieu.has(d.get("vat_lieu")) or not so(d.get("ma"),0,1) or not so(d.get("co"),0.001,100) or not so(d.get("nang"),-1e4,1e4) or not so(d.get("hien"),0,60):
		tu_choi(ten,"thiếu vật liệu hoặc sai số liệu")
		return {}
	var b := lay_tep(td(d.get("luoi")),tep)
	var luoi := nap_luoi(ten,b)
	if not luoi: return {}
	return {"gom":o_gom(b,vat_lieu[d.vat_lieu].hinh.get_size()) if d.get("gom")==true else [],"luoi":luoi,"vat_lieu":d.vat_lieu,"ma":float(d.ma),"co":float(d.co),"nang":float(d.nang),"hien":float(d.hien),"vung":vung}

# Lưới một ô: [ô vẽ, ô trong ảnh tính theo px]. Khác bốn đỉnh theo thứ tự trên trái, trên phải, dưới phải, dưới trái thì trả rỗng, vẽ bằng lưới.
func o_gom(b:PackedByteArray,co_anh:Vector2) -> Array:
	if b.decode_u32(4)!=4: return []
	var v := b.slice(28,92).to_vector2_array()
	for i in [0,4]:
		if v[i].x!=v[i+3].x or v[i].y!=v[i+1].y or v[i+2]!=Vector2(v[i+1].x,v[i+3].y): return []
	return [Rect2(v[0],v[2]-v[0]),Rect2(v[4]*co_anh,(v[6]-v[4])*co_anh)]

# Tệp lưới, little-endian: dấu, số đỉnh, số chỉ số, hộp bao (x, y, rộng, cao); rồi lần lượt cả mảng đỉnh vec2, UV vec2, CUSTOM0 vec4,
# CUSTOM1 vec4 (float 32 bit), chỉ số (int 32 bit).
func nap_luoi(ten:String,b:PackedByteArray) -> ArrayMesh:
	var n := b.decode_u32(4) if b.size()>=28 else 0
	var k := b.decode_u32(8) if n else 0
	if n<3 or n>TRAN.dinh or k<3 or k>TRAN.chi_so or k%3 or b.decode_u32(0)!=DAU_LUOI or b.size()!=28+n*48+k*4:
		tu_choi(ten,"lưới sai định dạng")
		return null
	var hop := b.slice(12,28).to_float32_array()
	var chi_so := b.slice(28+n*48).to_int32_array()
	var xep := chi_so.duplicate()
	xep.sort()
	if xep[0]<0 or xep[-1]>=n or not mang(Array(hop),4) or hop[2]<=0 or hop[3]<=0:
		tu_choi(ten,"lưới có chỉ số vượt số đỉnh hoặc sai hộp bao")
		return null
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = b.slice(28,28+n*8).to_vector2_array()
	m[Mesh.ARRAY_TEX_UV] = b.slice(28+n*8,28+n*16).to_vector2_array()
	m[Mesh.ARRAY_CUSTOM0] = b.slice(28+n*16,28+n*32).to_float32_array()
	m[Mesh.ARRAY_CUSTOM1] = b.slice(28+n*32,28+n*48).to_float32_array()
	m[Mesh.ARRAY_INDEX] = chi_so
	var ra := ArrayMesh.new()
	ra.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,m,[],{},(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)|Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	ra.custom_aabb = AABB(Vector3(hop[0],hop[1],0),Vector3(hop[2],hop[3],1))
	return ra
