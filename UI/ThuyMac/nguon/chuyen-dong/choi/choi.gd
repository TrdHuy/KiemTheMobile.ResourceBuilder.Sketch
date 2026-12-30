extends Control
# Trang thử chuyển động và âm thanh của giao diện (KiemTheMobile#416). Màn chính dựng bằng hình thật của bộ, hiệu ứng là các tệp
# trong hieu-ung/ sẽ chép sang ktmcli. Phần "Trong game" chạy nguyên button_audio.gd và skill_slot.gd của ktmcli để so.
const BoHinh = preload("bo_hinh.gd")
const NutKyNang = preload("nut_ky_nang.gd")
const Bang = preload("bang.gd")
const PhanHoi = preload("hieu-ung/nut_phan_hoi.gd")
const Hien = preload("hieu-ung/hien_muc.gd")
const Am = preload("hieu-ung/am_giao_dien.gd")
const Thanh = preload("hieu-ung/thanh_tre.gd")
const NutCu = preload("client/button_audio.gd")
const KyNangCu = preload("client/skill_slot.gd")
const Can = preload("client/stick.gd")
const KHUNG := Vector2(2230,1080)
const DO_TRE := 0.06                                         # giả lập server nhận chiêu sau bấy nhiêu giây
# Chiêu: hình, giây hồi, nội lực tốn. Chỗ đặt theo HUB, ARC, STEP của skill_bar.gd.
const CHIEU := [["ky-nang/313-1",0.0,0.0],["ky-nang/331-1",3.0,0.1],["ky-nang/319-1",6.0,0.16],["ky-nang/345-1",12.0,0.25],["ky-nang/367-1",0.0,0.0],["ky-nang/317-1",0.0,0.0]]
const DOI := 5                                               # nút vòng sáng: bật, tắt

var bo := BoHinh.new()
var so:Dictionary
var khung := Control.new()
var nen := TextureRect.new()
var cho_dat := []                                            # [node, neo, Rect2]
var phan_hoi := PhanHoi.new()
var hien := Hien.new()
var am := Am.new()
var nut_cu := NutCu.new()
var trong_game := false                                      # đang xem hiệu ứng hiện có trong game
var nuts := []                                               # mọi BaseButton có hiệu ứng
var o_ky_nang := []                                          # {moi, cu, tam, r, con, tong}
var ngon := {}                                               # ngón tay -> số ô kỹ năng, "can" hoặc BaseButton
var can := Can.new()
var can_tam := Vector2.ZERO
var can_keo := Vector2.ZERO
var mau := 1.0
var noi := 1.0
var ruot := {}                                               # "mau"/"noi" -> [ruột, lớp phủ, chữ, tối đa]
var danh_tiep := 0.0
var tu_danh := {"pk":false,"train":false}
var cua_so:Control
var chu_cua_so:Label
var tab := []
var thong_bao:Control
var chu_thong_bao:Label
var o_thuong:Panel
var hinh_thuong:TextureRect
var luot_bao := 0
var nhiem_vu:Control
var tien_do:Label
var con_dau:TextureRect
var bang:Bang
var chan := []                                               # vùng che màn chính, chạm vào đó không ra chiêu
var js

func _ready():
	so = JSON.parse_string(FileAccess.get_file_as_string("res://du-lieu/chuyen-dong.json"))
	var cat = cat_giu("doc")
	if cat is Dictionary:
		so.chung.merge(cat,true)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Input.emulate_touch_from_mouse = true                        # máy tính có màn cảm ứng thì Godot tự tắt, chuột sẽ không ra chiêu được
	nen.texture = bo.image("nen")
	nen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	nen.mouse_filter = MOUSE_FILTER_IGNORE
	nen.set_anchors_preset(PRESET_FULL_RECT)
	add_child(nen)
	khung.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(khung)
	var vet := bo.image("vet-muc")
	add_child(am)
	am.nap(JSON.parse_string(FileAccess.get_file_as_string("res://du-lieu/am.json")).am,func(tep): return BoHinh.tieng(tep.get_basename()),so)
	add_child(phan_hoi)
	phan_hoi.nap(load("res://hieu-ung/nut.gdshader"),vet,so)
	phan_hoi.phat = am.phat
	phan_hoi.rung = rung
	add_child(hien)
	hien.nap(load("res://hieu-ung/muc-loang.gdshader"),vet,so)
	hien.phat = am.phat
	dung_nhan_vat()
	dung_khung_vai(vet)
	dung_nhiem_vu()
	dung_menu()
	dung_duoi()
	dung_ky_nang(vet)
	dung_cua_so()
	dung_thong_bao()
	bang = Bang.new()
	bang.dung(self)
	khung.add_child(bang)
	neo(bang,"cb",Rect2(-345,-890,680,730))
	resized.connect(xep)
	xep()
	if OS.has_feature("web"):
		js = JavaScriptBridge.create_callback(goi_tu_js)
		JavaScriptBridge.get_interface("window").choi = js

