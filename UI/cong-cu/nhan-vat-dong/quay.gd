extends "../smoke.gd"
# Quay nhân vật chuyển động trong project ktmcli để đo giật và để xem.
# godot --path client --write-movie ra/a.png --fixed-fps 60 --script .../quay.gd -- --bo=<UI/Style> --nv=nam|nu|doi
func may(ten:String, lech:float):
	var g:String = get_script().resource_path.get_base_dir()+"/"
	var m = load(g+"nhan_vat_dong.gd").new(); goc.add_child(m); m.nap(bo+"/asset/nhan-vat-dong/"+ten,load(bo+"/asset/nhan-vat-dong/nhan_vat_dong.gdshader"))
	m.position = Vector2(KHUNG.x/2+lech,846); m.scale = Vector2.ONE*710/float(m.cfg.cao)
func chay():
	var nv := "nam"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--nv="): nv = a.substr(5)
	root.size = Vector2i(KHUNG); root.content_scale_size = Vector2i(KHUNG); root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	goc = Control.new(); goc.size = KHUNG; root.add_child(goc); await process_frame
	if nv=="doi":
		nen("nen_nhan_vat"); may("nam",-330); may("nu",330)
		for i in 540: await process_frame
	else:
		var n := ColorRect.new(); n.color = Color("d9cfbd"); n.size = KHUNG; goc.add_child(n); may(nv,0)
		for i in 285: await process_frame
	quit()
