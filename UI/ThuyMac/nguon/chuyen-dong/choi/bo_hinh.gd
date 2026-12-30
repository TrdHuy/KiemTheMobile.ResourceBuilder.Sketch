extends RefCounted
# Bộ hình của trang thử: đọc du-lieu/ do dung_choi.py gom. Các hàm image, box, around, inscribe trùng tên với kit.gd
# của ktmcli, vì skill_slot.gd (hiệu ứng đang có trong game) gọi chúng.
const InkBox = preload("client/ink_box.gd")
const HOLES := {"hud/khung_chan_dung":Vector3(0.7,0.506,0.492),"hud/vong_ky_nang":Vector3(0.84,0.497,0.508),
	"hud/vong_dang_chon":Vector3(0.71,0.503,0.512),"hud/vong_phu":Vector3(0.87,0.5,0.5)}
const KEM := Color("f6e7c1")
const MUC := Color("23282d")
const VIEN := Color("14191c")
var mon:Dictionary
var made := {}
var tieu_de := chu("Title")
var noi_dung := chu("Text")

func _init():
	mon = JSON.parse_string(FileAccess.get_file_as_string("res://du-lieu/mon.json"))

static func byte(ten:String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes("res://du-lieu/"+ten+".bin")

static func chu(ten:String) -> FontFile:
	var font := FontFile.new()
	font.data = byte(ten)
	font.generate_mipmaps = true
	font.fallbacks = [ThemeDB.fallback_font]
	return font

static func tieng(ten:String) -> AudioStream:
	return AudioStreamWAV.load_from_buffer(byte(ten))

func image(key:String) -> Texture2D:
	if not made.has(key):
		var anh := Image.new()
		if anh.load_webp_from_buffer(byte(key.replace("/","__")))!=OK:
			push_error("thiếu hình ",key)
		anh.generate_mipmaps()
		made[key] = ImageTexture.create_from_image(anh)
		if mon.has(key):
			made[key].set_size_override(Vector2i(mon[key].rong,mon[key].cao))
	return made[key]

func box(key:String,ratio:=0.0) -> StyleBox:
	var khung := InkBox.new()
	khung.picture = image(key)
	khung.sides = mon[key].get("lat",khung.sides)
	khung.glow = mon[key].get("quang",khung.glow)
	khung.ratio = ratio
	return khung

func ruot(key:String,full:float) -> StyleBox:
	var khung := box(key)
	khung.glow = [-16,-15,-16,-15]
	khung.full = full
	return khung

func around(key:String,center:Vector2,diameter:float) -> Rect2:
	var hole:Vector3 = HOLES[key]
	var extent:Vector2 = image(key).get_size()*diameter/(image(key).get_width()*hole.x)
	return Rect2(center-extent*Vector2(hole.y,hole.z),extent)

func inscribe(canvas:CanvasItem,text:String,left:Vector2,width:float,points:int,color:=KEM):
	canvas.draw_string_outline(tieu_de,left,text,HORIZONTAL_ALIGNMENT_CENTER,width,points,maxi(3,points/4),VIEN)
	canvas.draw_string(tieu_de,left,text,HORIZONTAL_ALIGNMENT_CENTER,width,points,color)