# --- dựng ---

func neo(node:Node,cho:String,o:Rect2) -> Node:
	cho_dat.append([node,cho,o])
	return node

func xep():
	var f := minf(size.x/KHUNG.x,size.y/KHUNG.y)
	khung.scale = Vector2.ONE*f
	khung.size = size/f
	var w := khung.size
	for dong in cho_dat:
		var goc := Vector2({"l":0.0,"c":w.x/2,"r":w.x}[dong[1][0]],{"t":0.0,"c":w.y/2,"b":w.y}[dong[1][1]])
		dong[0].position = goc+dong[2].position
		if dong[0] is Control and dong[2].has_area():
			dong[0].size = dong[2].size
	for i in o_ky_nang.size():
		var o:Dictionary = o_ky_nang[i]
		var tam := w-Vector2(368,221)
		if i:
			tam += Vector2.LEFT.rotated((i-1)*0.61)*250.0
		o.tam = tam
		o.moi.position = tam
		o.cu.position = tam
	ve_can()

func hinh(key:String,cho:String,o:Rect2,cha:Node=khung) -> TextureRect:
	var node := TextureRect.new()
	node.texture = bo.image(key)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = MOUSE_FILTER_IGNORE
	return them(node,cho,o,cha)

func tam(key:String,cho:String,o:Rect2,ti:=0.0,cha:Node=khung) -> Panel:
	var node := Panel.new()
	node.add_theme_stylebox_override("panel",bo.box(key,ti))
	node.mouse_filter = MOUSE_FILTER_IGNORE
	return them(node,cho,o,cha)

func them(node:Control,cho:String,o:Rect2,cha:Node) -> Control:
	cha.add_child(node)
	if cha==khung:
		return neo(node,cho,o)
	node.position = o.position
	node.size = o.size
	return node

func chu(loi:String,cho:String,o:Rect2,co:int,mau_chu:=BoHinh.KEM,vien:=6,can_ngang:=HORIZONTAL_ALIGNMENT_CENTER,cha:Node=khung) -> Label:
	var node := Label.new()
	node.text = loi
	node.add_theme_font_override("font",bo.noi_dung)
	node.add_theme_font_size_override("font_size",co)
	node.add_theme_color_override("font_color",mau_chu)
	node.add_theme_constant_override("outline_size",vien)
	node.add_theme_color_override("font_outline_color",BoHinh.VIEN)
	node.horizontal_alignment = can_ngang
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter = MOUSE_FILTER_IGNORE
	return them(node,cho,o,cha)

# Nút chỉ có hình. loai: khóa trong chuyen-dong.json.
func nut_hinh(key:String,cho:String,o:Rect2,loai:String,dang:String,viec:Callable,cha:Node=khung) -> TextureButton:
	var nut := TextureButton.new()
	nut.texture_normal = bo.image(key)
	nut.ignore_texture_size = true
	nut.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	nut.pressed.connect(viec)
	gan(nut,loai,dang)
	return them(nut,cho,o,cha)

func nut_chu(key:String,loi:String,cho:String,o:Rect2,loai:String,viec:Callable,co:=34,mau_chu:=BoHinh.KEM,ti:=0.0,cha:Node=khung) -> Button:
	var nut := Button.new()
	nut.text = loi
	nut.add_theme_font_override("font",bo.tieu_de)
	nut.add_theme_font_size_override("font_size",co)
	for ten in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		nut.add_theme_color_override(ten,mau_chu)
	nut.add_theme_color_override("font_disabled_color",Color("d8d4c8"))
	nut.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	mac(nut,key,ti)
	nut.pressed.connect(viec)
	gan(nut,loai,"vuong")
	return them(nut,cho,o,cha)

func mac(nut:Button,key:String,ti:=0.0):
	for the in ["normal","hover","pressed","hover_pressed","disabled"]:
		nut.add_theme_stylebox_override(the,bo.box(key,ti))

