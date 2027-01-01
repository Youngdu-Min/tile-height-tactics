class_name Progress
extends RefCounted
## 열린 스테이지 수를 기기에 저장한다(웹은 브라우저에). 파일이 없거나 읽을 수 없으면 처음부터 시작한다.

const PATH: String = "user://progress.cfg"
const SECTION: String = "stages"
const KEY: String = "unlocked"


static func load_unlocked() -> int:
	var file: ConfigFile = ConfigFile.new()
	if file.load(PATH) != OK:
		return 1
	var value: Variant = file.get_value(SECTION, KEY, 1)
	return clampi(value, 1, StageCatalog.all().size()) if value is int else 1


## 이미 더 많이 열려 있으면 그대로 둔다.
static func save_unlocked(count: int) -> void:
	if count <= load_unlocked():
		return
	var file: ConfigFile = ConfigFile.new()
	file.set_value(SECTION, KEY, count)
	if file.save(PATH) != OK:
		push_warning("진행을 저장하지 못함: %s" % PATH)
