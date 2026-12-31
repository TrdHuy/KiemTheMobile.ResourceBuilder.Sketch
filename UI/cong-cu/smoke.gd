extends SceneTree
# Dựng thử các màn mẫu từ mon/, ui.json và font, rồi chụp lại. Chạy bằng Godot của ktmcli:
#   godot --path <ktmcli>/client --rendering-method gl_compatibility --script <Sketch>/UI/cong-cu/smoke.gd -- --bo=<Sketch>/UI/<Style> --ra=<thư mục ảnh>
const KHUNG := Vector2(2230,1080)
var MUC:Color
var KEM:Color
var bo := ""
var ra := ""
var mon := {}
var anh := {}
var font := {}
var goc:Control
var loi := 0

func _initialize():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bo="): bo = a.substr(5)
		if a.begins_with("--ra="): ra = a.substr(5)
	var cfg:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(bo+"/cau-hinh/bo.json"))
	MUC = Color(cfg.mau_chu.tren_giay); KEM = Color(cfg.mau_chu.tren_muc)
	for n in ["vao-game","chung","hud","nhan-vat","xa-hoi","hoat-dong"]:
		var d:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(bo+"/asset/"+n+"/ui.json"))
		for k in d.mon: mon[k] = d.mon[k]; mon[k].tep = bo+"/asset/"+n+"/mon/"+k+".png"
	for b in ["Title","Text"]:
		font[b] = FontFile.new(); font[b].data = FileAccess.get_file_as_bytes(bo+"/asset/font/"+cfg.font[b]+".ttf")
		font[b].generate_mipmaps = true
	chay()

func hinh(ten:String) -> Texture2D:
	if not anh.has(ten):
		if not mon.has(ten): push_error("THIẾU MÓN "+ten); loi += 1; return null
		var i := Image.load_from_file(mon[ten].tep); i.generate_mipmaps(); anh[ten] = ImageTexture.create_from_image(i)
	return anh[ten]

# Đặt món. Có lề thì co 9-slice. k là tỉ lệ thu của phần lề; món chỉ co ngang tự lấy k theo chiều cao.
func dat(ten:String,x:float,y:float,w:float,h:=0.0,k:=0.0,mo:=1.0,cha:Control=null) -> Control:
	var t := hinh(ten); var m:Dictionary = mon.get(ten,{}); var o:Control
	if h==0.0 and t: h = w*t.get_height()/t.get_width()
	if m.has("lat"):
		var l:Array = m.lat; var n := NinePatchRect.new(); n.texture = t
		if k==0.0: k = h/m.cao if l[1]+l[3]>=m.cao-1 else 0.5
		if m.has("quang"):
			var q:Array = m.quang; k = h/(m.cao-q[1]-q[3]); x -= q[0]*k; y -= q[1]*k; w += (q[0]+q[2])*k; h += (q[1]+q[3])*k
		n.patch_margin_left = l[0]; n.patch_margin_top = l[1]; n.patch_margin_right = l[2]; n.patch_margin_bottom = l[3]
		n.scale = Vector2(k,k); n.size = Vector2(w,h)/k; o = n
	else:
		var r := TextureRect.new(); r.texture = t; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_SCALE; r.size = Vector2(w,h); o = r
	o.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; o.position = Vector2(x,y); o.modulate.a = mo; (cha if cha else goc).add_child(o); return o

func chu(s:String,x:float,y:float,z:int,mau=null,can:=0,b:="Text",w:=0.0,vien:=0) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_override("font",font[b]); l.add_theme_font_size_override("font_size",z); l.add_theme_color_override("font_color",MUC if mau==null else mau)
	if vien: l.add_theme_constant_override("outline_size",vien); l.add_theme_color_override("font_outline_color",Color("141a20"))
	goc.add_child(l); var r := font[b].get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,z) as Vector2
	if w>0: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = w; l.size = Vector2(w,0)
	l.position = Vector2(x-(r.x/2 if can==1 else (r.x if can==2 else 0.0)),y-r.y/2); return l

func nut(loai:String,s:String,x:float,y:float,w:=230.0,h:=64.0):
	dat(loai,x,y,w,h); chu(s,x+w/2,y+h/2,int(h*.52),MUC if loai=="nut_phu" else KEM,1,"Title")

