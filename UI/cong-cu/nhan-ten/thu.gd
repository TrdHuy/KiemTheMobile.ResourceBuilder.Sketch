extends SceneTree
# Cảnh thử nhãn bằng Godot thật. Chạy từ project trống dùng gl_compatibility:
#   godot --path <project> --resolution 2230x1080 --script thu.gd -- --style=<UI/Style> --ra=<thư mục> --viec=<ghep|phim|bac|bang_chu> [--nen=<ảnh>] [--hang=<json>] [--ten=<tên>] [--khong-shader] [--khong-goi]
const Lop = preload("nhan_lop.gd")
const GOC := Lop.GOC
var ra := ""
var lop
var hang := {}

func chon(khoa:String,mac:="") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"+khoa+"="):
			return a.get_slice("=",1)
	return mac

func co(khoa:String) -> bool:
	return "--"+khoa in OS.get_cmdline_user_args()

func anh(duong:String) -> ImageTexture:
	var i := Image.load_from_file(duong)
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)

func font(duong:String) -> FontFile:
	var f := FontFile.new()
	f.load_dynamic_font(duong)
	return f

# Mọi tệp của gói, đọc thành bytes như client nhận từ server.
func goi_tep(thu_muc:String) -> Dictionary:
	var ra_ := {}
	for ten in DirAccess.get_files_at(thu_muc):
		ra_[ten] = FileAccess.get_file_as_bytes(thu_muc.path_join(ten))
	return ra_

func dung():   # gọi kèm await
	var style := chon("style")
	lop = Lop.new()
	root.add_child(lop)
	lop.size = root.get_visible_rect().size
	var tep := goi_tep(style+"/asset/nhan-ten")
	var ten_font:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(style+"/cau-hinh/bo.json")).font
	var chu := func(kieu): return font(style+"/asset/font/%s.ttf"%ten_font.get(kieu,ten_font.Title))
	if co("khong-goi"):
		lop.nap(null,{},null,null)
	else:
		var tat := co("khong-shader")
		var hinh := Image.new()
		hinh.load_png_from_buffer(tep["nhan.png"])
		var so_do:Dictionary = JSON.parse_string(tep["nhan.json"].get_string_from_utf8())
		Lop.duc_ruot(hinh,so_do.khung)
		hinh.generate_mipmaps()
		var dich := func(ten): return null if tat else Lop.HieuUng.dich(tep[ten].get_string_from_utf8())
		lop.nap(ImageTexture.create_from_image(hinh),so_do,dich.call("nhan-khung.gdshader"),dich.call("nhan-chu.gdshader"),chu.call("NhanVat"),chu.call("BangHoi"),chu.call("Title"))
		await lop.nap_hieu_ung({} if tat else tep)
		for l in lop.hieu.loi:
			printerr("GOI ",l)
		lop.xuat_hien = co("hien")

# Hàng do client thật ghi ra (canvas 1487x720) đổi sang khung hình 2230x1080.
func doc_hang(ti:float):
	hang = JSON.parse_string(FileAccess.get_file_as_string(chon("hang")))
	var stt := 0
	for r in hang.quai:
		stt += 1
		r.id = stt
	for r in hang.vai:
		r.point = Vector2(r.x,r.y)*ti
		r.color = {"2effb2ff":Color("fff1c9"),"58ff7aff":Color("f4f1e8")}.get(r.color,Color(r.color))
		r.hp_color = Color("3ddc62")
		r.merge({200108:{"doi":"truong","uu_tien":1,"chat":"Tổ đội đánh Bạch Hổ Vương, còn thiếu hai người, ai rảnh vào nhé!"},4001:{"pk":3,"doi":"vien"},4002:{"pk":1}}.get(int(r.id),{}))
		r.tai_phu = lop.bac_cua("tai_phu",r.mantle)
		r.quan_ham = lop.bac_cua("quan_ham",r.office)
		r.danh_hieu = lop.bac_cua("danh_hieu",112 if r.personal.begins_with("Quán Quân") else 111 if r.personal.begins_with("Tân nhân") else 3)
		if not lop.hinh:   # client tự có tên bậc nên thiếu gói vẫn hiện chữ
			r.tai_phu = {300000:{"chu":"Vô Song","mau":"ffe428"},600:{"chu":"Siêu Phàm","mau":"d6d9dd"}}.get(int(r.mantle),{})
			r.quan_ham = {"chu":"Hoàng Đế"} if r.office==8 else {}
			r.erase("danh_hieu")
	hang.khac = [{"id":1,"kieu":"roi","point":Vector2(1010,600)*ti,"name":"Huyền Tinh (cấp 7)","color":Color("ffb35a"),"quy":true},{"id":2,"kieu":"roi","point":Vector2(1190,640)*ti,"name":"Kim Sang Dược","color":Color("f4f1e8")},
		{"id":3,"kieu":"bien","point":Vector2(1230,420)*ti,"name":"Bán đồ xanh giá rẻ"}]
	for r in hang.quai:
		r.point = Vector2(r.x,r.y)*ti
		r.merge({"Phú Thương":{"nhiem_vu":"nv_nhan"},"Xa Phu":{"nhiem_vu":"nv_tra"},"Mãnh Hổ":{"cap":35,"he":2},"Thủ Lĩnh Cường Tặc":{"cap":25,"bac":"tinh_anh","he":3},"Bạch Hổ Vương":{"cap":95,"bac":"boss","he":4}}.get(r.name,{}))

func cho(n:int):
	for i in n:
		await process_frame

func chup(ten:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ra.path_join(ten+".png"))
	print("CHUP ",ten)

