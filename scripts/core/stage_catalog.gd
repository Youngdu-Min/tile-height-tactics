class_name StageCatalog
extends RefCounted
## data/stages.json 의 스테이지 정의. 맵·덱·적 배치는 그 파일만 고치면 된다.

const PATH: String = "res://data/stages.json"
## 연습. 번호가 밀리지 않도록 목록에 넣지 않는다.
const TUTORIAL_PATH: String = "res://data/tutorial.json"
const TUTORIAL_INDEX: int = -1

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


static func win_condition(stage: Dictionary) -> String:
	return "%d턴 안에 적 전멸" % stage.turn_limit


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
