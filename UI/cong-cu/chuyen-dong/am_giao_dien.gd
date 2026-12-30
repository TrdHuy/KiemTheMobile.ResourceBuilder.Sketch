extends Node
# Tiếng của giao diện (KiemTheMobile#416). Số kênh cố định, tạo một lần; mỗi tiếng có số bản cùng lúc và khoảng cách tối thiểu riêng.
# Bảng tiếng là khóa "am" của am.json: tên -> {tep, gain_db, toi_da, cach_ms, lech_cao_do}.
const SO_KENH := 8
var so:Dictionary                                            # chuyen-dong.json: chung.am_luong, chung.tat_tieng
var bang := {}
var tieng := {}                                              # tên -> [AudioStream]
var kenh:Array[AudioStreamPlayer] = []
var dang := []                                               # tên tiếng của từng kênh
var het := []                                                # lúc từng kênh kêu xong (ms), để biết kênh rảnh và bản nào cũ nhất
var luc := {}                                                # tên -> lúc phát gần nhất (ms)
var truoc := {}                                              # tên -> biến thể vừa phát, để không lặp ngay

# doc: hàm đổi tên tệp thành AudioStream.
func nap(bang_am:Dictionary,doc:Callable,thong_so:Dictionary,duong:="Master"):
	so = thong_so
	bang = bang_am
	for ten in bang:
		tieng[ten] = bang[ten].tep.map(doc)
	for i in SO_KENH:
		var loa := AudioStreamPlayer.new()
		loa.bus = duong
		add_child(loa)
		kenh.append(loa)
		dang.append("")
		het.append(0)

func phat(ten:String):
	var dong:Dictionary = bang.get(ten,{})
	if not dong or so.chung.tat_tieng or so.chung.am_luong<=0:
		return
	var gio := Time.get_ticks_msec()
	if gio-luc.get(ten,-100000)<dong.cach_ms:
		return
	var chon := -1
	var cung := 0
	for i in SO_KENH:
		if het[i]<=gio:
			chon = i
		elif dang[i]==ten:
			cung += 1
	if chon<0 or cung>=dong.toi_da:                              # đủ bản rồi thì thay bản cũ nhất của chính nó
		var som := INF
		chon = -1
		for i in SO_KENH:
			if dang[i]==ten and het[i]<som:
				chon = i
				som = het[i]
		if chon<0:
			return
	luc[ten] = gio
	var so_ban:int = tieng[ten].size()
	var ban := randi()%so_ban
	if so_ban>1 and ban==truoc.get(ten,-1):
		ban = (ban+1)%so_ban
	truoc[ten] = ban
	dang[chon] = ten
	kenh[chon].stream = tieng[ten][ban]
	kenh[chon].volume_db = dong.gain_db+linear_to_db(so.chung.am_luong)
	kenh[chon].pitch_scale = 1.0+randf_range(-dong.lech_cao_do,dong.lech_cao_do)
	het[chon] = gio+ceili(kenh[chon].stream.get_length()*1000.0/kenh[chon].pitch_scale)
	kenh[chon].play()
