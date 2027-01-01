extends SceneTree
## 완성된 빌드(exe 또는 pck)를 열어 유료 에셋이 모두 들어 있고 불러와지는지 본다.

func _initialize() -> void:
	var pack: String = OS.get_cmdline_user_args()[0]
	if not ProjectSettings.load_resource_pack(pack):
		printerr("[에셋] 빌드를 열 수 없다: " + pack)
		quit(1)
		return
	var paid: Dictionary = (load("res://scripts/core/private_assets.gd") as GDScript).get_script_constant_map()["PAID"]
	var errors: int = 0
	for path: String in paid.values():
		if not ResourceLoader.exists(path) or load(path) == null:
			printerr("[에셋] 빌드에 없다: " + path)
			errors += 1
	print("%s: 유료 %d개 중 %d개 확인" % [pack.get_file(), paid.size(), paid.size() - errors])
	quit(1 if errors > 0 else 0)