func cua_so(ten:String,x:float,y:float,w:float,h:float):
	var n := dat("nen",x+24,y+24,w-48,h-46); n.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; n.clip_contents = true
	dat("khung",x,y,w,h,.5); dat("bien_tieu_de",x+w/2-230,y-24,460,82); chu(ten,x+w/2,y+16,44,KEM,1,"Title"); dat("nut_dong",x+w-62,y-10,70); dat("day_treo",x-14,y+80,46)

func thanh(ruot:String,x:float,y:float,w:float,h:float,ti:float,s:String):
	dat("thanh_khung",x,y,w,h); dat(ruot,x+h*.35,y+h*.2,(w-h*.7)*ti,h*.6); chu(s,x+w/2,y+h/2,int(h*.62),Color.WHITE,1,"Text",0,5)

func nen(ten:String):
	var n := dat(ten,0,0,KHUNG.x,KHUNG.y); n.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; n.clip_contents = true

func man_tai():
	nen("nen_tai"); dat("logo",715,190,800); chu("Đang đọc dữ liệu, xin đợi giây lát…",1115,850,34,KEM,1,"Text",0,6); dat("tien_do_khung",515,890,1200,56); dat("tien_do_ruot",538,902,700,32); chu("62%",1115,918,30,Color.WHITE,1,"Text",0,6); chu("Phiên bản 1.0.0",2190,1044,24,KEM,2,"Text",0,5)

func man_dang_nhap():
	nen("nen_dang_nhap"); dat("logo",765,60,700); dat("khung_hop_thoai",640,340,950,600,.7)
	for i in 3: dat("tab_doc_chon" if i==0 else "tab_doc",690,430+i*104,270,84); chu(["Đăng nhập","Đăng ký","Quên mật khẩu"][i],840,472+i*104,30,MUC if i==0 else KEM,1,"Title")
	for i in 2: dat("o_nhap_toi",990,430+i*110,530,84); dat(["tai_khoan","mat_khau"][i],1014,446+i*110,0+50,50); chu(["Tên tài khoản","Mật khẩu"][i],1086,472+i*110,30,Color("cfc7b2"))
	dat("o_tick_co",1000,660,46); chu("Ghi nhớ tài khoản",1062,684,28); nut("nut_chinh","Đăng nhập",1080,760,360,92)

func dau_man():
	nen("nen_nhan_vat"); dat("nut_quay_lai",24,20,110); dat("logo",1810,16,400)

func nguoi(ten:String,x:float,chan:float,h:float):
	var t := hinh(ten); var w := h*t.get_width()/t.get_height(); dat("lop_hoi",x-w*.42,chan-26,w*.84,44,0,.28); dat(ten,x-w/2,chan-h,w,h)

func man_chon_nhan_vat():
	dau_man(); nguoi("nhan_vat_nam",1115,846,710)
	for i in 4: dat(["the_nv_chon","the_nv","the_nv_moi","the_nv_moi"][i],40,330+i*132,520,112); chu(["Pfull130","Ppoc179a","Nhân vật mới","Nhân vật mới"][i],174,(364 if i<2 else 386)+i*132,32,MUC if i==0 else KEM,0,"Title"); (chu(["Cấp 180  ·  Thiên Vương","Cấp 20  ·  Đường Môn"][i],174,408+i*132,25,MUC if i==0 else KEM) if i<2 else null)
	nut("nut_nguy_hiem","Thoát game",40,970,280,80); nut("nut_chinh","Chơi ngay",1880,960,310,90)

func man_tao_nhan_vat():
	dau_man(); nguoi("nhan_vat_nu",1115,846,710)
	for i in 2: dat(["gioi_nam","gioi_nu"][i],60,560+i*180,140); chu(["Nam","Nữ"][i],130,720+i*180,30,KEM,1,"Title",0,7)
	dat("vong_dang_chon",42,722,176,176); dat("o_ten",815,950,600,92); chu("Tên nhân vật",1115,996,32,Color("6a5a42"),1); dat("ngau_nhien",1430,950,92); nut("nut_chinh","Tạo nhân vật",1850,950,340,96)

