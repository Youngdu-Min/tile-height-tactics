class_name StageCatalog
extends RefCounted
## data/stages.json 의 스테이지 정의. 맵·덱·적 배치는 그 파일만 고치면 된다.

const PATH: String = "res://data/stages.json"
## 연습. 번호가 밀리지 않도록 목록에 넣지 않는다.
const TUTORIAL_PATH: String = "res://data/tutorial.json"
const TUTORIAL_INDEX: int = -1
## 적 항목 [종류, x, y] 뒤에 붙이면 정예가 된다.
const ELITE: String = "elite"
const WIN_CONDITION: String = "적 전멸"

static var s_stages: Array[Dictionary] = []
static var s_tutorial: Dictionary = {}


static func all() -> Array[Dictionary]:
	if s_stages.is_empty():
		s_stages.assign(JSON.parse_string(FileAccess.get_file_as_string(PATH)))
	return s_stages


static func tutorial() -> Dictionary:
	if s_tutorial.is_empty():
		s_tutorial = JSON.parse_string(FileAccess.get_file_as_string(TUTORIAL_PATH))
	return s_tutorial


## 그 스테이지의 시작 높이를 파일에 쓴다. 높이 숫자만 바꾸고 나머지 글자는 그대로 둔다. 에디터에서 실행할 때만 된다.
static func save_heights(index: int) -> bool:
	var text: String = FileAccess.get_file_as_string(PATH)
	var blocks: Array[RegExMatch] = RegEx.create_from_string("\"heights\"\\s*:\\s*\\[[\\d\\s,\\[\\]]*\\]").search_all(text)
	if index < 0 or blocks.size() != all().size():
		return false
	var heights: Array = []
	for row: Array in all()[index].heights:
		heights.append_array(row)
	var block: RegExMatch = blocks[index]
	var numbers: Array[RegExMatch] = RegEx.create_from_string("\\d+").search_all(text, block.get_start(), block.get_end())
	if numbers.size() != heights.size():
		return false
	for order: int in range(numbers.size() - 1, -1, -1):
		text = text.substr(0, numbers[order].get_start()) + str(int(heights[order])) + text.substr(numbers[order].get_end())
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	return file != null and file.store_string(text)


static func to_cell(values: Array) -> Vector2i:
	return Vector2i(int(values[0]), int(values[1]))


## 그 스테이지에서 쓸 수 있는 행동 전부: 이동, 유닛 무기, 덱 카드
static func actions_of(stage: Dictionary) -> Array[StringName]:
	var actions: Array[StringName] = [&"move"]
	for type: String in stage.units:
		actions.append_array(WeaponRules.OF[StringName(type)])
	for card_id: String in stage.deck:
		actions.append(StringName(card_id))
	return actions


## 카드가 처음 덱에 들어오는 스테이지 번호(1부터). 없으면 0
static func unlock_stage_of(action_id: StringName) -> int:
	for index: int in all().size():
		if actions_of(all()[index]).has(action_id):
			return index + 1
	return 0
