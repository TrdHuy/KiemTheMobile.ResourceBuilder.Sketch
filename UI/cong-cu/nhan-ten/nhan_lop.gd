extends Control
# Vẽ mọi nhãn trên đầu bằng vài lớp dùng chung. Mỗi lớp là một trang hình (atlas khung, hoặc một font ở một cỡ) nên
# số mẻ vẽ không tăng theo số nhãn. Mỗi nhãn giữ sẵn lệnh vẽ của mình: di chuyển thì chỉ đổi vị trí, nội dung đổi
# mới vẽ lại nhãn đó. Nhãn nào đè nhau thì được tách sang tầng trước, tầng sau. Hiệu ứng chạy trong shader theo TIME.
# Cách dùng, dữ liệu từng hàng và số đo: README.md cùng thư mục.
const HieuUng = preload("hieu_ung.gd")
const GOC := Vector2(2230,1080)
const DAI := 420.0
const MUC_CHUNG := {"sang":"#ffd257","quet":0.0,"giay":4,"tho":0.0,"tren":"#fff6cf","duoi":"#ffd257","vien":"#1a100a"}
# Màu chữ khi thiếu nhan.json, để quái mạnh và bậc thấp vẫn phân biệt được.
const MUC_THIEU := {"boss":{"tren":"#ffe2c0","duoi":"#ff5a3c","vien":"#360404"},"tinh_anh":{"tren":"#ffd9b0","duoi":"#ff8a4a","vien":"#360806"}}
const NEN_PHANG := {"dh_ca_nhan":["5a1410","e0b04a"],"dong_bang":["141c26",""],"nen_ten":["14141a",""],"npc_ten":["10301f",""],"npc_chuc":["1c1713","b8924c"],"o_cap":["11151a","b8924c"],
	"thanh_hp":["0c0d10","e0b04a"],"thanh_mp":["0c0d10","e0b04a"],"thanh_boss":["0c0d10","e0b04a"],"bien_ban":["18222e","b8924c"],"bong_bong":["18222e","b8924c"]}
# Các bảng từ đây tới KIEU chỉ dùng khi thiếu nhan.json, có gói thì số trong gói thay thế. Tính trên khung hình 2230x1080.
const CAO := {"dh_ca_nhan":36,"dong_bang":36,"npc_ten":38,"npc_chuc":30,"o_cap":28,"thanh_hp":20,"thanh_mp":16,
	"thanh_boss":44,"bien_ban":42}
const RONG_THANH := {"vai":170.0,"":140.0,"tinh_anh":180.0,"boss":220.0}
const MAU := {"mp":"3d9dff","quai":"f2402c","bang":"cfe8f5","danh_hieu":"a9e6a0","npc":"d9f5d0","npc_chuc":"f2d48a","cap":"f3e6c4","ten_quai":"fff4e2",
	"pk":"ff7a5a","bien":"ffe9a8","chat":"f4ecd8"}
const RONG_CHAT := 350.0
const LE_CANH := 14.0     # khe giữa chữ của bậc và thanh máu
const TANG := 4          # số tầng tách nhãn đè nhau; tầng cuối cùng nữa dành cho bong bóng chat
const MO_TANG := [0.55,0.6,0.72,1.0,1.0]   # độ mờ từng tầng, từ sau ra trước. Đặt ở lớp: độ mờ khác nhau trong một lớp sẽ làm vỡ mẻ vẽ
const CHE_AN := 3        # bị từng này nhãn đang hiện che lên thì ẩn hẳn
const NHIP_TANG := 6     # mấy lần dat() thì xếp lại tầng một lần
# Khi đông người, chỉ `so` người gần bản thân nhất giữ hiệu ứng đủ ở chỗ "tren", còn lại dùng mức "gon" nếu gói có.
# gan_hon: phải gần hơn từng này phần mới giành chỗ; cho: giây tối thiểu giữa hai lần đổi của một người; mo: giây mờ chéo.
const DONG_NGUOI := {"so":8,"gan_hon":0.15,"cho":1.0,"mo":0.25}
# Kiểu chữ: [font, cỡ]. ten, phu, quan là ba font client đưa vào khi gọi nap(); quan chỉ dùng cho
# chữ thay thế của hiệu ứng. Mỗi kiểu là một trang chữ, càng ít trang thì càng ít mẻ vẽ.
const KIEU := {"lon":["ten",31],"nho":["phu",23],"qh":["quan",34]}
# Chữ thay biểu tượng khi thiếu gói hình.
const CHU_THIEU := {"he_1":["Kim","ffe08a"],"he_2":["Mộc","8fe07a"],"he_3":["Thủy","7ac4ff"],"he_4":["Hỏa","ff8a5a"],"he_5":["Thổ","d8b080"],
	"doi_truong":["Đ","ffd85e"],"doi_vien":["đ","cfe8f5"],"pk":["PK","ff6a4a"]}
const VIEN := Color("120e0c")
const LOP := ["khung","khung_sang","ruot","hao_qh","vien_qh","vien_lon","vien_nho","chu_qh","chu_lon","chu_nho","sang_qh","sang_lon","sang_nho"]

var hinh:Texture2D
var hieu := HieuUng.new()
var xuat_hien := true    # màn xuất hiện của hiệu ứng khi người chơi vừa hiện ra hoặc vừa đổi bậc
var dang_hien := {}      # khóa nhãn đang chạy màn xuất hiện -> {chỗ đặt: lúc bắt đầu}
var bang := {}
var font_ten:Font = ThemeDB.fallback_font
var font_phu:Font = ThemeDB.fallback_font
var font_quan:Font = ThemeDB.fallback_font
var co_shader := false
var kieu_chu := KIEU
var so := {}            # tên bậc -> số thứ tự trong shader
var lop := []           # tầng -> {tên lớp: Control}
var vat_lieu := {}
var dem := 0
var gio := 0.0
var song := {}          # "v"/"q" + id -> {"nd": nội dung đã vẽ, "goc": vị trí, "o": {lớp: RID}}
var kho := {}           # lớp -> các RID đang rảnh
var bat:Dictionary      # nhãn đang dựng
var ty := 1.0
var chon_lai := false    # có hiệu ứng "tren" vừa dựng, phải chọn mức ngay trong lần dat() này
var rong_chu := {}

