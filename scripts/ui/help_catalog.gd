class_name HelpCatalog
extends RefCounted
## data/help.json 의 설명. {이름} 자리는 Balance 값으로 채우므로 수치를 고치면 설명도 따라 바뀐다.

const PATH: String = "res://data/help.json"

static var s_texts: Dictionary = {}


## {what, note, map, units, picks}
static func action(action_id: StringName) -> Dictionary:
	return section("actions")[action_id]


static func section(key: String) -> Variant:
	if s_texts.is_empty():
		s_texts = JSON.parse_string(FileAccess.get_file_as_string(PATH).format(Balance.help_values()))
	return s_texts[key]