func man_hud():
	dat("ruot_mau",0,0,1) .hide()
	var c := dat("huy_hieu_cap",46,30,150); c.modulate = Color("8fa2ad"); dat("khung_chan_dung",8,6,226); dat("huy_hieu_cap",176,150,64); chu("180",208,182,26,KEM,1); dat("huy_hieu_he",206,8,50); chu("Kim",231,33,20,MUC,1,"Title")
	dat("bien_ten",30,216,180,44); chu("Pfull130",120,238,24,KEM,1)
	thanh("ruot_mau",262,48,330,38,1.0,"22249/22249"); thanh("ruot_noi",262,92,330,38,.8,"3450/3450"); thanh("ruot_the",262,136,330,38,.55,"906/906"); dat("nut_pk",258,182,72); dat("nut_gan",338,182,72)
	var b := ColorRect.new(); b.color = Color("5b6b52"); b.position = Vector2(926,20); b.size = Vector2(196,176); goc.add_child(b); dat("bd_toi",1006,84,40)
	dat("khung_ban_do",900,2,240,214,.5); dat("bien_ban_do",1146,22,300,92); chu("Giang Tân Thôn",1296,52,29,KEM,1,"Title"); chu("315,163",1296,86,24,Color.WHITE,1)
	var cn := [["hoat_dong","Hoạt động"],["quay_so","Quay sò"],["xep_hang","Xếp hạng"],["cua_hang","Cửa hàng"],["nap_dau","Quà nạp đầu"],["phuc_loi","Phúc lợi"],["chuc_phuc","Chúc phúc"]]
	for i in 7:
		var p := Vector2(1560+i%4*128,14+floori(i/4.0)*138); dat("cn_"+cn[i][0],p.x,p.y,104); chu(cn[i][1],p.x+52,p.y+112,22,KEM,1,"Title",0,7)
	dat("cham_do",1650,16,26)
	dat("bang_muc",-40,350,520,270,.45,.86); chu("[Chính] Sồ Phượng Thanh Minh",22,404,25,Color("ffd35a"),0,"Title"); dat("dau_check",372,378,44); chu("Tìm gặp Lê Hoài Sương ở Tân Thủ Thôn.",30,450,23,Color("f2ead6"),0,"Text",370); chu("Tiến độ: 1/1",380,540,24,Color("8fd6ff"),2)
	dat("the_muc_chon",444,384,56,104); chu("NV",472,436,25,MUC,1,"Title"); dat("the_muc",444,494,56,104); chu("Đội",472,546,25,KEM,1,"Title"); dat("nut_thu_gon",444,322,56)
	dat("can_nen",120,770,250,250,0,.75); dat("can_num",198,848,94)
	dat("nut_ngoi",30,985,88); dat("nut_gan",400,985,88); dat("nut_khinh_cong",620,900,88); dat("nut_chat",620,985,88); dat("bang_muc_chat",716,960,700,112,0,.8); chu("[Hệ thống] Chiến trường Tống Kim đã chính thức bắt đầu",790,1016,22,Color("ffd35a")); dat("nut_len_ngua",1440,900,88); dat("nut_auto",1440,985,88)
	var tam := Vector2(1960,900); var ds := [Vector2.ZERO,Vector2(-200,60),Vector2(-190,-70),Vector2(-110,-180),Vector2(25,-215)]
	for i in 5:
		var r := 190.0 if i==0 else 118.0; var q:Vector2 = tam+ds[i]-Vector2(r,r)/2; dat("nen_ky_nang_trong",q.x,q.y,r); dat(["bua_ren","nut_doi_muc_tieu","thuoc_noi","thuoc_mau","hoi_sinh"][i],q.x+r*.24,q.y+r*.24,r*.52,r*.52); dat("vong_dang_chon" if i==1 else "vong_ky_nang",q.x-r*.02,q.y-r*.02,r*1.04)
	dat("lop_hoi",tam.x-249,tam.y-129,118,0,0,.55); chu("12",tam.x-190,tam.y-70,44,Color.WHITE,1,"Text",0,6)
	dat("nut_cong",2110,700,92); dat("o_thuong",2110,810,100,100,.45); dat("thuoc_mau",2138,828,44); dat("o_thuong",2110,920,100,100,.45); dat("auto_bat",1690,985,82); chu("Auto",1731,1062,22,KEM,1,"Title",0,7); dat("cn_menu",2110,590,88)
	dat("khung_quai",610,20,270,46); dat("ruot_mau",648,30,150,26); chu("Hổ Vàng",745,82,26,Color("ffb0a0"),1,"Title",0,6)
	dat("toast",690,250,860,112); dat("o_tuyet_pham",800,272,70,70,.35); chu("Nhận được: Long Vân Kiếm ×1!",1150,306,34,Color("ffd35a"),1,"Title"); dat("marquee",690,384,860,58); chu("[Thiên Nam] đã đột phá Tâm Pháp «Cửu Dương Chân Kinh»",1120,413,25,KEM,1)