func _init():
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in TANG+1:
		lop.append({})
		for ten in LOP:
			them_lop(i,ten)

func them_lop(tang:int,ten:String):
	var tam := Control.new()
	tam.mouse_filter = MOUSE_FILTER_IGNORE
	tam.modulate.a = MO_TANG[tang]
	add_child(tam)
	# hiệu ứng nạp sau, nhưng mỗi tầng vẫn phải nằm trọn dưới tầng kế tiếp
	if tang<TANG and lop.size()>tang+1:
		move_child(tam,lop[tang+1][LOP[0]].get_index())
	lop[tang][ten] = tam
	kho[ten] = []

func _process(delta:float):
	gio += delta
	hieu.dat_gio(gio)

func _notification(what:int):
	if what==NOTIFICATION_PREDELETE:
		xoa_het()

func xoa_het():
	for nhan in song.values():
		for o in nhan.o.values():
			RenderingServer.free_rid(o)
	for ds in kho.values():
		for o in ds:
			RenderingServer.free_rid(o)
		ds.clear()
	song.clear()

func nap(anh:Texture2D,thong_so:Dictionary,khung:Shader,chu:Shader,ten:Font=null,phu:Font=null,quan_ham_chu:Font=null):
	hinh = anh
	bang = thong_so
	font_ten = ten if ten else ThemeDB.fallback_font
	font_phu = phu if phu else font_ten
	font_quan = quan_ham_chu if quan_ham_chu else font_ten
	co_shader = khung!=null and chu!=null and hinh!=null
	kieu_chu = bang.get("kieu",KIEU)
	so.clear()
	for m in bang.get("muc",{}).keys().slice(0,31):   # shader có 32 ô, ô 0 là đứng yên
		so[m] = so.size()+1
	for l in ["khung_sang","sang_qh","sang_lon","sang_nho"]:
		vat_lieu[l] = null
		if co_shader:
			vat_lieu[l] = ShaderMaterial.new()
			vat_lieu[l].shader = khung if l=="khung_sang" else chu
		for tang in lop:
			tang[l].material = vat_lieu[l]
	rong_chu.clear()
	xoa_het()
	chinh_bac()

# Gói hiệu ứng, tep: tên tệp -> bytes, {} là tắt. Hiệu ứng nào hỏng thì còn chữ có viền, lý do nằm trong hieu.loi.
# Shader được biên dịch và vẽ thử ngay, nên gọi lúc đang tải và đợi xong: await lop.nap_hieu_ung(tep).
func nap_hieu_ung(tep:Dictionary):
	xoa_het()
	dang_hien.clear()
	hieu.nap(tep)
	for i in lop.size():
		for ten in lop[i].keys():
			if ten.begins_with("hu_"):
				lop[i][ten].queue_free()
				lop[i].erase(ten)
		for ten in hieu.vat_lieu:
			them_lop(i,"hu_"+ten)
			lop[i]["hu_"+ten].material = hieu.vat_lieu[ten].vl
	await hieu.lam_nong(self)
	xoa_het()

# Ruột thanh ôm lòng khung: với mỗi khung thanh_*, cắt `ruot` và `bong` theo lòng của chính khung đó rồi ghi thêm vào đáy ảnh. Lòng là
# vùng tối liền với giữa khung, viền kim loại sáng hơn hẳn; chừa lại một điểm sát viền cho nét tối. Gọi một lần trước khi đưa ảnh lên GPU,
# gọi ở luồng nền được. Không gọi thì ruột là hình chữ nhật.
static func duc_ruot(anh:Image,khung:Dictionary):
	var xep := []            # [khung, [trái, trên, phải, dưới] của lòng, độ mờ từng điểm]
	for ten:String in khung:
		if not ten.begins_with("thanh_") or not khung.has("ruot") or not khung.has("bong"):
			continue
		var k:Dictionary = khung[ten]
		var o := Rect2i(k.o[0],k.o[1],k.o[2],k.o[3]).intersection(Rect2i(Vector2i.ZERO,anh.get_size()))
		var dau := Vector2i(o.size.x/2,int(k.le+(k.lan[1]+k.lan[3])/2.0))
		var long := {}
		var cho:Array[Vector2i] = [dau]
		var bien := Rect2i(dau,Vector2i.ONE)
		while cho:
			var p:Vector2i = cho.pop_back()
			if long.has(p) or not Rect2i(Vector2i.ZERO,o.size).has_point(p):
				continue
			var m := anh.get_pixelv(o.position+p)
			if m.v>=0.3 or m.a<0.9:
				continue
			long[p] = true
			bien = bien.merge(Rect2i(p,Vector2i.ONE))
			for d:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				cho.append(p+d)
		if long:
			xep.append([k,bien,long])
	var x := 0
	var y := anh.get_height()+4
	var cao := 0
	for h in xep:
		cao = maxi(cao,h[1].size.y+4)
		x += 2*(h[1].size.x+4)
	if not xep or x>anh.get_width():
		return
	anh.crop(anh.get_width(),y+cao)
	anh.fill_rect(Rect2i(0,y-4,anh.get_width(),cao+4),Color(1,1,1,0))
	x = 2
	for h in xep:
		var k:Dictionary = h[0]
		var bien:Rect2i = h[1]
		var long:Dictionary = h[2]
		var tren:float = k.le+k.lan[1]
		var day:float = k.le+k.lan[3]
		var duc := []
		for ten:String in ["ruot","bong"]:
			var dai:Array = khung[ten].o
			for i in bien.size.y:
				var v:float = clampf((bien.position.y+i+0.5-tren)/(day-tren),0,1)*(float(dai[3])-1.0)
				var m := anh.get_pixel(int(dai[0]+dai[2]/2),int(dai[1]+floorf(v))).lerp(anh.get_pixel(int(dai[0]+dai[2]/2),int(dai[1]+ceilf(v))),fposmod(v,1.0))
				for j in bien.size.x:
					var p := bien.position+Vector2i(j,i)
					var kin := 0
					for d in 9:
						kin += int(long.has(p+Vector2i(d%3-1,d/3-1)))
					anh.set_pixel(x+j,y+i,Color(m,m.a*clampf((kin-6)/3.0,0,1)))
			var o_duc := Vector2i(x,y)-bien.position
			duc.append(k.merged({"o":[o_duc.x,o_duc.y,k.o[2],k.o[3]],"manh":[[bien.position.x,bien.position.y,bien.size.x,bien.size.y]]},true))
			x += bien.size.x+4
		k.duc = duc
		k.long = [bien.position.x+1,k.o[2]-bien.end.x+1]

