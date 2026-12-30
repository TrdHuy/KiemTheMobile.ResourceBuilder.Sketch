extends SceneTree
# Vẽ mọi khung của các hiệu ứng trong viec.json. Mỗi hướng ra một ảnh lưới, màu đã nhân alpha.

func _initialize():
	ve.call_deferred()

func anh(p:String) -> ImageTexture:
	return ImageTexture.create_from_image(Image.load_from_file(p))

func ve():
	var viec = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var nhieu := anh(viec.nhieu)
	for v in viec.ds:
		var o := int(v.o); var cot := int(v.cot); var n:int = v.t.size()
		var khung := SubViewport.new()
		khung.size = Vector2i(cot*o,ceili(float(n)/cot)*o)
		khung.transparent_bg = true; khung.disable_3d = true
		khung.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(khung)
		var shader:Shader = load("res://%s.gdshader"%v.shader)
		var vat = anh(v.vat) if v.vat else null
		var o_ve := []
		for i in n:
			var m := ShaderMaterial.new(); m.shader = shader
			m.set_shader_parameter("nhieu",nhieu); m.set_shader_parameter("t",v.t[i]); m.set_shader_parameter("hat_giong",v.hat_giong)
			if vat: m.set_shader_parameter("vat",vat)
			for k in v.thong_so:
				var x = v.thong_so[k]
				if x is String:
					var c := Color(x); m.set_shader_parameter(k,Vector3(c.r,c.g,c.b))
				else: m.set_shader_parameter(k,x)
			# Một đơn vị UV là 256 điểm ảnh, tâm hình ở 0,5. co và lech nằm trong UV nên shader không phải biết.
			var goc := Vector2(i%cot,i/cot)*o; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for p in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				st.set_uv(((p-Vector2(0.5,0.5))*o-Vector2(v.lech[0],v.lech[1]))/float(v.co)/256.0+Vector2(0.5,0.5))
				st.add_vertex(Vector3(p.x*o+goc.x,p.y*o+goc.y,0))
			var q := MeshInstance2D.new(); q.mesh = st.commit(); q.material = m; khung.add_child(q); o_ve.append(m)
		for h in v.huong.size():
			for m in o_ve: m.set_shader_parameter("huong",v.huong[h])
			await process_frame
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			if khung.get_texture().get_image().save_png("%s_%d.png"%[v.ra,h])!=OK: push_error("Không ghi được ảnh")
		khung.queue_free()
	quit()
