extends SceneTree
# Chạy trong project của client: nạp từng gói bằng chính hàm của client. Đối số: file JSON {đường dẫn gói: số khung}.
func _init():
	var client = load("res://src/infra/content/asset_loader.gd").new(); var so = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var hong := 0
	for p in so:
		var clip:Dictionary = client.unit_clip(p)
		if not clip or clip.frames.size()!=int(so[p]):
			hong += 1; print("HONG ",p)
	print("DA_KIEM ",so.size()," HONG ",hong)
	quit(1 if hong else 0)