func muc(ten:String) -> Dictionary:
	return bang.get("muc",{}).get(ten,MUC_THIEU.get(ten,MUC_CHUNG))

func chinh_bac():
	if not co_shader:
		return
	var gui := {"sang":[],"nhip":[],"tren":[],"duoi":[]}
	for ds in gui.values():
		ds.resize(32)
		ds.fill(Vector4.ZERO)
	for ten in so:
		var m := muc(ten)
		for cap in [["sang",m.quet],["tren",0.0],["duoi",0.0]]:
			var c := Color(m[cap[0]])
			gui[cap[0]][so[ten]] = Vector4(c.r,c.g,c.b,cap[1])
		gui.nhip[so[ten]] = Vector4(1.0/m.giay,m.tho,0,0)
	for l in ["khung_sang","sang_qh","sang_lon","sang_nho"]:
		var vat:ShaderMaterial = vat_lieu[l]
		for ten in gui:
			if l!="khung_sang" or ten in ["sang","nhip"]:
				vat.set_shader_parameter(ten,gui[ten])
		vat.set_shader_parameter("dai",DAI*ty)
		if l!="khung_sang":
			vat.set_shader_parameter("co_chu",float(co(l.get_slice("_",1))))

func co(kieu:String) -> int:
	return maxi(1,roundi(kieu_chu[kieu][1]*ty))

func font(kieu:String) -> Font:
	return {"ten":font_ten,"phu":font_phu,"quan":font_quan}[kieu_chu[kieu][0]]