func man_nhan_vat():
	cua_so("Nhân Vật",215,60,1600,990)
	for i in 4: var s:String = ["Nhân Vật","Danh Vọng","Danh Hiệu","Thuộc Tính"][i]; dat("tab_doc_chon" if i==0 else "tab_doc",1800,180+i*96,270,86); chu(s,1950,223+i*96,31,MUC if i==0 else KEM,1,"Title")
	var sk := dat("san_khau",400,300,420,520); sk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tb := ["mu","mat_na","khoa","phi_phong","vu_khi","ao","lien","lung","nhan","tay","boi","giay","phu","ngua","tran","an","quan_an","mat_tich"]
	for i in 18:
		var p := Vector2(276+i*114,150) if i<5 else (Vector2(276+(i%2)*566-0,280+floori((i-5)/2.0)*122) if i<13 else Vector2(276+(i-13)*114+ (0),900))
		if i>=5 and i<13: p.x = 276 if i%2==1 else 842
		dat(["o_thuong","o_tuyet_pham","o_hiem","o_tran_quy","o_tot"][i%5],p.x,p.y,108,108,.45); dat("tb_"+tb[i],p.x+24,p.y+24,60,60,0,.5)
	nut("nut_chinh","Dự phòng",400,838,205,54); nut("nut_phu","Đổi trang bị",612,838,208,54)
	dat("dau_muc",980,120,430,54); chu("Thông tin",1020,146,34,KEM,0,"Title")
	for i in 4: var v:Array = [["Tên","Pfull130"],["Phái","Thiên Vương"],["Cấp","180"],["Tài phú","382.300"]][i]; chu(v[0]+":",990+(i%2)*380,206+floori(i/2.0)*44,27); chu(v[1],1110+(i%2)*380,206+floori(i/2.0)*44,27,Color("8a3a1c"))
	for i in 4: var v:Array = [["Sinh lực","ruot_mau","22.249 / 22.249",1.0],["Nội lực","ruot_noi","3.450 / 3.450",.8],["Thể lực","ruot_the","906 / 906",.6],["EXP","ruot_exp","62,5%",.625]][i]; chu(v[0],990,316+i*56,28,MUC,0,"Title"); thanh(v[1],1130,296+i*56,600,42,v[3],v[2])
	dat("duong_ke",980,530,760,18); dat("dau_muc_vang",980,556,430,54); chu("Thuộc tính",1020,582,34,KEM,0,"Title")
	for i in 10: var v:Array = [["Lực tay","3.328"],["Vật phòng","829"],["Chí mạng","148"],["Độc phòng","318"],["Tốc chạy","21"],["Lôi phòng","863"],["Tốc đánh","0"],["Băng phòng","836"],["Chính xác","8.335"],["Hỏa phòng","636"]][i]; dat("dong_ds",980+(i%2)*385,626+floori(i/2.0)*62,372,56,.42); chu(v[0],1006+(i%2)*385,654+floori(i/2.0)*62,26); chu(v[1],1330+(i%2)*385,654+floori(i/2.0)*62,26,Color("23603f"),2)