# Mỗi nút nghe một trong hai bộ hiệu ứng, theo nút so sánh trên bảng.
func gan(nut:BaseButton,loai:String,dang:String):
	nut.focus_mode = FOCUS_NONE
	phan_hoi.gan(nut,loai,dang)
	nuts.append(nut)

func doi_bo(cu:bool):
	trong_game = cu
	for nut in nuts:
		doi_tin_hieu(nut,nut.button_down,phan_hoi.bam.bind(nut),nut_cu.press.bind(nut))
		doi_tin_hieu(nut,nut.pressed,phan_hoi.nha.bind(nut,true),nut_cu.finish.bind(nut,true))
		doi_tin_hieu(nut,nut.button_up,phan_hoi.nha.bind(nut,false),nut_cu.finish.bind(nut,false))
		if nut.get_meta("bat",false):
			phan_hoi.bat(nut,not cu)
	for o in o_ky_nang:
		o.moi.visible = not cu
		o.moi.lop.nghi()
		o.cu.reset()
		if cu:
			o.cu.show_look(o.dang)
	ve_ky_nang()
	for khoa in ruot:
		ruot[khoa][1].yen()

func doi_tin_hieu(_nut:BaseButton,tin:Signal,moi:Callable,cu:Callable):
	for cap in [[moi,not trong_game],[cu,trong_game]]:
		if tin.is_connected(cap[0])!=cap[1]:
			if cap[1]:
				tin.connect(cap[0])
			else:
				tin.disconnect(cap[0])

func dung_nhan_vat():
	hinh("nguoi","cc",Rect2(-52,-74,104,190))
	chu("Tiêu Dao Khách","cc",Rect2(-150,-128,300,40),30,Color("7dffb0"))

func dung_khung_vai(vet:Texture2D):
	hinh("hud/nen_vai","lt",Rect2(196,14,600,240))
	var dia := hinh("chan-dung/Male_1","lt",Rect2(67,38,190,190))
	var vong := bo.around("hud/khung_chan_dung",Vector2(162,133),190)
	hinh("hud/khung_chan_dung","lt",vong)
	var mat := nut_hinh("trong","lt",Rect2(67,38,190,190),"menu","tron",func(): mo_cua_so("Nhân Vật"))
	mat.set_meta("picture",dia)
	chu("Tiêu Dao Khách","lt",Rect2(276,26,330,50),36,BoHinh.KEM,8,HORIZONTAL_ALIGNMENT_LEFT)
	var hang := [["mau","Sinh lực","hud/ruot_mau",23609],["noi","Nội lực","hud/ruot_noi",3862],["the","Thể lực","hud/ruot_the",1006]]
	for i in 3:
		var y := 76.0+i*48
		chu(hang[i][1],"lt",Rect2(341,y,200,40),25,BoHinh.MUC,0,HORIZONTAL_ALIGNMENT_LEFT)
		var so_chu := chu("%s / %s"%[nghin(hang[i][3]),nghin(hang[i][3])],"lt",Rect2(480,y,253,40),25,BoHinh.MUC,0,HORIZONTAL_ALIGNMENT_RIGHT)
		var o := Rect2(341,y+37,392,15)
		var day := Panel.new()
		day.add_theme_stylebox_override("panel",bo.ruot(hang[i][2],o.size.x))
		day.mouse_filter = MOUSE_FILTER_IGNORE
		var toi := ColorRect.new()
		toi.color = Color(0.13,0.14,0.15,0.75)
		toi.mouse_filter = MOUSE_FILTER_IGNORE
		them(toi,"lt",o.grow_individual(-5,-4,-5,-4),khung)
		them(day,"lt",o,khung)
		var phu := Thanh.new()
		them(phu,"lt",o.grow_individual(0,1,0,1),khung)
		phu.nap(load("res://hieu-ung/thanh.gdshader"),vet,so,i==0)
		ruot[hang[i][0]] = [day,phu,so_chu,hang[i][3],o.size.x]
	tam("chung/nhan_nho","lt",Rect2(76,236,174,48))
	chu("Cấp 180","lt",Rect2(76,236,174,46),30)
	nut_chu("chung/nhan_nho","Đội ngũ","lt",Rect2(268,238,160,48),"menu",func(): mo_cua_so("Đội Ngũ"),28)
	for i in 3:
		hinh("ky-nang/"+["1-1","13-1","24-1"][i],"lt",Rect2(520+i*66,226,50,50))

func nghin(so_luong:float) -> String:
	var loi := str(roundi(so_luong))
	return loi.insert(loi.length()-3,".") if loi.length()>3 else loi

