extends ColorRect
# Lớp phủ của một nút kỹ năng (KiemTheMobile#416): giữ, ra chiêu, quét hồi chiêu, lóe khi hồi xong, từ chối, đang chọn.
# Một nút một lớp, tạo cùng nút. Đứng yên thì lớp ẩn và ngừng _process nên không tốn gì. Chữ số giây do nút tự viết.
var so:Dictionary                                            # chuyen-dong.json
var than:Node2D                                              # phần thân nút để lún và lắc, chỗ của nút vẫn đứng yên
var phat := func(_ten:String): pass
var moc := {}                                                # tham số shader đang chạy từ 0 tới 1 -> thời gian (ms)
var gia_tri := {}
var dang_giu := false
var ung := true                                              # lần bấm này dùng được, vành mới sáng
var lun := 0.0
var lac := 0.0
var con := 0.0                                               # giây còn phải chờ
var dang_chon := false
var dam := 1.0                                               # nút đánh thường kêu và sáng liên tục nên khí nhạt hơn

func nap(shader:Shader,vet:Texture2D,thong_so:Dictionary,duong_kinh:float,than_nut:Node2D,danh:=false):
	so = thong_so
	than = than_nut
	material = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("vet",vet)
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2.ONE*duong_kinh*2
	position = -size/2
	dam = so.ky_nang.dam_danh if danh else 1.0
	to_mau("mau",so.ky_nang.mau_danh if danh else so.ky_nang.mau)
	nghi()

func to_mau(khoa:String,ma:String):
	var mau := Color(ma)
	mau.a = minf(1.0,so.chung.cuong_do)*dam
	material.set_shader_parameter(khoa,mau)

func dat(khoa:String,tri:float):
	if gia_tri.get(khoa)!=tri:
		gia_tri[khoa] = tri
		material.set_shader_parameter(khoa,tri)

func chay(khoa:String,ms:float):
	material.set_shader_parameter("mau",Color(material.get_shader_parameter("mau"),minf(1.0,so.chung.cuong_do*so.chung.do_sang)*dam))
	moc[khoa] = ms
	dat(khoa,0.0)
	thuc()

func thuc():
	show()
	set_process(true)

# duoc là false thì nút vẫn lún nhưng thấm son và lắc, kèm tiếng gõ gỗ.
func bam(duoc:bool):
	dang_giu = true
	ung = duoc
	if not duoc:
		moc.loi = float(so.ky_nang.loi_ms)
		lac = 1.0
		phat.call(so.ky_nang.am_loi)
	thuc()

func nha():
	if dang_giu:
		lun = maxf(lun,0.7)                                      # chạm thật nhanh vẫn thấy nút nhún
	dang_giu = false
	thuc()

# Gọi khi server nhận chiêu. danh: đòn đánh thường, có thêm vệt kiếm. Tiếng chỉ phát khi co_tieng.
func ra_chieu(danh:=false,co_tieng:=true):
	if not so.chung.giam_chuyen_dong:
		chay("khi",so.ky_nang.khi_ms*(0.7 if danh else 1.0))
		if danh:
			chay("chem",so.ky_nang.chem_ms)
	if co_tieng:
		phat.call(so.ky_nang.am_danh if danh else so.ky_nang.am_ra_chieu)

# con_lai: giây còn chờ trên tong. 0 là dùng được. Đổi sang chiêu khác thì gọi quen() trước để không báo hồi xong nhầm.
func hoi(con_lai:float,tong:float):
	if con_lai>0 and tong>0:
		con = con_lai
		dat("con",clampf(con_lai/tong,0.0,1.0))
		show()
	elif con>0:
		quen()
		chay("loe",so.ky_nang.loe_ms)
		phat.call(so.ky_nang.am_hoi_xong)

func quen():
	con = 0.0
	dat("con",0.0)

func chon(mo:bool):
	if dang_chon!=mo:
		dang_chon = mo
		dat("bat",1.0 if mo else 0.0)
		thuc()

func nghi():
	moc.clear()
	dang_giu = false
	lun = 0.0
	lac = 0.0
	for khoa in ["khi","chem","loe"]:
		dat(khoa,1.0)
	for khoa in ["giu","loi"]:
		dat(khoa,0.0)
	quen()
	than.scale = Vector2.ONE
	than.position = Vector2.ZERO
	visible = dang_chon
	set_process(false)

func _process(delta:float):
	var ms := delta*1000.0
	lun = minf(1.0,lun+ms/so.chung.nhan_ms) if dang_giu else maxf(0.0,lun-ms/so.chung.hoi_ms)
	lac = maxf(0.0,lac-ms/320.0)
	dat("giu",lun*lun*so.chung.do_sang if ung else 0.0)
	for khoa in moc.keys():
		if khoa=="loi":
			moc.loi -= ms
			dat("loi",maxf(0.0,moc.loi/so.ky_nang.loi_ms))
			if moc.loi<=0:
				moc.erase("loi")
		else:
			dat(khoa,minf(1.0,gia_tri[khoa]+ms/moc[khoa]))
			if gia_tri[khoa]>=1.0:
				moc.erase(khoa)
	if not so.chung.giam_chuyen_dong:
		var em := lun*lun*(3.0-2.0*lun)
		# nhả ra thì nảy nhẹ quá cỡ rồi về
		than.scale = Vector2.ONE*(1.0-so.ky_nang.co*(em if dang_giu else em-0.35*sin(minf(1.0,(1.0-lun)*1.2)*PI)*lun))
		than.position.x = sin(lac*TAU*2.5)*lac*size.x*0.02
	if not dang_giu and lun<=0 and lac<=0 and not moc:
		than.scale = Vector2.ONE
		than.position = Vector2.ZERO
		visible = con>0 or dang_chon
		set_process(false)