func man_chi_tiet():
	dat("khung_chi_tiet",60,50,620,900,.62); dat("o_tuyet_pham",96,86,130,130,.55); chu("Long Vân Kiếm",250,112,42,KEM,0,"Title"); chu("Tuyệt Phẩm",250,170,30,Color("a8641a"),0,"Title"); chu("Vũ Khí (Kiếm)  ·  Cấp 80",250,212,24)
	for i in 10: dat("sao_vang" if i<7 else "sao_trong",96+i*46,300,40)
	dat("dau_muc",90,360,360,50); chu("Thuộc Tính",124,384,31,KEM,0,"Title")
	for i in 4: chu("◆ ".replace("◆","•")+["Công ngoại: +1.286","Chính xác: +368","Bạo kích: +6,5%","Tăng sát thương võ công: +12%"][i],110,440+i*42,27)
	dat("dau_muc_vang",90,618,400,50); chu("Đặc Hiệu: Long Vân",124,642,31,KEM,0,"Title"); chu("Khi tấn công có 10% kích hoạt Long Vân, tăng 20% sát thương trong 6 giây. (Hồi chiêu: 30 giây)",110,690,26,MUC,0,"Text",520); nut("nut_chinh","Trang bị",96,850,250); nut("nut_nguy_hiem","Vứt bỏ",390,850,250)
	dat("khung_hop_thoai",760,60,680,400,.62); dat("bien_tieu_de",900,34,400,74); chu("Xác Nhận",1100,70,40,KEM,1,"Title"); chu("Bạn có chắc muốn vứt bỏ vật phẩm",1100,190,30,MUC,1); chu("“Phục Linh Đan” không?",1100,238,30,Color("a02a25"),1); nut("nut_chinh","Đồng Ý",830,340,240); nut("nut_phu","Hủy Bỏ",1130,340,240)
	dat("khung_hop_thoai",1500,60,670,400,.62); dat("bien_tieu_de",1635,34,400,74); chu("Trọng Thương",1835,70,40,KEM,1,"Title"); dat("trong_thuong",1778,112,104); chu("Tự động về thành sau 4:45",1835,268,28,MUC,1)
	for i in 3: dat(["ve_thanh","hoi_sinh","thuoc_hoi_sinh"][i],1580+i*195,296,76); chu(["Về thành","Hồi sinh","Dùng thuốc"][i],1618+i*195,408,25,MUC,1,"Title")
	dat("khung_menu",760,520,300,440,.5); chu("Trạng thái PK",910,556,30,KEM,1,"Title")
	for i in 6: dat("pk_"+["luyen_cong","to_doi","bang_hoi","thien_ac","server","do_sat"][i],790,590+i*58,50); chu(["Luyện công","Tổ đội","Bang hội","Thiện ác","Server","Đồ sát"][i],860,616+i*58,27,KEM)
	cua_so("Thiết Lập",1130,560,1040,480); dat("dau_muc",1190,624,300,46); chu("Âm thanh",1222,646,29,KEM,0,"Title")
	for i in 2: dat(["nhac","loa"][i],1200,684+i*58,42); dat("truot_nen",1270,690+i*58,660,30); dat("truot_ruot",1286,697+i*58,440+i*90,16); dat("truot_num",1706+i*90,684+i*58,44); chu("%d%%"%[70,84][i],2060,706+i*58,27,MUC,2)
	for i in 6: dat("o_tick_co" if i%2 else "o_tick",1200+(i%3)*300,816+floori(i/3.0)*58,44); chu(["Ẩn tên","Ẩn quái","Ẩn hiệu ứng","Ẩn thanh máu","Ẩn bóng","Ẩn Buff"][i],1254+(i%3)*300,838+floori(i/3.0)*58,26)
	dat("cong_tac_bat",1200,936,92); dat("cong_tac_tat",1310,936,92); nut("nut_chinh","Lưu thiết lập",1820,936,270,62)

func man_xa_hoi():
	cua_so("Tổ Đội",40,60,1060,960)
	for i in 2: dat("tab_ngang_chon" if i==0 else "tab_ngang",100+i*250,120,240,64,.42); chu(["Thành viên","Xin vào đội"][i],220+i*250,152,29,MUC,1,"Title")
	for i in 5: var t:String = ["the_thanh_vien_chon","the_thanh_vien","the_trong","the_trong","the_trong"][i]; dat(t,92+i*196,210,184,440,.42 if i<2 else 0.0); (chu(["Pfull130","Ppoc179a"][i],184+i*196,500,27,MUC,1,"Title") if i<2 else null); (chu(["Cấp 180","Cấp 20"][i],184+i*196,612,24,KEM,1) if i<2 else null)
	dat("vuong_mien",152,196,64); nut("nut_nguy_hiem","Rời nhóm",830,930,220)
	for i in 4: dat("dong_ds_chon" if i==0 else "dong_ds",92,676+i*62,700,58,.42); dat("kenh_"+["doi","phai","toc","bang"][i],110,682+i*62,46); chu(["Đường Môn  ·  Cấp 20","Thiếu Lâm  ·  Cấp 53","Gia tộc KtmQaToc","Bang hội KtmQaBang"][i],176,705+i*62,26)
	cua_so("Bang Hội",1160,60,1010,960); dat("gia_huy",1210,130,230); chu("KTM",1325,262,48,Color("8a3a1c"),1,"Title"); chu("KtmQaBang",1470,170,40,MUC,0,"Title")
	for i in 4: chu(["Bang chủ: Pfull130","Thành viên: 1 / 200","Quỹ bang: 100 vạn","Lợi tức: 50%"][i],1470,222+i*42,27)
	dat("khung_noi_dung",1210,410,910,220,.5); dat("dau_muc",1240,424,340,48); chu("Tôn chỉ",1274,447,30,KEM,0,"Title"); chu("Huynh đệ đồng lòng, cùng nhau hành tẩu giang hồ.",1250,510,27,MUC,0,"Text",840)
	for i in 6: var p := Vector2(1216+(i%3)*304,660+floori(i/3.0)*150); dat(["dong_gop","loi_tuc","ton_chi","bo_phieu","lanh_tho","roi_bang"][i],p.x+96,p.y,84); chu(["Cống hiến","Lợi tức","Tôn chỉ","Bình chọn","Lãnh thổ","Rời bang"][i],p.x+138,p.y+108,28,MUC,1,"Title")

