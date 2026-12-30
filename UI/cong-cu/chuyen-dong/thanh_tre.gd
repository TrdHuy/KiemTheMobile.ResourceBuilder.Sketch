extends ColorRect
# Lớp phủ một thanh máu (KiemTheMobile#416): phần vừa mất ở lại một nhịp rồi rút theo, ánh ngọc khi hồi, nhịp đỏ khi sắp cạn.
# Đặt trùng ruột thanh. Gọi dat() mỗi khi máu đổi. Không có gì để vẽ thì lớp ẩn.
var so:Dictionary                                            # chuyen-dong.json
var day := 1.0
var tre := 1.0
var cho := 0.0
var hoi := 0.0
var nhip := 0.0
var co_nguy := true                                          # thanh nội lực thì tắt

func nap(shader:Shader,vet:Texture2D,thong_so:Dictionary,bao_nguy:=true):
	so = thong_so
	co_nguy = bao_nguy
	material = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("vet",vet)
	mouse_filter = MOUSE_FILTER_IGNORE
	yen()

func dat(muc:float):
	if muc==day:
		return
	if muc<day:
		cho = so.thanh.cho_ms if tre<=day else cho
		tre = maxf(tre,day)
		hoi = 0.0
	elif muc-day>0.02:                                           # hồi từng giọt thì không nháy
		hoi = 1.0
	day = muc
	tre = maxf(tre,day)
	show()
	set_process(true)

func yen():
	tre = day
	hoi = 0.0
	hide()
	set_process(false)

func _process(delta:float):
	var ms := delta*1000.0
	cho -= ms
	if cho<=0:
		tre = maxf(day,tre-ms/so.thanh.tut_ms*maxf(0.12,tre-day)*2.2)
	hoi = maxf(0.0,hoi-ms/so.thanh.hoi_ms)
	var nguy := 0.0
	if co_nguy and day<so.thanh.nguy and day>0:
		nhip = fmod(nhip+ms/so.thanh.nhip_ms,1.0)
		nguy = 0.55 if so.chung.giam_chuyen_dong else 0.2+0.8*pow(0.5+0.5*cos(nhip*TAU),2.0)
	elif tre<=day and hoi<=0:
		return yen()
	material.set_shader_parameter("co",size)
	material.set_shader_parameter("day",day)
	material.set_shader_parameter("tre",tre)
	material.set_shader_parameter("hoi",hoi*minf(1.0,so.chung.do_sang))
	material.set_shader_parameter("nguy",nguy*minf(1.0,so.chung.cuong_do))