func dung_nhiem_vu():
	nhiem_vu = Control.new()
	nhiem_vu.mouse_filter = MOUSE_FILTER_IGNORE
	them(nhiem_vu,"lt",Rect2(56,330,400,276),khung)
	tam("hud/bang_nhiem_vu","",Rect2(0,0,400,276),0.36,nhiem_vu)
	tam("chung/bien_tieu_de","",Rect2(62,-24,276,50),0.0,nhiem_vu)
	chu("Nhiệm Vụ","",Rect2(62,-24,276,48),30,BoHinh.KEM,4,HORIZONTAL_ALIGNMENT_CENTER,nhiem_vu)
	chu("[Chính] Mang Ngân Phiếu Về\nCho Bất Động","",Rect2(26,34,350,76),26,Color("ffe65c"),8,HORIZONTAL_ALIGNMENT_LEFT,nhiem_vu)
	chu("Đem [Ngân phiếu] tới cho [Bất\nĐộng Tiên Sinh] ở Tân thủ thôn.","",Rect2(34,122,340,76),25,BoHinh.MUC,0,HORIZONTAL_ALIGNMENT_LEFT,nhiem_vu)
	tien_do = chu("Tiến độ: 0/1","",Rect2(200,212,174,40),26,Color("a03a00"),0,HORIZONTAL_ALIGNMENT_RIGHT,nhiem_vu)
	con_dau = hinh("dau_an","",Rect2(196,72,172,172),nhiem_vu)
	con_dau.hide()
	var gap := [false]
	var thu := nut_hinh("hud/nut_thu_gon","lt",Rect2(461,306,58,58),"menu","tron",func():
		gap[0] = not gap[0]
		if gap[0]:
			hien.tan(nhiem_vu,"thong_bao",Rect2(-30,-30,460,320))
		else:
			hien.hien(nhiem_vu,"thong_bao",Rect2(-30,-30,460,320)))
	thu.set_meta("ten","thu_gon")
	var the := []
	for i in 2:
		var viec := func():
			for j in 2:
				mac(the[j],"hud/the_muc_chon" if j==i else "hud/the_muc",0.4)
				doi_mau(the[j],BoHinh.MUC if j==i else BoHinh.KEM)
		the.append(nut_chu("hud/the_muc_chon" if i==0 else "hud/the_muc",["NV","Tổ\nĐội"][i],"lt",Rect2(460,376+i*114,62,106),"tab",viec,28,BoHinh.MUC if i==0 else BoHinh.KEM,0.4))

func doi_mau(nut:Button,mau_chu:Color):
	for ten in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		nut.add_theme_color_override(ten,mau_chu)

