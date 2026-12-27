extends Node2D
# Phát tranh nhân vật chuyển động: hiện ra một lần trong `hien` giây, rồi lặp mãi, mỗi vòng `lap` giây.
# Gốc tọa độ của node là gót chân. Mọi pha tính từ đồng hồ thật nên tốc độ không phụ thuộc màn hình bao nhiêu Hz.
var cfg := {}
var troi := 0.0
var vat:ShaderMaterial
var hoa:Node2D
var canh := []

func nap(thu_muc:String, bo:Shader):
	cfg = JSON.parse_string(FileAccess.get_file_as_string(thu_muc+"/thong_so.json"))
	vat = ShaderMaterial.new(); vat.shader = bo
	for t in ["than","ngoc","nhieu"]:
		vat.set_shader_parameter(t,ImageTexture.create_from_image(Image.load_from_file(thu_muc+"/"+t+".png")))
	var du := FileAccess.get_file_as_bytes(thu_muc+"/truong.bin"); var vt := 0
	for m in [["than1",int(cfg.truong[4])],["than2",int(cfg.truong[4])],["ngoc1",4],["ngoc2",4]]:
		var co:int = m[1]*int(cfg.truong[5])*8
		vat.set_shader_parameter(m[0],ImageTexture.create_from_image(Image.create_from_data(m[1],int(cfg.truong[5]),false,Image.FORMAT_RGBAH,du.slice(vt,vt+co)))); vt += co
	vat.set_shader_parameter("r_khung",v4(cfg.khung)); vat.set_shader_parameter("r_than",v4(cfg.than)); vat.set_shader_parameter("r_ngoc",v4(cfg.ngoc)); vat.set_shader_parameter("r_truong",v4(cfg.truong)); vat.set_shader_parameter("tam",Vector2(cfg.tam[0],cfg.tam[1]))
	var than := Node2D.new(); than.material = vat; than.position = -Vector2(cfg.chan[0],cfg.chan[1]); add_child(than)
	than.draw.connect(func(): than.draw_rect(Rect2(cfg.khung[0],cfg.khung[1],cfg.khung[2],cfg.khung[3]),Color.WHITE))
	hoa = Node2D.new(); hoa.position = than.position; hoa.draw.connect(ve_hoa); add_child(hoa)
	var g := RandomNumberGenerator.new(); g.seed = 3
	for i in 11: canh.append([Vector2(g.randf_range(-330,120),g.randf_range(150,1150)),Vector2(g.randf_range(420,700),g.randf_range(120,300)),g.randf_range(0,TAU),g.randf_range(0,0.35)])
	visibility_changed.connect(func(): if is_visible_in_tree(): phat() else: set_process(false))	# hiện lại thì phát lại từ đầu
	phat()

func v4(a:Array) -> Vector4: return Vector4(a[0],a[1],a[2],a[3])

func phat():
	troi = 0.0; dat(0.0); set_process(true)

func _process(delta:float):
	troi += delta
	# giữ đồng hồ nhỏ để không mất độ chính xác khi để màn hình lâu
	if troi>=cfg.hien+cfg.lap: troi = cfg.hien+fmod(troi-cfg.hien,cfg.lap)
	dat(troi)

func dat(t:float):
	troi = t
	var a := TAU*(t-float(cfg.hien))/float(cfg.lap)
	vat.set_shader_parameter("song",Vector4(cos(a),sin(a),cos(2*a),sin(2*a)))
	vat.set_shader_parameter("q",clampf(t/cfg.hien,0.0,1.0))
	hoa.visible = t<cfg.hien; hoa.queue_redraw()

func ve_hoa():
	var t := troi/float(cfg.hien)
	for c in canh:
		var m := smoothstep(0.0,0.15,t-c[3])*(1.0-smoothstep(0.68,0.94,t))
		if m<=0.01: continue
		var vi:Vector2 = c[0]+Vector2(c[1].x*(t-c[3])*1.3,c[1].y*(t-c[3])+30*sin(c[2]+8*t))
		var day := 0.35+0.65*absf(sin(c[2]+7*t)); var d := PackedVector2Array()
		for i in 20:
			var g := TAU*i/20.0; d.append(Vector2(20*cos(g),13*day*sin(g)*(1.0-0.35*cos(g))))	# cánh hoa một đầu nhọn hơn
		hoa.draw_set_transform(vi,c[2]+4*t); hoa.draw_colored_polygon(d,Color(0.84,0.36,0.41,0.92*m)); d.append(d[0]); hoa.draw_polyline(d,Color(0.47,0.14,0.2,0.8*m),2.0,true); hoa.draw_line(Vector2(-14,0),Vector2(12,0),Color(0.59,0.2,0.25,0.6*m),1.5,true)
