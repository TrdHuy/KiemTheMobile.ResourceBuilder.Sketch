extends SceneTree
# Đóng gói hiệu ứng của một style: ghi lưới, bảng kê, mã băm rồi nạp thử bằng đúng script của app. Chạy trên máy dựng, dung_hieu_ung.py gọi.
#   godot --headless --path <project trống> --script dung_hieu_ung.gd -- --vao=<json> --rieng=<Style>/nguon/nhan-ten/dung_luoi.gd --ra=<Style>/asset/nhan-ten
# Phần riêng của style có hàm dung(goi, so_lieu), trong đó gọi goi.vat_lieu, goi.hieu_ung rồi goi.muc cho từng mức.
var ra := ""
var ke := {"phien_ban":1,"anh":{},"vat_lieu":{},"hieu_ung":{}}

func chon(khoa:String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"+khoa+"="):
			return a.trim_prefix("--"+khoa+"=")
	return ""

func _init():
	ra = chon("ra")
	var vao:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(chon("vao")))
	for a in vao.anh:
		var anh := Image.load_from_file(ra.path_join(a[1]))
		ke.anh[a[0]] = tep(a[1]).merged({"co":[anh.get_width(),anh.get_height()],"mipmap":a[2]})
	load(chon("rieng")).new().dung(self,vao.so_lieu)
	ghi("hieu-ung.json",(JSON.stringify(ke,"",false,true)+"\n").to_utf8_buffer())
	var loi := kiem()
	if loi: printerr("GÓI LỖI: ",loi)
	else: print("XONG")
	quit()

func doc_shader(ten:String) -> String:
	return FileAccess.get_file_as_string(ra.path_join(ten))

# uniform: tên -> {"kieu","gia_tri"}. bien_the: các #define thêm vào shader. dong_ho: uniform nhận giờ, bỏ trống nếu shader dùng TIME.
func vat_lieu(ten:String,shader:String,hinh:String,uniform:Dictionary,bien_the:=[],dong_ho:={}):
	ke.vat_lieu[ten] = {"shader":tep(shader),"bien_the":bien_the,"hinh":hinh}
	if dong_ho: ke.vat_lieu[ten].dong_ho = dong_ho
	ke.vat_lieu[ten].uniform = uniform

func hieu_ung(ten:String,chu:String):
	ke.hieu_ung[ten] = {"chu":chu,"muc":{}}

# mang: [đỉnh, UV, CUSTOM0, CUSTOM1, chỉ số]. so_lieu: vat_lieu, ma, co, nang, vung, hien, chu_ky.
func muc(ten:String,m:String,mang:Array,hop:Rect2,so_lieu:Dictionary):
	var luoi := "%s-%s.luoi"%[ten.replace("_","-"),m.replace("_","-")]
	ghi(luoi,dong_luoi(mang,hop))
	ke.hieu_ung[ten].muc[m] = {"luoi":tep(luoi)}.merged(so_lieu)
	print("%s %d đỉnh, %d tam giác"%[luoi,mang[0].size(),mang[4].size()/3])

func ghi(ten:String,b:PackedByteArray):
	var f := FileAccess.open(ra.path_join(ten),FileAccess.WRITE)
	f.store_buffer(b)

func tep(ten:String) -> Dictionary:
	var d := ra.path_join(ten)
	return {"tep":ten,"byte":FileAccess.get_file_as_bytes(d).size(),"sha256":FileAccess.get_sha256(d)}

# Định dạng lưới: xem README.md, mục Gói hiệu ứng.
func dong_luoi(mang:Array,hop:Rect2) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(12)
	b.encode_u32(0,0x31554c48)
	b.encode_u32(4,mang[0].size())
	b.encode_u32(8,mang[4].size())
	b.append_array(PackedFloat32Array([hop.position.x,hop.position.y,hop.size.x,hop.size.y]).to_byte_array())
	for m in mang:
		b.append_array(m.to_byte_array())
	return b

# Nạp gói vừa ghi như app: sai kiểu uniform, chỉ số vượt số đỉnh, shader sai cú pháp đều lộ ở đây.
func kiem() -> PackedStringArray:
	var goi := {}
	for t in DirAccess.get_files_at(ra):
		goi[t] = FileAccess.get_file_as_bytes(ra.path_join(t))
	var h = load((get_script() as Script).resource_path.get_base_dir().path_join("hieu_ung.gd")).new()
	h.nap(goi)
	return h.loi