func man_hoat_dong():
	cua_so("Phúc Lợi",40,60,1080,960)
	for i in 6: dat("tab_doc_chon" if i==1 else "tab_doc",64,170+i*92,290,82); chu(["Ưu đãi nạp","Online ngày","Đăng nhập","Tích lũy","Thưởng cấp","Thẻ tháng"][i],222,211+i*92,30,MUC if i==1 else KEM,1,"Title")
	var bn := dat("bieu_ngu",380,140,680,230); bn.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; chu("Online mỗi ngày",420,230,46,Color("8a1f1a"),0,"Title"); chu("Nhận quà ngẫu nhiên",420,290,32)
	for i in 4: dat("the_hang",386+i*168,400,158,220,.5); dat(["ruong_mo","hop_ngay","ruong_qua","den_long"][i],420+i*168,424,92,92); chu(["5 phút","10 phút","20 phút","40 phút"][i],465+i*168,600,24,KEM,1); dat("dau_da_nhan" if i<2 else "dong_ho",436+i*168,632,60,60)
	dat("tien_do_khung",386,714,664,40); dat("tien_do_ruot",400,722,330,24); nut("nut_chinh","Nhận",620,790,220)
	for i in 3: dat("hang_%d"%(i+1),400+i*90,880,72)
	cua_so("Bản Đồ",1180,60,1000,470); var m := ColorRect.new(); m.color = Color("8c9a78"); m.position = Vector2(1222,120); m.size = Vector2(540,370); goc.add_child(m)
	var bd := ["toi","dong_doi","npc","tiem","kho","truyen_tong","xa_phu","bai_train","boss","nhan_nv","tra_nv","thanh","thon","phai","co_minh","co_dich","di_bo","dich_den"]
	for i in 18: dat("bd_"+bd[i],1240+(i%6)*86,134+floori(i/6.0)*118,64,64)
	for i in 5: dat("dong_ds_chon" if i==1 else "dong_ds",1784,130+i*66,350,60,.42); chu(["Xa Phu","Thủ Khố","Tửu Lầu","Dã Luyện","Tiền Trang"][i],1812,160+i*66,26); dat("bd_di_bo",2076,138+i*66,42)
	cua_so("Kỳ Trân Các",1180,580,1000,450)
	for i in 4: dat("the_hang_vip" if i==3 else "the_hang",1226+i*232,650,218,300,.5); dat("nap_%d"%[1,3,5,6][i],1280+i*232,676,110,110); chu(["5.000 Đồng","20.000 Đồng","50.000 Đồng","200.000 Đồng"][i],1335+i*232,860,25,KEM if i==3 else MUC,1); chu(["50.000 đ","200.000 đ","500.000 đ","2.000.000 đ"][i],1335+i*232,925,24,Color("ffd35a"),1)
	dat("nhan_giam_gia",1924,650,84)

func chay():
	root.size = Vector2i(KHUNG); root.content_scale_size = Vector2i(KHUNG); root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for t in ["tai","dang_nhap","chon_nhan_vat","tao_nhan_vat","hud","nhan_vat","chi_tiet","xa_hoi","hoat_dong"]:
		goc = Control.new(); goc.size = KHUNG; root.add_child(goc); var n := ColorRect.new(); n.color = Color("6d7a63"); n.size = KHUNG; goc.add_child(n)
		call("man_"+t); goc.move_to_front()
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var i := root.get_texture().get_image(); i.save_png(ra+"/thu-"+t+".png"); goc.free()
	print("SMOKE ","ĐẠT" if loi==0 else "HỎNG %d món"%loi," món nạp: ",anh.size()); quit(loi)