# Lấy canvas item của nhãn đang dựng trong một lớp.
func o(ten:String) -> RID:
	if not bat.o.has(ten):
		var r:RID
		if kho[ten]:
			r = kho[ten].pop_back()
			RenderingServer.canvas_item_set_visible(r,true)
		else:
			r = RenderingServer.canvas_item_create()
			RenderingServer.canvas_item_set_use_parent_material(r,true)
			RenderingServer.canvas_item_set_default_texture_filter(r,RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
		RenderingServer.canvas_item_set_parent(r,lop[bat.tang][ten].get_canvas_item())
		RenderingServer.canvas_item_set_modulate(r,Color(1,1,1,bat.mo))
		RenderingServer.canvas_item_set_visible(r,bat.mo>0)
		RenderingServer.canvas_item_set_transform(r,Transform2D(0,bat.goc if bat.goc.is_finite() else Vector2.ZERO))
		bat.o[ten] = r
	return bat.o[ten]

func tra(nhan:Dictionary):
	for ten in nhan.o:
		var r:RID = nhan.o[ten]
		RenderingServer.canvas_item_clear(r)
		RenderingServer.canvas_item_set_visible(r,false)
		kho[ten].append(r)
	nhan.o = {}

func dat(nguoi:Array,vat:Array,khac:Array=[]):
	var moi := minf(size.x/GOC.x,size.y/GOC.y) if size.x>0 else 1.0
	if moi!=ty:
		ty = moi
		rong_chu.clear()
		chinh_bac()
		for nhan in song.values():
			nhan.nd = null
	var con := {}
	var so_cu := song.size()
	for row in vat:
		cap_nhat("q%s"%row.id,row,con)
	for row in nguoi:
		var khoa := "v%s"%row.id
		cap_nhat(khoa,row,con)
		if row.get("chat"):
			cap_nhat("c%s"%row.id,{"point":row.point+Vector2(0,song[khoa].hop.position.y),"chu":row.chat,"mo":row.get("chat_mo",1.0)},con)
	for row in khac:
		cap_nhat("k%s"%row.id,row,con)
	var xep := con.size()!=so_cu or song.size()!=so_cu
	if con.size()<song.size():
		for khoa in song.keys():
			if not con.has(khoa):
				tra(song[khoa])
				song.erase(khoa)
	if dang_hien:
		chay_man_hien()
	dem += 1
	if xep or dem>=NHIP_TANG:
		dem = 0
		xep_tang()
		chon_lai = true
	if chon_lai:
		chon_lai = false
		chon_muc()

func noi_dung(khoa:String,row:Dictionary) -> Array:
	match khoa[0]:
		"v":
			return [row.hp>=0,row.mp>=0,row.hp_color,row.name,row.color,row.guild,row.get("title",""),row.personal,row.get("danh_hieu"),row.get("tai_phu"),row.get("quan_ham"),row.get("pk",0),row.get("doi","")]
		"q":
			return [row.bar,row.get("bac",""),row.get("cap",0),row.name,row.title,row.get("nhiem_vu",""),row.get("he",0)]
		"c":
			return [row.chu]
	return [row.kieu,row.name,row.get("color"),row.get("quy",false)]

func cap_nhat(khoa:String,row:Dictionary,con:Dictionary):
	con[khoa] = true
	var nhan = song.get(khoa)
	if nhan==null:
		nhan = {"nd":null,"pha":khoa.hash()%97/97.0,"goc":Vector2.INF,"o":{},"tang":TANG if khoa[0]=="c" else TANG-1,"mo":1.0,"hop":Rect2(),"manh":[],"thanh":[]}
		song[khoa] = nhan
	nhan.khoa = khoa
	nhan.uu_tien = row.get("uu_tien",0)
	var day := []
	if khoa[0]=="v":
		day = [row.hp,row.mp]
	elif khoa[0]=="q":
		day = [row.percent]
	var nd := noi_dung(khoa,row)
	if nhan.nd!=nd:
		tra(nhan)
		nhan.nd = nd
		nhan.day = day
		nhan.thanh = []
		nhan.hop = Rect2()
		nhan.manh = []
		nhan.goc = Vector2.INF
		nhan.erase("hu")
		nhan.erase("chuyen")
		bat = nhan
		match khoa[0]:
			"v": xep_vai(row)
			"q": xep_quai(row)
			"c": xep_chat(row)
			_: xep_khac(row)
	elif nhan.day!=day:
		# Mất máu hay hồi nội chỉ vẽ lại ruột thanh.
		nhan.day = day
		if nhan.thanh:
			bat = nhan
			if nhan.o.has("ruot"):
				RenderingServer.canvas_item_clear(nhan.o.ruot)
			for i in nhan.thanh.size():
				ruot(nhan.thanh[i],day[i])
	if khoa[0]=="c":
		dat_mo(nhan,row.mo)
	var goc:Vector2 = row.point.round()
	if nhan.goc!=goc:
		nhan.goc = goc
		var t := Transform2D(0,goc)
		for r in nhan.o.values():
			RenderingServer.canvas_item_set_transform(r,t)

func dat_mo(nhan:Dictionary,mo:float):
	if nhan.mo!=mo:
		nhan.mo = mo
		for r in nhan.o.values():
			RenderingServer.canvas_item_set_modulate(r,Color(1,1,1,mo))
			RenderingServer.canvas_item_set_visible(r,mo>0)

# Nhãn không đè ai nằm chung tầng trên cùng, nên cảnh thưa chỉ tốn một tầng. Nhãn bị che lùi xuống tầng dưới và mờ đi,
# bị nhiều nhãn che quá thì ẩn vì đằng nào cũng không đọc được.
# Trước sau: uu_tien lớn hơn đứng trước (bản thân, mục tiêu), bằng nhau thì ai đứng thấp hơn trên màn hình đứng trước.
func xep_tang():
	var ds := []
	for khoa in song:
		if khoa[0]!="c":
			var nhan:Dictionary = song[khoa]
			ds.append([nhan.uu_tien,nhan.goc.y,khoa,Rect2(nhan.goc+nhan.hop.position,nhan.hop.size),nhan])
	ds.sort_custom(func(a,b): return a[0]>b[0] if a[0]!=b[0] else (a[1]>b[1] if a[1]!=b[1] else a[2]<b[2]))
	var sau_cua := []
	for i in ds.size():
		var sau := 0
		var che := 0
		var hop:Rect2 = ds[i][3]
		for j in i:
			if ds[j][4].mo>0 and hop.intersects(ds[j][3]) and de_nhau(ds[i][4],ds[j][4]):
				sau = maxi(sau,sau_cua[j]+1)
				che += 1
				if che>=CHE_AN:
					break
		sau_cua.append(sau)
		var nhan:Dictionary = ds[i][4]
		var tang := maxi(0,TANG-1-sau)
		if nhan.tang!=tang:
			nhan.tang = tang
			for ten in nhan.o:
				RenderingServer.canvas_item_set_parent(nhan.o[ten],lop[tang][ten].get_canvas_item())
		dat_mo(nhan,0.0 if che>=CHE_AN else 1.0)

# So từng mảnh, vì khung bao cả nhãn có nhiều chỗ trống hai bên.
func de_nhau(a:Dictionary,b:Dictionary) -> bool:
	var lech:Vector2 = a.goc-b.goc
	for r in a.manh:
		var x := Rect2(r.position+lech,r.size).grow_individual(-minf(12*ty,r.size.x*0.3),-4*ty,-minf(12*ty,r.size.x*0.3),-4*ty)   # chạm mép mực loang thì chưa tính
		for q in b.manh:
			if x.intersects(q):
				return true
	return false

# Vùng nhãn trên canvas, để bắt bấm vào biển bày bán. Khóa: "k" + id.
func vung(khoa:String) -> Rect2:
	return Rect2(song[khoa].goc+song[khoa].hop.position,song[khoa].hop.size) if song.has(khoa) else Rect2()

# Bậc không khai khung thì vẽ bằng hiệu ứng tên muc, hoặc chữ có viền khi không có hiệu ứng đó.
# Tra bậc trong nhan.json: tai_phu, quan_ham theo mốc lớn nhất không vượt giá trị; danh_hieu theo khoảng mã.
func bac_cua(loai:String,gia_tri:float) -> Dictionary:
	var ra := {}
	for b in bang.get("bac",{}).get(loai,[]):
		if b.has("moc"):
			if gia_tri>=b.moc:
				ra = b
		elif gia_tri>=b.tu and gia_tri<=b.den:
			return {"khung":b.get("khung",""),"chu":"","muc":b.muc}
	return {"khung":ra.get("khung",""),"chu":ra.ten,"muc":ra.muc} if ra else {}

func do_chu(kieu:String,noi_dung:String) -> float:
	var khoa := kieu+noi_dung
	if not rong_chu.has(khoa):
		if rong_chu.size()>2000:
			rong_chu.clear()
		rong_chu[khoa] = font(kieu).get_string_size(noi_dung,HORIZONTAL_ALIGNMENT_LEFT,-1,co(kieu)).x
	return rong_chu[khoa]

func ma(ten:String,trai:float,day:=0.0) -> Color:
	return Color(so.get(ten,0)/32.0,fposmod(-trai/(DAI*ty),1.0),(day+512)/1024.0,1)

func mau(ten:String) -> Color:
	return Color(bang.get("mau",MAU).get(ten,MAU[ten]))

func rong_thanh(ten:String) -> float:
	return bang.get("rong_thanh",RONG_THANH).get(ten,RONG_THANH.get(ten,140.0))*ty

# Chiều cao thân hình trên khung 2230x1080.
func cao_goc(ten:String) -> float:
	return bang.get("khung",{}).get(ten,{}).get("cao",CAO.get(ten,34))

# Đặt khung sao cho vùng chữ có bề rộng `rong`, tâm chữ ở `tam`. Trả về vùng thân khung.
func khung(ten:String,tam:Vector2,rong:float,bac:="") -> Rect2:
	var cao:float = cao_goc(ten)*ty
	var k:Dictionary = bang.get("khung",{}).get(ten,{})
	if not hinh or not k:
		var le := 12*ty
		var h:float = (20.0 if ten=="thanh_boss" else cao_goc(ten))*ty
		var than := Rect2(tam-Vector2(rong/2+le,h/2),Vector2(rong+le*2,h)).abs()
		if ten.begins_with("thanh"):
			than = Rect2(tam-Vector2(rong,h)/2,Vector2(rong,h))
		phang(ten,than)
		noi(than)
		return than
	var v:Array = k.o
	var f:float = cao/(v[3]-2*k.le)
	var rect := Rect2(tam.x-rong/2-k.chu[0]*f,tam.y-k.tam*f,rong+(k.chu[0]+k.chu[1])*f,cao)
	var thieu:float = (k.trai+k.phai)*f-rect.size.x
	if thieu>0:
		rect = rect.grow_individual(thieu/2,0,thieu/2,0)
	var r := rect.grow(k.le*f)
	noi(rect)
	ba_doan(lop_khung(bac if bac else k.get("muc",""),r.position.x),k,r,f)
	return rect

# Đầu, giữa, cuối của khung k trong ô r. Chỉ vẽ tới hoành độ `het`.
func ba_doan(ve:Array,k:Dictionary,r:Rect2,f:float,het:=INF):
	var v:Array = k.o
	var t:float = k.trai+k.le
	var p:float = k.phai+k.le
	var giua:float = maxf(0,r.size.x-(t+p)*f)
	# Đoạn giữa hẹp thì chỉ lấy đúng phần cần, không nén cả đoạn: nén sẽ rơi xuống mipmap nhỏ và lem màu.
	for d in [[0.0,t*f,0.0,t],[t*f,giua,t,minf(v[2]-t-p,giua/f)],[t*f+giua,p*f,v[2]-p,p]]:
		var x:float = r.position.x+d[0]
		if d[1]>0 and x<het:
			var con := minf(1.0,(het-x)/d[1])
			ve_o(ve,k,Rect2(x,r.position.y,d[1]*con,r.size.y),Rect2(d[2],0,d[3]*con,v[3]))

# Khung đứng yên vẽ ở lớp không shader cho nhẹ. Trong một nhãn, đã có khung động thì các khung sau cũng lên lớp đó để giữ thứ tự trước sau.
func lop_khung(m:String,trai:float) -> Array:
	if co_shader and (so.has(m) or bat.o.has("khung_sang")):
		return [o("khung_sang"),ma(m,trai)]
	return [o("khung"),Color.WHITE]

# Vẽ vùng `nguon` của khung k vào `dich`, chỉ phần có hình theo `manh` trong gói. ve: [canvas item, màu vẽ].
func ve_o(ve:Array,k:Dictionary,dich:Rect2,nguon:Rect2):
	var ti := dich.size/nguon.size
	for p in k.get("manh",[[0,0,k.o[2],k.o[3]]]):
		var q := nguon.intersection(Rect2(p[0],p[1],p[2],p[3]))
		if q.has_area():
			hinh.draw_rect_region(ve[0],Rect2(dich.position+(q.position-nguon.position)*ti,q.size*ti),Rect2(q.position+Vector2(k.o[0],k.o[1]),q.size),ve[1])

func noi(r:Rect2):
	bat.hop = bat.hop.merge(r) if bat.hop.has_area() else r
	# Gộp các mảnh cùng hàng ngang, để việc xét đè nhau chỉ phải so vài ô mỗi nhãn.
	for i in bat.manh.size():
		var m:Rect2 = bat.manh[i]
		if minf(m.end.y,r.end.y)-maxf(m.position.y,r.position.y)>minf(m.size.y,r.size.y)*0.6:
			bat.manh[i] = m.merge(r)
			return
	bat.manh.append(r)

func bieu_tuong(ten:String,tam:Vector2,cao_rieng:=0.0):
	var k:Dictionary = bang.get("khung",{}).get(ten,{})
	if not hinh or not k:
		if ten in ["nv_nhan","nv_tra"]:
			phang("npc_chuc",Rect2(tam-Vector2(15,18)*ty,Vector2(30,36)*ty))
			chu("!" if ten=="nv_nhan" else "?",tam,"lon",Color("ffd85e"))
		elif CHU_THIEU.has(ten):
			chu(CHU_THIEU[ten][0],tam,"nho",Color(CHU_THIEU[ten][1]))
		return
	var cao:float = (cao_rieng if cao_rieng else cao_goc(ten))*ty
	var f:float = cao/(k.o[3]-2*k.le)
	noi(Rect2(tam-Vector2(k.o[2]-2*k.le,k.o[3]-2*k.le)*f/2,Vector2(k.o[2]-2*k.le,k.o[3]-2*k.le)*f))
	var r := Rect2(tam-Vector2(k.o[2],k.o[3])*f/2,Vector2(k.o[2],k.o[3])*f)
	ve_o(lop_khung(k.get("muc",""),r.position.x),k,r,Rect2(0,0,k.o[2],k.o[3]))

func phang(ten:String,r:Rect2):
	var nen:Array = NEN_PHANG.get(ten,["14141a",""])
	var c := o("khung")
	if nen[1]:
		RenderingServer.canvas_item_add_rect(c,r,Color(nen[1]))
		r = r.grow(-maxf(1,1.5*ty))
		RenderingServer.canvas_item_add_rect(c,r,Color(nen[0]))
	else:
		RenderingServer.canvas_item_add_rect(c,r,Color(Color(nen[0]),0.6))

func chu(noi_dung:String,tam:Vector2,kieu:String,mau:Color,bac:=""):
	var f := font(kieu)
	var cao := co(kieu)
	var at := Vector2(tam.x-do_chu(kieu,noi_dung)/2,tam.y+cao*0.34).round()
	var m := muc(bac)
	noi(Rect2(at.x,at.y-cao*0.8,do_chu(kieu,noi_dung),cao))
	f.draw_string_outline(o("vien_"+kieu),at,noi_dung,HORIZONTAL_ALIGNMENT_LEFT,-1,cao,maxi(3,roundi(cao*0.24)),Color(m.vien) if bac else VIEN)
	if co_shader and so.has(bac):
		f.draw_string(o("sang_"+kieu),at,noi_dung,HORIZONTAL_ALIGNMENT_LEFT,-1,cao,ma(bac,at.x,at.y))
	else:
		f.draw_string(o("chu_"+kieu),at,noi_dung,HORIZONTAL_ALIGNMENT_LEFT,-1,cao,Color(m.tren).lerp(Color(m.duoi),0.45) if bac else mau)

func thanh(ten:String,tam:Vector2,rong:float,day:float,mau:Color) -> Rect2:
	var than := khung(ten,tam,rong)
	var k:Dictionary = bang.get("khung",{}).get(ten,{})
	var long := than.grow(-2*ty)
	var duc := []
	if hinh and k:
		var f:float = than.size.y/(k.o[3]-2*k.le)
		long = Rect2(than.position+Vector2(k.lan[0],k.lan[1])*f,Vector2(than.size.x-(k.lan[0]+k.lan[2])*f,(k.lan[3]-k.lan[1])*f))
		if k.has("duc"):
			var r := than.grow(k.le*f)
			long.position.x = r.position.x+k.long[0]*f
			long.end.x = r.end.x-k.long[1]*f
			duc = [k.duc,r,f]
	bat.thanh.append([long,mau,duc])
	ruot(bat.thanh[-1],day)
	return than

func ruot(t:Array,day:float):
	var long:Rect2 = t[0]
	long.size.x *= clampf(day/100.0,0,1)
	if not long.has_area():
		return
	if t[2]:
		for i in 2:
			ba_doan([o("ruot"),[t[1],Color.WHITE][i]],t[2][0][i],t[2][1],t[2][2],long.end.x)
		return
	if not hinh or not bang.get("khung",{}).has("ruot"):
		RenderingServer.canvas_item_add_rect(o("ruot"),long,t[1])
		return
	for cap in [["ruot",t[1]],["bong",Color.WHITE]]:
		var k:Dictionary = bang.khung[cap[0]]
		ve_o([o("ruot"),cap[1]],k,long,Rect2(2,0.5,k.o[2]-4,k.o[3]-1))

# Lề từ vùng chữ tới mép phải của khung.
func le_phai(ten:String) -> float:
	var k:Dictionary = bang.get("khung",{}).get(ten,{})
	return k.chu[1]*cao_goc(ten)*ty/(k.o[3]-2*k.le) if hinh and k else 12*ty

func xep_vai(row:Dictionary):
	var y := -43*ty
	var giua := y-12*ty       # tâm hàng thanh máu, hai bên đặt tài phú, PK, đội
	var trai := -80*ty
	var phai := 80*ty
	if row.hp>=0:
		var cao:float = cao_goc("thanh_hp")*ty
		if row.mp>=0:
			var cao_mp := cao_goc("thanh_mp")*ty
			y -= cao_mp
			thanh("thanh_mp",Vector2(0,y+cao_mp/2),rong_thanh("vai"),row.mp,mau("mp"))
		y -= cao
		var than := thanh("thanh_hp",Vector2(0,y+cao/2),rong_thanh("vai"),row.hp,row.hp_color)
		bat.thanh.reverse()   # day là [hp, mp]
		giua = (y-43*ty)/2
		trai = than.position.x
		phai = than.end.x
	if row.get("tai_phu"):
		canh_thanh(row.tai_phu,trai,giua)
	if row.get("doi"):
		bieu_tuong("doi_truong" if row.doi=="truong" else "doi_vien",Vector2(phai+22*ty,giua))
		phai += 42*ty
	if row.get("pk"):
		bieu_tuong("pk",Vector2(phai+20*ty,giua))
		chu(str(row.pk),Vector2(phai+36*ty,giua+8*ty),"nho",mau("pk"))
	y -= 2*ty
	if row.name:
		var tam := Vector2(0,y-17*ty)
		khung("nen_ten",tam,do_chu("lon",row.name))
		chu(row.name,tam,"lon",row.color)
		y -= 34*ty
	if row.guild:
		var tam := Vector2(12*ty,y-17*ty)
		var than := khung("dong_bang",tam,do_chu("nho",row.guild))
		bieu_tuong("co_bang",Vector2(than.position.x-4*ty,tam.y+2*ty))
		chu(row.guild,tam,"nho",mau("bang"))
		y -= 34*ty
	if row.get("title"):
		chu(row.title,Vector2(0,y-18*ty),"lon",mau("danh_hieu"))
		y -= 36*ty
	if row.personal:
		var kieu:Dictionary = row.get("danh_hieu",{"khung":"dh_ca_nhan","muc":"danh_hieu"})
		var tam := Vector2(14*ty,y-22*ty)
		khung(kieu.khung,tam,do_chu("lon",row.personal),kieu.muc)
		chu(row.personal,tam,"lon",Color.WHITE,kieu.muc)
		y -= 50*ty
	if row.get("quan_ham"):
		dong_hieu_ung(row.quan_ham,y)

# Bậc đặt bên trái thanh, mép phải cách `trai`. Khai khung thì là khung và chữ; không thì là hiệu ứng, thiếu hiệu ứng thì là chữ
# có viền theo màu của muc, hoặc màu `mau` trong hàng khi thiếu cả nhan.json.
func canh_thanh(d:Dictionary,trai:float,giua:float):
	var ten:String = d.get("khung","")
	var bac:String = d.get("muc","")
	var noi_dung:String = d.get("chu","")
	if ten:
		var rong := do_chu("nho",noi_dung)
		var tam := Vector2(trai-2*ty-le_phai(ten)-rong/2,giua)
		khung(ten,tam,rong,bac)
		chu(noi_dung,tam,"nho",Color.WHITE,bac if bac else "danh_hieu")
		return
	var m := muc_co(d)
	if m:
		var h:Dictionary = hieu.lay(bac,m)
		var phai:float = h.vung.map(func(v): return v.end.x).max()
		hieu_ung("canh",bac,m,Vector2(trai-LE_CANH*ty-phai*h.co*ty,giua+2*ty))
		return
	chu(noi_dung,Vector2(trai-LE_CANH*ty-do_chu("lon",noi_dung)/2,giua),"lon",Color(d.get("mau",MUC_CHUNG.sang)),bac if bang.get("muc",{}).has(bac) else "")

# Mức hiệu ứng dùng cho một bậc, rỗng là gói không có hoặc không chạy được.
func muc_co(d:Dictionary) -> String:
	var ten:String = d.get("muc","")
	if d.get("day_du",false) and hieu.co(ten,"day_du"):
		return "day_du"
	return "nhe" if hieu.co(ten,"nhe") else ""

# Đặt hiệu ứng `ten` vào một chỗ của nhãn đang dựng, gốc lưới ở `tam`. Mỗi nhãn có thể có nhiều chỗ.
func hieu_ung(cho:String,ten:String,m:String,tam:Vector2):
	var h:Dictionary = hieu.lay(ten,m)
	var f:float = h.co*ty
	for v in h.vung:
		noi(Rect2(tam+v.position*f,v.size*f))
	if not bat.has("hu"): bat.hu = {}
	if not bat.has("hu_cu"): bat.hu_cu = {}
	var cu:Array = bat.hu_cu.get(cho,["",bat.pha])      # bậc và pha lần dựng trước
	if xuat_hien and cu[0]!=ten:
		if not dang_hien.has(bat.khoa): dang_hien[bat.khoa] = {}
		dang_hien[bat.khoa][cho] = gio
		cu[1] = hieu.pha_dau(ten,m,gio,cu[1])
	bat.hu_cu[cho] = [ten,cu[1]]
	bat.hu[cho] = [ten,m,Transform2D(0,Vector2(f,f),0,tam),cu[1]]
	if cho=="tren" and hieu.co(ten,"gon"):
		bat.muc_du = m
		if bat.get("gon",false): bat.hu[cho][1] = "gon"
		chon_lai = true
	ve_hieu_ung(bat)

# Dòng vẽ bằng gói hiệu ứng: {"muc": tên hiệu ứng, "chu": chữ thay thế, "day_du": dùng mức đầy đủ nếu có}. y là mép dưới.
# Gói không có hoặc không chạy được hiệu ứng này thì còn chữ có viền sáng.
func dong_hieu_ung(d:Dictionary,y:float):
	var ten:String = d.get("muc","danh_hieu")
	var m := muc_co({"muc":ten,"day_du":d.get("day_du",false)})
	if m:
		var h:Dictionary = hieu.lay(ten,m)
		hieu_ung("tren",ten,m,Vector2(0,y-h.nang*h.co*ty-8*ty))
		return
	var tam := Vector2(0,y-24*ty)
	var cao_chu := co("qh")
	var noi_dung:String = d.get("chu","")
	var at := Vector2(tam.x-do_chu("qh",noi_dung)/2,tam.y+cao_chu*0.34).round()
	font_quan.draw_string_outline(o("hao_qh"),at,noi_dung,HORIZONTAL_ALIGNMENT_LEFT,-1,cao_chu,roundi(cao_chu*0.42),Color(Color(muc(ten).sang),0.4))
	chu(noi_dung,tam,"qh",Color.WHITE,ten)

# Vẽ lại mọi hiệu ứng của nhãn. Trả về true nếu còn màn xuất hiện đang chạy.
func ve_hieu_ung(nhan:Dictionary) -> bool:
	var dau:Dictionary = dang_hien.get(nhan.khoa,{})
	var con := false
	for l in nhan.o:
		if l.begins_with("hu_"): RenderingServer.canvas_item_clear(nhan.o[l])
	for cho in nhan.hu:
		var h:Array = nhan.hu[cho]
		var ve := [[h[1],1.0]]
		if cho=="tren" and nhan.has("chuyen"):
			# mức gọn đứng yên bên dưới, mức đủ mờ dần vào hoặc ra ở trên: chữ không tối đi giữa chừng
			var k:float = (gio-nhan.chuyen)/dong_nguoi("mo")
			if k<1.0:
				ve = [["gon",1.0],[nhan.muc_du,1.0-k if nhan.gon else k]]
				con = true
			else: nhan.erase("chuyen")
		for v in ve:
			var m:Dictionary = hieu.lay(h[0],v[0])
			var tien:float = (gio-dau[cho])/maxf(m.hien,0.001) if dau.has(cho) else 1.0
			con = con or tien<1.0
			hieu.ve(o("hu_"+m.vat_lieu),h[0],v[0],h[2],tien,h[3],v[1])
	return con

func dong_nguoi(ten:String) -> float:
	return maxf(bang.get("dong_nguoi",DONG_NGUOI).get(ten,DONG_NGUOI[ten]),0.001)

# Ai được mức đủ, ai dùng mức gọn. Người có uu_tien luôn đủ và không tính vào số chỗ. Nhãn đang ẩn thì giữ mức cũ, không chiếm chỗ.
func chon_muc():
	var tam := size/2
	var cao := 1
	var trong_ := []          # đang có chỗ: [khoảng cách, nhãn]
	var ngoai := []
	for nhan in song.values():
		if nhan.uu_tien>cao:
			cao = nhan.uu_tien
			tam = nhan.goc
	for nhan in song.values():
		if not nhan.get("hu",{}).has("tren") or not hieu.co(nhan.hu.tren[0],"gon"):
			continue
		if nhan.uu_tien>0:
			doi_muc(nhan,false)
		elif nhan.mo>0:
			(trong_ if nhan.get("gon")==false else ngoai).append([nhan.goc.distance_to(tam),nhan])
	var gan := func(a,b): return a[0]<b[0] if a[0]!=b[0] else a[1].khoa<b[1].khoa
	trong_.sort_custom(gan)
	ngoai.sort_custom(gan)
	var so_cho := int(dong_nguoi("so"))
	while trong_.size()>so_cho and doi_muc(trong_[-1][1],true):
		trong_.pop_back()
	for x in ngoai:
		if trong_.size()<so_cho:
			if doi_muc(x[1],false):
				trong_.append(x)
				trong_.sort_custom(gan)
				continue
		elif x[0]<trong_[-1][0]*(1.0-dong_nguoi("gan_hon")) and duoc_doi(x[1]) and duoc_doi(trong_[-1][1]):
			doi_muc(trong_.pop_back()[1],true)
			doi_muc(x[1],false)
			trong_.append(x)
			trong_.sort_custom(gan)
			continue
		if not x[1].has("gon"): doi_muc(x[1],true)

func duoc_doi(nhan:Dictionary) -> bool:
	return gio-nhan.get("doi_luc",-INF)>=dong_nguoi("cho")

# Trả về false nếu nhãn vừa đổi xong, phải đợi. Nhãn chưa có mức nào thì đặt ngay, không mờ dần.
func doi_muc(nhan:Dictionary,gon:bool) -> bool:
	if nhan.get("gon")==gon:
		return true
	if not duoc_doi(nhan):
		return false
	var dau:bool = not nhan.has("gon")
	nhan.gon = gon
	nhan.hu.tren[1] = "gon" if gon else nhan.muc_du
	if not dau:
		nhan.doi_luc = gio
		nhan.chuyen = gio
		if not dang_hien.has(nhan.khoa): dang_hien[nhan.khoa] = {}
	if gon or not dau:
		bat = nhan
		ve_hieu_ung(nhan)
	return true

func chay_man_hien():
	for khoa in dang_hien.keys():
		var nhan = song.get(khoa)
		if nhan==null or not nhan.get("hu"):
			dang_hien.erase(khoa)
			continue
		bat = nhan
		if not ve_hieu_ung(nhan):
			dang_hien.erase(khoa)

func xep_quai(row:Dictionary):
	var y := 0.0
	if not row.bar:
		var tam := Vector2(0,-19*ty)
		khung("npc_ten",tam,do_chu("lon",row.name))
		chu(row.name,tam,"lon",mau("npc"))
		y = -37*ty
		if row.title:
			tam = Vector2(0,y-15*ty)
			khung("npc_chuc",tam,do_chu("nho",row.title))
			chu(row.title,tam,"nho",mau("npc_chuc"))
			y -= 32*ty
		if row.get("nhiem_vu"):
			bieu_tuong(row.nhiem_vu,Vector2(0,y-28*ty))
		return
	var bac:String = row.get("bac","")
	var ten := "thanh_boss" if bac=="boss" else "thanh_hp"
	var cao:float = cao_goc(ten)*ty
	var than := thanh(ten,Vector2(0,-cao/2),rong_thanh(bac),row.percent,mau("quai"))
	if row.get("cap"):
		var nhan := "Lv.%d"%row.cap
		var tam := Vector2(than.position.x-do_chu("nho",nhan)/2-le_phai("o_cap")-ty,than.get_center().y)
		khung("o_cap",tam,do_chu("nho",nhan))
		chu(nhan,tam,"nho",mau("cap"))
	if row.get("he"):
		bieu_tuong("he_%d"%row.he,Vector2(than.end.x+17*ty,than.get_center().y))
	y -= cao+(0 if bac=="boss" else 3)*ty
	var rong := do_chu("lon",row.name)
	var tam := Vector2(0,y-17*ty)
	if row.name:                                             # người chơi tắt tên quái thì chỉ còn thanh máu
		khung("nen_ten",tam,rong)
		if bac:
			bieu_tuong(bac,tam-Vector2(rong/2+32*ty,0))
		chu(row.name,tam,"lon",mau("ten_quai"),bac)
	if row.title:
		chu(row.title,tam-Vector2(0,34*ty),"lon",mau("danh_hieu"))

# Tên đồ rơi và biển bày bán.
func xep_khac(row:Dictionary):
	if row.kieu=="bien":
		var tam := Vector2(16*ty,-22*ty)
		var than := khung("bien_ban",tam,clampf(do_chu("nho",row.name),120*ty,300*ty))
		bieu_tuong("tiem",Vector2(than.position.x-6*ty,tam.y-2*ty))
		chu(row.name,tam,"nho",mau("bien"))
		return
	var tam := Vector2(0,-17*ty)
	khung("npc_chuc" if row.get("quy") else "nen_ten",tam,do_chu("nho",row.name))
	chu(row.name,tam,"nho",row.color)

func xep_chat(row:Dictionary):
	var dong := []
	var dang := ""
	for tu in row.chu.split(" ",false):
		var thu:String = tu if dang=="" else dang+" "+tu
		if dang and do_chu("nho",thu)>RONG_CHAT*ty:
			dong.append(dang)
			dang = tu
		else:
			dang = thu
		# một từ dài quá khổ thì cắt giữa từ
		while do_chu("nho",dang)>RONG_CHAT*ty and dang.length()>1:
			var n := dang.length()-1
			while n>1 and do_chu("nho",dang.left(n))>RONG_CHAT*ty:
				n -= 1
			dong.append(dang.left(n))
			dang = dang.substr(n)
	if dang:
		dong.append(dang)
	var rong := 0.0
	for d in dong:
		rong = maxf(rong,do_chu("nho",d))
	var cao := dong.size()*30*ty
	var r := Rect2(-rong/2-16*ty,-cao-24*ty,rong+32*ty,cao+16*ty)
	noi(r)
	var k:Dictionary = bang.get("khung",{}).get("bong_bong",{})
	if hinh and k:
		var goc:float = k.chin/2.0*ty
		var n:float = k.chin
		for i in 3:
			for j in 3:
				var dich := Rect2(r.position+Vector2([0,goc,r.size.x-goc][i],[0,goc,r.size.y-goc][j]),Vector2([goc,r.size.x-2*goc,goc][i],[goc,r.size.y-2*goc,goc][j]))
				hinh.draw_rect_region(o("khung"),dich,Rect2(k.o[0]+[0,n,k.o[2]-n][i],k.o[1]+[0,n,k.o[3]-n][j],[n,k.o[2]-2*n,n][i],[n,k.o[3]-2*n,n][j]))
	else:
		phang("bong_bong",r)
	for i in dong.size():
		chu(dong[i],Vector2(0,r.position.y+(8+15+i*30)*ty),"nho",mau("chat"))
