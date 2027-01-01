extends SceneTree
## 유료 에셋 점검. 공개 파일이 유료 에셋을 직접 가리키면 실패한다. `-- --release`를 붙이면 유료 파일이 모두 있어야 통과한다.

const PRIVATE_DIR: String = "res://assets_private"
const TABLE: String = "res://scripts/core/private_assets.gd"
const SKIPPED: Array[String] = ["res://assets_private", "res://tests", "res://tools", "res://docs", "res://tasks", "res://reference", "res://build", "res://web"]
const TEXT_TYPES: Array[String] = ["gd", "tscn", "tres", "json", "gdshader", "gdshaderinc", "godot"]

var m_errors: int = 0


func _initialize() -> void:
	var is_release: bool = OS.get_cmdline_user_args().has("--release")
	for free_path: String in PrivateAssets.PAID:
		_check_loads(free_path)
		var paid_path: String = PrivateAssets.PAID[free_path]
		if not paid_path.begins_with(PRIVATE_DIR + "/"):
			_fail("표의 유료 경로가 assets_private 밖이다: " + paid_path)
		if is_release or FileAccess.file_exists(paid_path):
			_check_loads(paid_path)
	var private_ids: Array[String] = []
	if DirAccess.dir_exists_absolute(PRIVATE_DIR):
		_collect_ids(PRIVATE_DIR, private_ids)
	_scan("res://", private_ids)
	print("유료 %d개, 오류 %d개" % [PrivateAssets.PAID.size(), m_errors])
	quit(1 if m_errors > 0 else 0)


func _check_loads(path: String) -> void:
	if not ResourceLoader.exists(path) or load(path) == null:
		_fail("불러올 수 없다: " + path)


func _collect_ids(folder: String, ids: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		var id: int = ResourceLoader.get_resource_uid(folder.path_join(file))
		if id != ResourceUID.INVALID_ID:
			ids.append(ResourceUID.id_to_text(id))
	for child: String in DirAccess.get_directories_at(folder):
		_collect_ids(folder.path_join(child), ids)


func _scan(folder: String, private_ids: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		var path: String = folder.path_join(file)
		if path == TABLE or not TEXT_TYPES.has(file.get_extension()):
			continue
		var text: String = FileAccess.get_file_as_string(path)
		if text.contains("assets_private") or private_ids.any(func(id: String) -> bool: return text.contains(id)):
			_fail("유료 에셋을 직접 가리킨다: " + path)
	for child: String in DirAccess.get_directories_at(folder):
		var path: String = folder.path_join(child)
		if not child.begins_with(".") and not SKIPPED.has(path):
			_scan(path, private_ids)


func _fail(message: String) -> void:
	m_errors += 1
	printerr("[에셋] " + message)
