extends Node
# Hiện và tan như mực thấm giấy (KiemTheMobile#416) cho thông báo, bảng, cửa sổ, và đóng dấu hoàn thành.
# Cả bảng dùng chung một vật liệu qua use_parent_material, nên không cần CanvasGroup hay đọc lại màn hình.
const SO_O := 4
var so:Dictionary                                            # chuyen-dong.json
var phat := func(_ten:String): pass
var kho:Array[ShaderMaterial] = []
var chay := {}                                               # node gốc -> {vl, con, tween}

func nap(shader:Shader,vet:Texture2D,thong_so:Dictionary):
	so = thong_so
	for i in SO_O:
		var vl := ShaderMaterial.new()
		vl.shader = shader
		vl.set_shader_parameter("vet",vet)
		kho.append(vl)

# kieu: khóa trong so.hien. vung: vùng loang theo tọa độ của goc, bỏ trống là cả goc. xong gọi khi đã hiện hoặc tan hết.
func hien(goc:Control,kieu:String,vung:=Rect2(),xong:=Callable()):
	var muc:Dictionary = so.hien[kieu]
	goc.show()
	goc.modulate.a = 1.0
	phat.call(muc.am)
	chay_muc(goc,vung,0.0,1.0,muc.ms,muc.quet,xong,Tween.EASE_OUT)
	if kieu=="cua_so" and not so.chung.giam_chuyen_dong and chay.has(goc):
		nhun(goc,Vector2(0,18),0.965,muc.ms/1000.0,chay[goc].tween)

func tan(goc:Control,kieu:String,vung:=Rect2(),xong:=Callable()):
	var muc:Dictionary = so.hien[kieu]
	if muc.has("am_dong"):
		phat.call(muc.am_dong)
	chay_muc(goc,vung,1.0,0.0,muc.tan_ms,muc.quet,func():
		goc.hide()
		if xong:
			xong.call(),Tween.EASE_IN)

func nhun(goc:Control,lech:Vector2,co:float,giay:float,tween:Tween):
	goc.offset_transform_enabled = true
	goc.offset_transform_visual_only = true
	goc.offset_transform_pivot_ratio = Vector2(0.5,0.5)
	goc.offset_transform_position = lech
	goc.offset_transform_scale = Vector2.ONE*co
	tween.parallel().tween_property(goc,"offset_transform_position",Vector2.ZERO,giay)
	tween.parallel().tween_property(goc,"offset_transform_scale",Vector2.ONE,giay)

func chay_muc(goc:Control,vung:Rect2,tu:float,den:float,ms:float,quet:float,xong:Callable,nhip:Tween.EaseType):
	dung(goc)
	var tween := goc.create_tween().set_trans(Tween.TRANS_SINE).set_ease(nhip)
	if so.chung.giam_chuyen_dong or not kho or goc.material:      # giảm chuyển động: chỉ mờ dần
		goc.modulate.a = tu
		tween.tween_property(goc,"modulate:a",den,0.16)
		chay[goc] = {"vl":null,"con":[],"tween":tween}
	else:
		var vl:ShaderMaterial = kho.pop_back()
		var o := goc.get_global_transform()*(vung if vung.has_area() else Rect2(Vector2.ZERO,goc.size))
		vl.set_shader_parameter("o",Vector4(o.position.x,o.position.y,o.size.x,o.size.y))
		vl.set_shader_parameter("quet",quet)
		vl.set_shader_parameter("hien",tu)
		goc.material = vl
		var con := []
		gom(goc,con)
		chay[goc] = {"vl":vl,"con":con,"tween":tween}
		tween.tween_method(func(tri:float): vl.set_shader_parameter("hien",tri),tu,den,ms/1000.0)
	tween.finished.connect(func():
		dung(goc)
		if xong:
			xong.call())

func gom(node:Node,con:Array):
	for nut in node.get_children():
		if nut is CanvasItem and not nut.material and not nut.use_parent_material:
			nut.use_parent_material = true
			con.append(nut)
			gom(nut,con)

func dung(goc:Control):
	var dong = chay.get(goc)
	if dong:
		chay.erase(goc)
		dong.tween.kill()
		for nut in dong.con:
			if is_instance_valid(nut):
				nut.use_parent_material = false
		if dong.vl:
			goc.material = null
			kho.append(dong.vl)
		goc.offset_transform_enabled = false

# dau: hình con dấu. giay: bảng bị đóng, nảy nhẹ lúc dấu chạm. Dấu ở lại dung_ms rồi mờ đi.
func dong_dau(dau:Control,giay:Control,xong:=Callable()):
	var muc:Dictionary = so.hien.con_dau
	dung(dau)
	dau.show()
	dau.modulate.a = 0.0
	dau.offset_transform_enabled = true
	dau.offset_transform_visual_only = true
	dau.offset_transform_pivot_ratio = Vector2(0.5,0.5)
	dau.offset_transform_rotation = -0.16
	dau.offset_transform_scale = Vector2.ONE*(1.0 if so.chung.giam_chuyen_dong else 1.7)
	var giay_roi:float = muc.ms/1000.0
	var tween := dau.create_tween()
	tween.tween_property(dau,"offset_transform_scale",Vector2.ONE*0.95,giay_roi*0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(dau,"modulate:a",1.0,giay_roi*0.4)
	tween.tween_callback(func():
		phat.call(muc.am)
		giay.offset_transform_enabled = true
		giay.offset_transform_visual_only = true
		giay.offset_transform_position = Vector2(0,0 if so.chung.giam_chuyen_dong else 5))
	tween.tween_property(dau,"offset_transform_scale",Vector2.ONE,giay_roi*0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(giay,"offset_transform_position",Vector2.ZERO,giay_roi*0.6)
	tween.tween_callback(func(): giay.offset_transform_enabled = false)
	tween.tween_interval(muc.dung_ms/1000.0)
	tween.tween_property(dau,"modulate:a",0.0,muc.tan_ms/1000.0)
	chay[dau] = {"vl":null,"con":[],"tween":tween}
	tween.finished.connect(func():
		dung(dau)
		dau.hide()
		if xong:
			xong.call())
