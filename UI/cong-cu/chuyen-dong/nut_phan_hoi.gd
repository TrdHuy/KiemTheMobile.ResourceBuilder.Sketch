extends Node
# Phản hồi khi chạm cho mọi nút (KiemTheMobile#416): lún, vệt loang từ chỗ chạm, ánh kim chạy viền khi nhả đúng, lắc khi không bấm được.
# Mỗi nút đang chạy mượn một trong SO_O vật liệu có sẵn và trả lại khi xong. Bấm liên tục thì dùng lại chính ô đó, không tạo node hay tween.
# Chỉ đổi hình vẽ: bố cục, vùng chạm, `scale`, `modulate` của nút giữ nguyên. Cách gắn: README.md cùng thư mục.
const SO_O := 8
const DANG := {"vuong":0.24,"tron":1.0,"thoi":-1.0}          # góc bo so với nửa cạnh ngắn, âm là hình thoi

var so:Dictionary                                            # chuyen-dong.json, bảng ngoài đổi số thì lần bấm sau theo ngay
var phat := func(_ten:String): pass
var rung := func(_ms:int): pass
var kho:Array[ShaderMaterial] = []                           # vật liệu đang rảnh
var chay:Array[Dictionary] = []
var rieng := {}                                              # nút đang bật -> vật liệu giữ riêng
var khuon:ShaderMaterial

func nap(shader:Shader,vet:Texture2D,thong_so:Dictionary):
	so = thong_so
	khuon = ShaderMaterial.new()
	khuon.shader = shader
	khuon.set_shader_parameter("vet",vet)
	for i in SO_O:
		kho.append(khuon.duplicate())
	set_process(false)

# loai: khóa trong so.nut. dang: khóa của DANG. Nút trong suốt đặt trên hình thì ghi hình vào meta "picture".
func gan(nut:BaseButton,loai:String,dang:="vuong"):
	nut.set_meta("loai",loai)
	nut.set_meta("dang",dang)
	nut.button_down.connect(bam.bind(nut))
	nut.pressed.connect(nha.bind(nut,true))                      # pressed tới trước button_up
	nut.button_up.connect(nha.bind(nut,false))
	nut.gui_input.connect(cham_nut_mo.bind(nut))

# Nút mờ không phát tín hiệu nào của nút, chỉ còn gui_input.
func cham_nut_mo(su_kien:InputEvent,nut:BaseButton):
	if nut.disabled and su_kien is InputEventMouseButton and su_kien.pressed and su_kien.button_index==MOUSE_BUTTON_LEFT:
		tu_choi(nut)

static func hinh_cua(nut:Control) -> Control:
	return nut.get_meta("picture",nut)

func dong_cua(hinh:Control) -> Dictionary:
	for dong in chay:
		if dong.hinh==hinh:
			return dong
	return {}

func bat_dau(hinh:Control,loai:String,dang:String,cham:Vector2) -> Dictionary:
	var dong := dong_cua(hinh)
	if not dong:
		if not rieng.has(hinh) and (not kho or hinh.material):    # hết ô, hoặc hình đang có vật liệu của màn khác
			if chay.size()>=SO_O:
				tra(chay[0])
			if not kho or hinh.material:
				return {}
		dong = {"hinh":hinh,"vl":rieng[hinh] if rieng.has(hinh) else kho.pop_back(),"lun":0.0}
		hinh.material = dong.vl
		chay.append(dong)
	dong.merge({"loai":loai,"cham":cham,"giu":false,"t":0.0,"nha":0.0,"tu":dong.lun,"dung":false,"lac":0.0,"nhanh":1.0},true)
	mac(dong.vl,loai,dang,hinh)
	set_process(true)
	return dong

func mac(vl:ShaderMaterial,loai:String,dang:String,hinh:Control):
	var kieu:Dictionary = so.nut[loai]
	var mau := Color(kieu.mau)
	mau.a = minf(1.0,kieu.dam*so.chung.cuong_do)
	var anh := Color(kieu.anh)
	anh.a = kieu.sang*so.chung.do_sang
	vl.set_shader_parameter("mau",mau)
	vl.set_shader_parameter("anh",anh)
	vl.set_shader_parameter("cong",kieu.cong)
	vl.set_shader_parameter("than",kieu.than)
	var ti:float = hinh.get_global_transform().get_scale().x
	vl.set_shader_parameter("bo",DANG[dang]*minf(hinh.size.x,hinh.size.y)*0.5*ti)

func bam(nut:BaseButton):
	var hinh := hinh_cua(nut)
	var dong := bat_dau(hinh,nut.get_meta("loai"),nut.get_meta("dang"),nut.get_meta("cham",hinh.get_local_mouse_position()))
	if dong:
		dong.giu = true
	rung.call(so.chung.rung_ms)
	if not so.chung.am_khi_nha:
		phat.call(so.nut[nut.get_meta("loai")].am)

