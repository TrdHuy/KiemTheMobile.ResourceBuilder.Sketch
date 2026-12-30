extends Control
# Bảng thử và chỉnh, nằm giữa màn, ẩn được. Cố ý không dùng hình của game để không lẫn với phần đang duyệt.
const VAT_PHAM := ["baijuwan_da","xuezhendan","snowbox2","zongzi3","caiyao","11_shatang","fangjujuanzhou","qinling_yemingzhu_xiang"]
const CHINH := [["Nhấn xuống","nhan_ms",20,200,5,"ms"],["Hồi lại","hoi_ms",80,800,10,"ms"],["Ánh chạy viền","quet_ms",80,900,10,"ms"],["Mực loang","loang_ms",100,1200,10,"ms"],
	["Độ co","co",0,0.15,0.005,"%"],["Độ sáng","do_sang",0,1.8,0.05,"%"],["Cường độ","cuong_do",0,1.6,0.05,"%"],["Âm lượng","am_luong",0,1,0.05,"%"],["Rung","rung_ms",0,60,1,"ms"]]
const CO := [["Tắt tiếng","tat_tieng"],["Kêu khi nhả tay","am_khi_nha"],["Giảm chuyển động","giam_chuyen_dong"],["Rung khi bấm","rung"]]
const AM := {"jade_click":"Ngọc chạm · nút chính, menu","paper_touch":"Giấy · nút phụ, tab","antique_metal":"Đồng cổ · bật tắt, vật phẩm","silk_whoosh":"Lụa · mở, đóng cửa sổ",
	"brush_stroke":"Nét bút · thông báo","wooden_knock":"Gõ gỗ · không hợp lệ","qi_release":"Chân khí · ra chiêu","energy_recharge":"Tụ khí · hồi chiêu xong",
	"sword_whoosh":"Gió kiếm · tấn công","seal_impact":"Đóng ấn · xong nhiệm vụ","golden_shimmer":"Ánh kim · phần thưởng","jade_chime":"Chuông ngọc · phần thưởng"}
var goc                                                      # choi.gd
var trang := {}
var than := PanelContainer.new()
var nut_trang := {}
var do := Label.new()
var nut_so:Button
var truot := {}
var goc_so:Dictionary
var nhip := 0.0

func dung(choi):
	goc = choi
	goc_so = JSON.parse_string(FileAccess.get_file_as_string("res://du-lieu/chuyen-dong.json")).chung
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = kieu()
	var cot := VBoxContainer.new()
	cot.set_anchors_preset(PRESET_FULL_RECT)
	cot.alignment = BoxContainer.ALIGNMENT_END
	cot.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(cot)
	cot.add_child(than)
	var hop := MarginContainer.new()
	than.add_child(hop)
	trang["Thử"] = trang_thu()
	trang["Chỉnh"] = trang_chinh()
	trang["Âm"] = trang_am()
	for ten in trang:
		hop.add_child(trang[ten])
	var vo := PanelContainer.new()
	vo.size_flags_horizontal = SIZE_SHRINK_CENTER
	cot.add_child(vo)
	var hang := HBoxContainer.new()
	vo.add_child(hang)
	for ten in trang:
		nut_trang[ten] = nut(ten,func(): mo("" if trang[ten].is_visible_in_tree() else ten))
		hang.add_child(nut_trang[ten])
	nut_so = nut("Bản MỚI",doi)
	hang.add_child(nut_so)
	hang.add_child(nut("Toàn màn",toan_man))
	do.add_theme_font_size_override("font_size",20)
	do.add_theme_constant_override("outline_size",6)
	do.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	do.mouse_filter = MOUSE_FILTER_IGNORE
	cot.add_child(do)
	cot.move_child(do,0)
	goc.chan = [than,vo]
	mo("Thử")

func _process(delta:float):
	nhip -= delta
	if nhip<0:
		nhip = 0.5
		do.text = "%d FPS · %d lần vẽ"%[Engine.get_frames_per_second(),goc.so_lan_ve()]