func nen(duong:String):
	var t := TextureRect.new()
	t.texture = anh(duong)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = root.get_visible_rect().size
	root.add_child(t)
	root.move_child(t,0)

func _initialize():
	ra = chon("ra")
	call_deferred(chon("viec","ghep"))

func ghep():
	if chon("nen"):
		nen(chon("nen"))
	else:
		RenderingServer.set_default_clear_color(Color(chon("mau","#888888")))
	await dung()
	doc_hang(root.get_visible_rect().size.y/720.0)
	lop.dat(hang.vai,hang.quai,hang.khac)
	await cho(5)
	await chup(chon("ten","ghep"))
	quit()

# Chạy kèm --write-movie để quay hiệu ứng ở tốc độ khung cố định.
func phim():
	nen(chon("nen"))
	await dung()
	doc_hang(root.get_visible_rect().size.y/720.0)
	lop.dat(hang.vai,hang.quai,hang.khac)
	await cho(int(chon("khung","120")))
	quit()

# Mọi bậc tài phú, quan hàm và bốn kiểu danh hiệu cạnh nhau, đúng cỡ khi chơi. --phong=2 để soi, cửa sổ phải rộng 2230 x phong.
func bac():
	RenderingServer.set_default_clear_color(Color(chon("mau","#5a6152")))
	await dung()
	var phong := float(chon("phong","1"))
	lop.size = GOC*phong
	var vai := []
	for i in 10:
		vai.append({"id":i,"point":phong*Vector2(300+(i%5)*430,230+floori(i/5.0)*190),"hp":100-i*7,"mp":80,"name":"NguoiChoi%d"%i,"guild":"","personal":"","color":Color("f4f1e8"),"hp_color":Color("3ddc62"),
			"tai_phu":lop.bac_cua("tai_phu",lop.bang.bac.tai_phu[i].moc),"quan_ham":lop.bac_cua("quan_ham",i+1) if i<8 else {}})
	for i in 4:
		var x:Array = [["Võ Công Cái Thế",3],["Quán Quân Liên Đấu - Đơn Đấu",112],["Tân nhân vương - Thúy Yên",111],["Danh hiệu khác",9]][i]
		vai.append({"id":20+i,"point":phong*Vector2(330+i*530,720),"hp":80,"mp":-1,"name":"MãDanhHiệu%d"%x[1],"guild":"","personal":x[0],"danh_hieu":lop.bac_cua("danh_hieu",x[1]),"color":Color("f4f1e8"),"hp_color":Color("3ddc62")})
	lop.dat(vai,[])
	await cho(5)
	await chup(chon("ten","bac"))
	quit()

# Tám bậc quan hàm: --phong=1.8 để soi, 1 là cỡ khi chơi. --hien chạy cả màn xuất hiện. Quay thì thêm --khung=<số khung>.
func quan_ham():
	var phong := float(chon("phong","1"))
	RenderingServer.set_default_clear_color(Color(chon("mau","#33362f")))
	if chon("nen"):
		nen(chon("nen"))
	await dung()
	lop.size = root.get_visible_rect().size*phong
	var vai := []
	for i in 8:
		var to:bool = phong>1
		vai.append({"id":i,"point":Vector2(570+(i%2)*1090,340+floori(i/2.0)*262) if to else Vector2(320+(i%4)*530,390+floori(i/4.0)*420),"hp":-1 if to else 90-i*6,"mp":-1 if to else 70,"name":"" if to else "NguoiChoi%d"%i,"guild":"" if to else "[Bang hội] KtmQaBang","personal":"","color":Color("f4f1e8"),"hp_color":Color("3ddc62"),"quan_ham":lop.bac_cua("quan_ham",8-i)})
	for i in int(chon("khung","8")):
		lop.dat(vai,[])
		await process_frame
	if not chon("khung"):
		await chup(chon("ten","quan-ham"))
	quit()

# So các font của bộ với font client đang dùng, đúng cỡ khi chơi, trên cảnh game.
class BangChu extends Control:
	var fonts := []
	func _draw():
		var y := 60.0
		var mau := ["Pfull130","Lam","ThanhVânKiếmKhách","ĐoạnVân0123456789","IlO0 oO 1lI rn m","[Bang hội] KtmQaBang - Bang chủ","Tân nhân vương - Thúy Yên"]
		for co in [24,28]:
			for cot in fonts.size():
				draw_string_outline(fonts[cot][1],Vector2(60+cot*560,y),"%s, cỡ %d"%[fonts[cot][0],co],HORIZONTAL_ALIGNMENT_LEFT,-1,24,6,Color("120e0c"))
				draw_string(fonts[cot][1],Vector2(60+cot*560,y),"%s, cỡ %d"%[fonts[cot][0],co],HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("ffd257"))
			for dong in mau:
				y += co*1.55
				for cot in fonts.size():
					var f:Font = fonts[cot][1]
					var at := Vector2(60+cot*560,y)
					draw_string_outline(f,at,dong,HORIZONTAL_ALIGNMENT_LEFT,-1,co,roundi(co*0.24),Color("120e0c"))
					draw_string(f,at,dong,HORIZONTAL_ALIGNMENT_LEFT,-1,co,Color("fff1c9"))
			y += 80

func bang_chu():
	nen(chon("nen"))
	var b := BangChu.new()
	var ten_font:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(chon("style")+"/cau-hinh/bo.json")).font
	for kieu in ["NhanVat","BangHoi","Title"]:
		b.fonts.append([kieu,font(chon("style")+"/asset/font/%s.ttf"%ten_font.get(kieu,ten_font.Title))])
	b.fonts.append(["Đang dùng",ThemeDB.fallback_font])
	root.add_child(b)
	await cho(4)
	await chup("font")
	quit()