func dung_menu():
	var ten := [["cn_hoat_dong","Hoạt động",720,100],["cn_quay_so","Quay sò",578,100],["cn_xep_hang","Xếp hạng",435,100],
		["cn_nap_dau","Quà nạp đầu",863,244],["cn_phuc_loi","Phúc lợi",720,244],["cn_chuc_phuc","Chúc phúc",578,244],["cn_cua_hang","Cửa hàng",435,244]]
	for dong in ten:
		nut_hinh("hud/"+dong[0],"rt",Rect2(-dong[2]-54,dong[3]-56,108,112),"menu","tron",func(): mo_cua_so(dong[1]))
		chu(dong[1],"rt",Rect2(-dong[2]-80,dong[3]+44,160,40),25)
	hinh("nen_ban_do","rt",Rect2(-286,42,240,188)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tam("hud/khung_ban_do","rt",Rect2(-300,24,268,224),0.5)
	hinh("hud/nen_ten_ban_do","rt",Rect2(-326,250,312,104))
	chu("Làng Bến Trúc","rt",Rect2(-326,254,312,44),30)
	chu("(344,329)","rt",Rect2(-326,300,312,40),26,BoHinh.MUC,0)

func dung_duoi():
	khung.add_child(can)
	var hang := [["nut_ngoi","Tu Luyện",91],["nut_hao_huu","Hảo Hữu",230],["nut_bang_hoi","Bang Hội",369],["nut_gan","Gần",509]]
	for dong in hang:
		nut_hinh("hud/"+dong[0],"lb",Rect2(dong[2]-52,-122,104,104),"menu","thoi",func(): mo_cua_so(dong[1]))
		chu(dong[1],"lb",Rect2(dong[2]-75,-44,150,38),25)
	var khoa_di := nut_hinh("hud/nut_khoa_di_chuyen","lb",Rect2(642,-260,96,96),"bat","thoi",func(): pass)
	khoa_di.pressed.connect(func(): lat(khoa_di))
	nut_hinh("hud/nut_chat","lb",Rect2(642,-135,96,96),"menu","thoi",func(): bao("Đã mở khung chat"))
	tam("hud/bang_chat","cb",Rect2(-355,-150,736,124),0.62)
	for i in 3:
		chu("[Hệ thống]:  Nhận được 1125 Kinh nghiệm","cb",Rect2(-320,-144+i*37,640,38),26,[Color("c9a0ff"),BoHinh.KEM,Color("ffe07a")][i],5,HORIZONTAL_ALIGNMENT_LEFT)
	# cột Auto PK, Auto Train, Quái: chỗ đặt theo skill_bar.gd
	for dong in [["pk","Auto\nPK","hud/bt_auto_pk",268],["train","Auto\nTrain","hud/bt_auto_train",181],["quai","Quái","hud/bt_quai",94]]:
		var o := Rect2(-180,-dong[3]-37,146,74)
		var nut := nut_chu("chung/nut_nho",dong[1],"rb",o,"bat",func(): pass,26,BoHinh.KEM,0.3)
		nut.icon = bo.image(dong[2])
		nut.expand_icon = true
		nut.add_theme_constant_override("icon_max_width",54)
		nut.pressed.connect(func():
			if dong[0]=="quai":
				bao("Mục tiêu: Quái")
				return
			lat(nut)
			tu_danh[dong[0]] = nut.get_meta("bat")
			mac(nut,"chung/nut_chinh" if nut.get_meta("bat") else "chung/nut_nho",0.0 if nut.get_meta("bat") else 0.3))
	nut_hinh("hud/nut_khinh_cong","rb",Rect2(-657,-564,96,96),"ngoc","thoi",func(): pass)
	nut_hinh("hud/nut_len_ngua","rb",Rect2(-756,-442,96,96),"ngoc","thoi",func(): bao("Không thể cưỡi ngựa lúc này"))
	nut_hinh("hud/nut_doi_ky_nang","rb",Rect2(-795,-289,96,96),"ngoc","thoi",func(): pass)
	nut_hinh("hud/cn_menu","rb",Rect2(-128,-660,104,104),"menu","tron",func(): mo_cua_so("Hành Trang"))

# Nút bật, tắt. Bật thì viền sáng chạy chậm.
func lat(nut:BaseButton):
	var mo:bool = not nut.get_meta("bat",false)
	nut.set_meta("bat",mo)
	if not trong_game:
		phan_hoi.bat(nut,mo)

func dung_ky_nang(vet:Texture2D):
	nut_cu.name = "nut_cu"
	var shader:Shader = load("res://hieu-ung/ky-nang.gdshader")
	for i in CHIEU.size():
		var co := 196.0 if i==0 else 108.0
		var vong := "hud/vong_ky_nang" if i==0 else "hud/vong_phu"
		var moi := NutKyNang.new()
		khung.add_child(moi)
		moi.dung(bo,CHIEU[i][0],vong,co,shader,vet,so,i==0)
		moi.lop.phat = am.phat
		var cu := KyNangCu.new()
		cu.kit = bo
		khung.add_child(cu)
		o_ky_nang.append({"moi":moi,"cu":cu,"tam":Vector2.ZERO,"r":co*0.6,"con":0.0,"khoa":i==4,"bat":false,
			"dang":{"picture":bo.image(CHIEU[i][0]),"ring":vong,"extent":co}})
	ve_ky_nang()

func dung_cua_so():
	cua_so = Control.new()
	cua_so.mouse_filter = MOUSE_FILTER_STOP
	them(cua_so,"cc",Rect2(-560,-400,1120,730),khung)
	cua_so.set_meta("rong",true)
	var giay := hinh("chung/nen","",Rect2(20,24,1080,694),cua_so)
	giay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	giay.clip_contents = true
	tam("chung/khung","",Rect2(0,0,1120,730),0.5,cua_so)
	tam("chung/bien_tieu_de","",Rect2(330,-20,460,82),0.0,cua_so)
	chu_cua_so = chu("Hành Trang","",Rect2(330,-20,460,78),44,BoHinh.KEM,4,HORIZONTAL_ALIGNMENT_CENTER,cua_so)
	hinh("chung/day_treo","",Rect2(-14,82,46,168),cua_so)
	nut_hinh("chung/nut_dong","",Rect2(1056,-8,72,72),"son","tron",dong_cua_so,cua_so)
	for i in 4:
		var viec := func():
			for j in 4:
				mac(tab[j],"chung/tab_ngang_chon" if j==i else "chung/tab_ngang")
				doi_mau(tab[j],BoHinh.MUC if j==i else BoHinh.KEM)
				tab[j].add_theme_constant_override("outline_size",0 if j==i else 6)
		tab.append(nut_chu("chung/tab_ngang_chon" if i==0 else "chung/tab_ngang",["Toàn Bộ","Trang Bị","Vật Phẩm","Nguyên Liệu"][i],"",
			Rect2(76+i*244,92,236,62),"tab",viec,30,BoHinh.MUC if i==0 else BoHinh.KEM,0.0,cua_so))
	var hang := ["o_thuong","o_tot","o_hiem","o_tran_quy","o_tuyet_pham"]
	for i in 10:
		var o := Rect2(120+i%5*184,186+floori(i/5.0)*178,144,144)
		var vien := nut_chu("chung/"+hang[i%5],"","",o,"o",func(): pass,20,BoHinh.KEM,0.6,cua_so)
		if i<8:
			hinh("vat-pham/"+Bang.VAT_PHAM[i%Bang.VAT_PHAM.size()],"",Rect2(22,22,100,100),vien)
	var viec_nut := [["chung/nut_chinh","Đồng Ý","ngoc",BoHinh.KEM,func(): bao("Đã xác nhận")],["chung/nut_phu","Hủy Bỏ","giay",BoHinh.MUC,dong_cua_so],
		["chung/nut_nguy_hiem","Vứt Bỏ","son",BoHinh.KEM,func(): bao("Đã vứt bỏ vật phẩm")],["chung/nut_khoa","Chưa Mở","giay",BoHinh.KEM,func(): pass]]
	for i in 4:
		var nut := nut_chu(viec_nut[i][0],viec_nut[i][1],"",Rect2(84+i*244,586,220,72),viec_nut[i][2],viec_nut[i][4],36,viec_nut[i][3],0.0,cua_so)
		nut.disabled = i==3
	for nut in tab:
		nut.add_theme_constant_override("outline_size",0 if nut==tab[0] else 6)
		nut.add_theme_color_override("font_outline_color",Color(BoHinh.VIEN,0.55))
	cua_so.hide()

func dung_thong_bao():
	thong_bao = Control.new()
	thong_bao.mouse_filter = MOUSE_FILTER_IGNORE
	them(thong_bao,"ct",Rect2(-330,40,660,92),khung)
	tam("chung/toast","",Rect2(0,0,660,92),0.0,thong_bao)
	chu_thong_bao = chu("","",Rect2(146,4,400,80),32,BoHinh.KEM,6,HORIZONTAL_ALIGNMENT_CENTER,thong_bao)
	o_thuong = tam("chung/o_tuyet_pham","",Rect2(70,10,72,72),0.34,thong_bao)
	hinh_thuong = hinh("vat-pham/"+Bang.VAT_PHAM[0],"",Rect2(10,10,52,52),o_thuong)
	thong_bao.hide()

# --- việc ---

func rung(ms:int):
	if so.chung.rung and not so.chung.giam_chuyen_dong:
		Input.vibrate_handheld(ms)

func bao(loi:String,thuong:=false):
	luot_bao += 1
	var luot := luot_bao
	chu_thong_bao.text = loi
	o_thuong.visible = thuong
	hien.hien(thong_bao,"thong_bao")
	await get_tree().create_timer(2.2).timeout
	if luot==luot_bao:
		hien.tan(thong_bao,"thong_bao")

func mo_cua_so(ten:String):
	bang.mo("")
	chu_cua_so.text = ten
	if not cua_so.visible:
		hien.hien(cua_so,"cua_so",Rect2(-20,-30,1160,790))

func dong_cua_so():
	hien.tan(cua_so,"cua_so",Rect2(-20,-30,1160,790))

func xong_nhiem_vu():
	if con_dau.visible:
		return
	tien_do.text = "Tiến độ: 1/1"
	hien.dong_dau(con_dau,nhiem_vu,func(): tien_do.text = "Tiến độ: 0/1")
	await get_tree().create_timer(0.5).timeout
	bao("Hoàn thành nhiệm vụ")

func nhan_thuong():
	bao("Nhận được: Dạ Minh Châu x1",true)
	await get_tree().create_timer(0.4).timeout
	phan_hoi.anh_kim(o_thuong)
	am.phat("golden_shimmer")
	await get_tree().create_timer(0.3).timeout
	am.phat("jade_chime")

func dat_mau(muc:float):
	mau = clampf(muc,0,1)
	ve_thanh("mau",mau)

func dat_noi(muc:float):
	noi = clampf(muc,0,1)
	ve_thanh("noi",noi)
	ve_ky_nang()

func ve_thanh(khoa:String,muc:float):
	var dong:Array = ruot[khoa]
	dong[0].size.x = dong[4]*muc
	dong[2].text = "%s / %s"%[nghin(dong[3]*muc),nghin(dong[3])]
	if trong_game:
		dong[1].day = muc
		dong[1].yen()
	else:
		dong[1].dat(muc)

func ve_ky_nang():
	for i in o_ky_nang.size():
		var o:Dictionary = o_ky_nang[i]
		var thieu:bool = CHIEU[i][2]>noi
		o.moi.doi(o.khoa,thieu)
		o.dang = {"picture":o.dang.picture,"ring":"hud/vong_dang_chon" if o.bat and trong_game else ("hud/vong_ky_nang" if i==0 else "hud/vong_phu"),
			"extent":o.dang.extent,"dim":thieu or o.khoa,"chosen":o.bat}
		o.moi.lop.chon(o.bat)
		if trong_game:
			o.cu.show_look(o.dang)
		else:
			o.cu.hide()

func dung_duoc(i:int) -> bool:
	return not o_ky_nang[i].khoa and o_ky_nang[i].con<=0 and CHIEU[i][2]<=noi

func bam_chieu(i:int):
	var o:Dictionary = o_ky_nang[i]
	var duoc := dung_duoc(i)
	if trong_game:
		o.cu.press(duoc)
	else:
		o.moi.lop.bam(duoc)
	if duoc:
		rung(so.chung.rung_ms)
		if i==DOI:
			o.bat = not o.bat
			ve_ky_nang()
			am.phat("antique_metal")
			return
		if i==0:
			danh_tiep = 0.48
		await get_tree().create_timer(DO_TRE).timeout
		if dung_duoc(i):
			ra_chieu(i)

func nha_chieu(i:int):
	o_ky_nang[i].moi.lop.nha()
	o_ky_nang[i].cu.release()

func ra_chieu(i:int):
	var o:Dictionary = o_ky_nang[i]
	if trong_game:
		o.cu.cast()
	else:
		o.moi.lop.ra_chieu(i==0)
	o.con = CHIEU[i][1]
	if CHIEU[i][2]>0:
		dat_noi(noi-CHIEU[i][2])

func _process(delta:float):
	for i in o_ky_nang.size():
		var o:Dictionary = o_ky_nang[i]
		if o.con>0:
			o.con = maxf(0,o.con-delta)
			if trong_game:
				o.cu.cool(o.con,CHIEU[i][1])
			else:
				o.moi.dem(o.con,CHIEU[i][1])
	if ngon.values().has(0) or tu_danh.train or tu_danh.pk:
		danh_tiep -= delta
		if danh_tiep<=0:
			danh_tiep = 0.48 if ngon.values().has(0) else 0.9
			ra_chieu(0)

# --- chạm ---

func _input(su_kien:InputEvent):
	if su_kien is InputEventScreenTouch:
		if su_kien.pressed and not su_kien.canceled:
			cham(su_kien.index,su_kien.position)
		else:
			tha(su_kien.index,su_kien.position,su_kien.canceled)
	elif su_kien is InputEventScreenDrag and ngon.has(su_kien.index):
		if ngon[su_kien.index] is String:
			can_keo = ((su_kien.position-can_tam)/khung.scale.x).limit_length(175)
			ve_can()
		elif ngon[su_kien.index] is BaseButton and not ngon[su_kien.index].get_global_rect().has_point(su_kien.position):
			phan_hoi.nha(ngon[su_kien.index],false)
			nut_cu.finish(ngon[su_kien.index],false)
			ngon.erase(su_kien.index)

func cham(so_ngon:int,diem:Vector2):
	var bi_che := chan.any(func(vung): return vung.is_visible_in_tree() and vung.get_global_rect().has_point(diem)) or cua_so.visible and cua_so.get_global_rect().grow(20).has_point(diem)
	if not bi_che:
		for i in o_ky_nang.size():
			var tam_o:Vector2 = o_ky_nang[i].tam*khung.scale.x
			if diem.distance_to(tam_o)<o_ky_nang[i].r*khung.scale.x:
				ngon[so_ngon] = i
				bam_chieu(i)
				return
		if not ngon.values().has("can") and Rect2(0,size.y-500*khung.scale.x,560*khung.scale.x,330*khung.scale.x).has_point(diem):
			ngon[so_ngon] = "can"
			can_tam = diem
			can_keo = Vector2.ZERO
			ve_can()
			return
	# Godot chỉ đổi ngón đầu thành chuột cho nút thường, ngón sau thì tự chuyển.
	if so_ngon>0:
		for j in range(nuts.size()-1,-1,-1):
			var nut:BaseButton = nuts[j]
			if nut.is_visible_in_tree() and nut.get_global_rect().has_point(diem) and not (bi_che and not cua_so.is_ancestor_of(nut)):
				ngon[so_ngon] = nut
				nut.set_meta("cham",nut.get_global_transform().affine_inverse()*diem)
				nut.button_down.emit()
				nut.remove_meta("cham")
				return

func tha(so_ngon:int,_diem:Vector2,huy:bool):
	if not ngon.has(so_ngon):
		return
	var giu = ngon[so_ngon]
	ngon.erase(so_ngon)
	if giu is int:
		nha_chieu(giu)
	elif giu is String:
		can_keo = Vector2.ZERO
		ve_can()
	else:
		if not huy and not giu.disabled:
			giu.pressed.emit()
		giu.button_up.emit()

func ve_can():
	var giu:bool = ngon.values().has("can")
	can.refresh({"center":can_tam/khung.scale.x if giu else Vector2(300,khung.size.y-300),"offset":can_keo,"alpha":1.0 if giu else 0.3,"diameter":350.0,"handle":170.0},
		{"Joytick":bo.image("hud/can_nen"),"Joytick_Click":bo.image("hud/can_num")})

# --- trình duyệt ---

# Giữ số đã chỉnh qua lần tải trang sau.
func cat_giu(viec:String):
	if not OS.has_feature("web"):
		return null
	if viec=="doc":
		return JSON.parse_string(JavaScriptBridge.eval("localStorage.getItem('kiemthe-416')||'{}'",true))
	JavaScriptBridge.eval("localStorage.setItem('kiemthe-416',%s)"%JSON.stringify(JSON.stringify(so.chung)),true)
	return null

# Cho script chụp ảnh: window.choi('việc', đối số). Trả kết quả ở window.choi_ra.
func goi_tu_js(doi:Array):
	var tri = doi[1] if doi.size()>1 else null
	match doi[0]:
		"cho":                                                   # tâm mọi nút và ô kỹ năng, theo điểm màn hình
			var ra := {"f":khung.scale.x}
			for nut in nuts:
				if nut.is_visible_in_tree():
					var ten:String = nut.text if nut is Button and nut.text else (nut.texture_normal.get_meta("ten","?") if nut is TextureButton else "?")
					var o:Rect2 = nut.get_global_rect()
					ra[ten.replace("\n"," ")] = [o.get_center().x,o.get_center().y,o.size.x,o.size.y]
			for i in o_ky_nang.size():
				ra["ky%d"%i] = [o_ky_nang[i].tam.x*khung.scale.x,o_ky_nang[i].tam.y*khung.scale.x]
			JavaScriptBridge.eval("window.choi_ra="+JSON.stringify(ra),true)
		"dung":                                                  # đứng hình sau tri giây
			get_tree().create_timer(tri).timeout.connect(func(): Engine.time_scale = 0.0)
		"chay":
			Engine.time_scale = 1.0
		"mo":
			mo_cua_so("Hành Trang")
		"dong":
			if cua_so.visible:
				dong_cua_so()
		"mau":
			dat_mau(tri)
		"noi":
			dat_noi(tri)
		"so":
			so.chung.merge(JSON.parse_string(tri),true)
		"cu":
			doi_bo(tri)
		"xong":
			xong_nhiem_vu()
		"thuong":
			nhan_thuong()
		"bao":
			bao(tri)
		"bang":
			bang.mo(tri)
		"do":
			JavaScriptBridge.eval("window.choi_ra="+JSON.stringify({"fps":Engine.get_frames_per_second(),"ve":so_lan_ve(),"node":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"vat":Performance.get_monitor(Performance.OBJECT_COUNT)}),true)

func so_lan_ve() -> int:
	return RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(),RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