func mo(ten:String):
	than.visible = trang.has(ten)
	for khoa in trang:
		trang[khoa].visible = khoa==ten
		nut_trang[khoa].button_pressed = khoa==ten
	if ten and goc.cua_so and goc.cua_so.visible:
		goc.dong_cua_so()

func doi():
	goc.doi_bo(not goc.trong_game)
	nut_so.text = "Trong game" if goc.trong_game else "Bản MỚI"
	nut_so.modulate = Color("ffcf70") if goc.trong_game else Color.WHITE

func nut(ten:String,viec:Callable) -> Button:
	var o := Button.new()
	o.text = ten
	o.toggle_mode = ten in ["Thử","Chỉnh","Âm"]
	o.focus_mode = FOCUS_NONE
	o.custom_minimum_size = Vector2(96,62)
	o.pressed.connect(viec)
	return o

func luoi(so_cot:int) -> GridContainer:
	var o := GridContainer.new()
	o.columns = so_cot
	return o

func trang_thu() -> Control:
	var o := luoi(3)
	for dong in [["Mất máu",func(): goc.dat_mau(goc.mau-0.22)],["Máu thấp",func(): goc.dat_mau(0.18)],["Hồi máu",func(): goc.dat_mau(1.0)],["Thông báo",func(): goc.bao("Đã lưu thiết lập")],
			["Cạn nội lực",func(): goc.dat_noi(0.05)],["Hồi nội lực",func(): goc.dat_noi(1.0)],["Xong nhiệm vụ",goc.xong_nhiem_vu],["Nhận thưởng",goc.nhan_thuong],
			["Mở cửa sổ",func(): goc.mo_cua_so("Hành Trang")]]:
		var phim := nut(dong[0],dong[1])
		phim.size_flags_horizontal = SIZE_EXPAND_FILL
		phim.custom_minimum_size.x = 212
		o.add_child(phim)
	return o

func trang_chinh() -> Control:
	var cot := VBoxContainer.new()
	var o := luoi(1)
	cot.add_child(o)
	for dong in CHINH:
		var hang := HBoxContainer.new()
		hang.size_flags_horizontal = SIZE_EXPAND_FILL
		var ten := Label.new()
		ten.text = dong[0]
		ten.custom_minimum_size.x = 190
		var keo := HSlider.new()
		keo.min_value = dong[2]
		keo.max_value = dong[3]
		keo.step = dong[4]
		keo.value = goc.so.chung[dong[1]]
		keo.size_flags_horizontal = SIZE_EXPAND_FILL
		keo.custom_minimum_size = Vector2(210,40)
		keo.focus_mode = FOCUS_NONE
		var tri := Label.new()
		tri.custom_minimum_size.x = 104
		tri.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var ghi := func(moi:float):
			goc.so.chung[dong[1]] = moi
			tri.text = "%d ms"%moi if dong[5]=="ms" else "%.1f%%"%(moi*100) if dong[1]=="co" else "%d%%"%roundi(moi*100)
			goc.cat_giu("ghi")
		ghi.call(keo.value)
		keo.value_changed.connect(ghi)
		truot[dong[1]] = keo
		for phan in [ten,keo,tri]:
			hang.add_child(phan)
		o.add_child(hang)
	var tich := luoi(2)
	cot.add_child(tich)
	for dong in CO:
		var phim := CheckBox.new()
		phim.text = dong[0]
		phim.focus_mode = FOCUS_NONE
		phim.custom_minimum_size.y = 44
		phim.button_pressed = goc.so.chung[dong[1]]
		phim.toggled.connect(func(bat):
			goc.so.chung[dong[1]] = bat
			goc.cat_giu("ghi"))
		truot[dong[1]] = phim
		tich.add_child(phim)
	var cuoi := HBoxContainer.new()
	cot.add_child(cuoi)
	cuoi.add_child(nut("Về mặc định",ve_goc))
	cuoi.add_child(nut("Sao chép thông số",sao_chep))
	return cot