# duoc: nhả ngay trên nút. Kéo ra ngoài, cử chỉ cuộn hay nút bị ẩn thì false: vệt loang tan nhanh, không có ánh kim.
func nha(nut:BaseButton,duoc:bool):
	var dong := dong_cua(hinh_cua(nut))
	if dong and dong.giu:
		dong.giu = false
		dong.dung = duoc
		dong.nha = 0.0
		dong.tu = maxf(dong.lun,0.6) if duoc else dong.lun       # chạm thật nhanh vẫn thấy nút nhún
		dong.nhanh = 1.0 if duoc else 3.0
		if duoc and so.chung.am_khi_nha:
			phat.call(so.nut[dong.loai].am)

func tu_choi(nut:BaseButton):
	var hinh := hinh_cua(nut)
	var dong := bat_dau(hinh,"loi",nut.get_meta("dang","vuong"),hinh.get_local_mouse_position())
	if dong:
		dong.lac = 1.0
	phat.call(so.nut.loi.am)

# Ánh kim không do chạm: phần thưởng, ô vừa có đồ. Hình phải tự vẽ (không phải nút chứa).
func anh_kim(hinh:Control,loai:="thuong",dang:="vuong"):
	var dong := bat_dau(hinh,loai,dang,hinh.size/2)
	if dong:
		dong.dung = true
		dong.tu = -0.7                                           # phồng nhẹ thay vì lún

# Viền sáng chạy chậm khi đang bật. Thời gian chạy trong shader nên không tốn CPU.
func bat(nut:BaseButton,mo:bool):
	var hinh := hinh_cua(nut)
	if mo==rieng.has(hinh):
		return
	var dong := dong_cua(hinh)
	if dong:
		tra(dong)
	if mo:
		rieng[hinh] = khuon.duplicate()
		hinh.material = rieng[hinh]
		mac(rieng[hinh],nut.get_meta("loai"),nut.get_meta("dang"),hinh)
		rieng[hinh].set_shader_parameter("bat",1.0)
		dat_cho(rieng[hinh],hinh)
	else:
		hinh.material = null
		rieng.erase(hinh)

func dat_cho(vl:ShaderMaterial,hinh:Control):
	var o := hinh.get_global_rect()
	vl.set_shader_parameter("o",Vector4(o.position.x,o.position.y,o.size.x,o.size.y))

func _process(delta:float):
	var chung:Dictionary = so.chung
	var ms := delta*1000.0
	for i in range(chay.size()-1,-1,-1):
		var dong := chay[i]
		if not is_instance_valid(dong.hinh) or not dong.hinh.is_visible_in_tree():
			tra(dong)
			continue
		dong.t += ms*dong.nhanh
		var x := 1.0
		if dong.giu:
			var vao := minf(1.0,dong.t/chung.nhan_ms)
			dong.lun = maxf(dong.lun,1.0-(1.0-vao)*(1.0-vao))
		else:
			dong.nha += ms
			x = minf(1.0,dong.nha/chung.hoi_ms)
			dong.lun = dong.tu*(1.0-x)*(1.0-x)*(cos(x*TAU*0.8) if dong.dung else 1.0)
		dong.lac = maxf(0.0,dong.lac-ms/320.0)
		var loang := minf(1.0,dong.t/chung.loang_ms)
		var quet := minf(1.0,dong.nha/chung.quet_ms) if dong.dung else 1.0
		if not dong.giu and x>=1.0 and loang>=1.0 and quet>=1.0 and dong.lac<=0.0:
			tra(dong)
			continue
		ve(dong,loang,quet)
	if not chay:
		set_process(false)

func ve(dong:Dictionary,loang:float,quet:float):
	var hinh:Control = dong.hinh
	var vl:ShaderMaterial = dong.vl
	dat_cho(vl,hinh)
	var yen:bool = so.chung.giam_chuyen_dong
	vl.set_shader_parameter("cham",hinh.get_global_transform()*dong.cham)
	vl.set_shader_parameter("giu",maxf(0.0,dong.lun)*(1.0 if so.nut[dong.loai].cong else 0.5)*so.chung.do_sang)
	vl.set_shader_parameter("loang",1.0 if yen else loang)
	vl.set_shader_parameter("quet",1.0 if yen else quet)
	var dai := maxf(1.0,maxf(hinh.size.x,hinh.size.y))
	var co := 0.0 if yen else minf(so.chung.co,so.chung.co_toi_da_px/dai)
	hinh.offset_transform_enabled = true
	hinh.offset_transform_visual_only = true
	hinh.offset_transform_pivot_ratio = Vector2(0.5,0.5)
	hinh.offset_transform_scale = Vector2.ONE*(1.0-co*dong.lun)
	hinh.offset_transform_position.x = 0.0 if yen else sin(dong.lac*TAU*2.5)*dong.lac*5.0

func tra(dong:Dictionary):
	chay.erase(dong)
	if is_instance_valid(dong.hinh):
		dong.hinh.offset_transform_enabled = false
		dong.hinh.offset_transform_position = Vector2.ZERO
		if rieng.has(dong.hinh):
			dong.vl.set_shader_parameter("giu",0.0)
			dong.vl.set_shader_parameter("loang",1.0)
			dong.vl.set_shader_parameter("quet",1.0)
			return
		dong.hinh.material = null
	else:
		rieng.erase(dong.hinh)
	if kho.size()<SO_O and dong.vl not in rieng.values():
		kho.append(dong.vl)
