extends Node2D
# Nút kỹ năng của trang thử: hình, vòng, lớp phủ o_ky_nang.gd và chữ số giây. Trong game phần này là skill_slot.gd.
const Lop = preload("hieu-ung/o_ky_nang.gd")
const THIEU := Color(0.42,0.46,0.56)
const KHOA := Color(0.3,0.32,0.34)
var bo
var hinh:Texture2D
var vong:String
var co:float
var khoa := false
var thieu := false
var giay := 0
var than := Node2D.new()
var lop := Lop.new()
var so := Node2D.new()

func dung(bo_hinh,ten:String,khung:String,duong_kinh:float,shader:Shader,vet:Texture2D,thong_so:Dictionary,danh:bool):
	bo = bo_hinh
	hinh = bo.image(ten)
	vong = khung
	co = duong_kinh
	add_child(than)
	than.draw.connect(ve)
	than.add_child(lop)
	lop.nap(shader,vet,thong_so,co,than,danh)
	than.add_child(so)
	so.draw.connect(viet)

func ve():
	than.draw_texture_rect(hinh,Rect2(-Vector2.ONE*co/2,Vector2.ONE*co),false,KHOA if khoa else (THIEU if thieu else Color.WHITE))
	than.draw_texture_rect(bo.image(vong),bo.around(vong,Vector2.ZERO,co),false)
	if khoa:
		var o:Texture2D = bo.image("chung/khoa")
		var cao := co*0.42
		than.draw_texture_rect(o,Rect2(-Vector2(cao*o.get_width()/o.get_height(),cao)/2,Vector2(cao*o.get_width()/o.get_height(),cao)),false)

func doi(moi_khoa:bool,moi_thieu:bool):
	if khoa!=moi_khoa or thieu!=moi_thieu:
		khoa = moi_khoa
		thieu = moi_thieu
		than.queue_redraw()

func dem(con:float,tong:float):
	lop.hoi(con,tong)
	var moi := ceili(con) if tong>=2 else 0
	if moi!=giay:
		giay = moi
		so.queue_redraw()

func viet():
	if giay>0:
		var cao := roundi(co*0.42)
		bo.inscribe(so,str(giay),Vector2(-co/2,cao*0.36),co,cao,Color.WHITE)