func ve_goc():
	for khoa in truot:
		if truot[khoa] is Slider:
			truot[khoa].value = goc_so[khoa]
		else:
			truot[khoa].button_pressed = goc_so[khoa]

func trang_am() -> Control:
	var o := luoi(2)
	for ten in AM:
		var phim := nut(AM[ten]+"\n"+ten,func(): goc.am.phat(ten))
		phim.custom_minimum_size = Vector2(326,78)
		phim.add_theme_font_size_override("font_size",21)
		o.add_child(phim)
	return o

# Trang chạy http nên trình duyệt không cho chép thẳng: hiện ô chữ thật của trang web để chép.
func sao_chep():
	var loi := JSON.stringify(goc.so.chung,"  ")
	if OS.has_feature("web"):
		JavaScriptBridge.eval("""(t=>{let d=document.createElement('div');d.style='position:fixed;inset:0;background:#000b;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:12px;z-index:9';
let a=document.createElement('textarea');a.value=t;a.readOnly=true;a.style='width:min(520px,88vw);height:52vh;font:15px monospace;background:#171a19;color:#f3efe2;padding:10px';
let h=document.createElement('div');let b=(n,f)=>{let k=document.createElement('button');k.textContent=n;k.style='font:18px sans-serif;padding:12px 26px;margin:0 6px';k.onclick=f;h.append(k);return k};
let c=b('Sao chép',()=>{a.select();document.execCommand('copy');c.textContent='Đã chép'});b('Đóng',()=>d.remove());d.append(a,h);document.body.append(d);a.select()})(%s)"""%JSON.stringify(loi),true)
	else:
		DisplayServer.clipboard_set(loi)

func toan_man():
	var day := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if day else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if not day and OS.has_feature("web"):
		JavaScriptBridge.eval("setTimeout(()=>screen.orientation&&screen.orientation.lock&&screen.orientation.lock('landscape').catch(()=>{}),400)",true)

func kieu() -> Theme:
	var o := Theme.new()
	o.default_font_size = 26
	for cap in [["normal",Color("2b3331")],["hover",Color("35403d")],["pressed",Color("4d6b5c")],["hover_pressed",Color("4d6b5c")]]:
		o.set_stylebox(cap[0],"Button",phang(cap[1],10))
	for ten in ["normal","hover","pressed","hover_pressed","focus"]:
		o.set_stylebox(ten,"CheckBox",StyleBoxEmpty.new())
	o.set_stylebox("panel","PanelContainer",phang(Color(0.07,0.09,0.09,0.9),12))
	o.set_constant("separation","HBoxContainer",10)
	o.set_constant("h_separation","GridContainer",10)
	o.set_constant("v_separation","GridContainer",8)
	var ranh := phang(Color("55605c"),0)
	ranh.content_margin_top = 4
	ranh.content_margin_bottom = 4
	o.set_stylebox("slider","HSlider",ranh)
	o.set_stylebox("grabber_area","HSlider",phang(Color("7fbf9f"),0))
	o.set_stylebox("grabber_area_highlight","HSlider",phang(Color("7fbf9f"),0))
	for ten in ["grabber","grabber_highlight"]:
		o.set_icon(ten,"HSlider",tron(38,Color("e9e2cf")))
	o.set_icon("unchecked","CheckBox",tron(34,Color("55605c")))
	o.set_icon("checked","CheckBox",tron(34,Color("7fe0a8")))
	return o

static func phang(mau:Color,le:int) -> StyleBoxFlat:
	var o := StyleBoxFlat.new()
	o.bg_color = mau
	o.set_corner_radius_all(10)
	o.set_content_margin_all(le)
	return o

static func tron(co:int,mau:Color) -> ImageTexture:
	var anh := Image.create_empty(co,co,false,Image.FORMAT_RGBA8)
	for y in co:
		for x in co:
			anh.set_pixel(x,y,Color(mau,clampf(co/2.0-Vector2(x+0.5-co/2.0,y+0.5-co/2.0).length(),0,1)))
	return ImageTexture.create_from_image(anh)
