class_name ActionButton
extends Button
## 아이콘과 단축키 글자만 있는 무기 버튼. 설명은 그림이 있는 툴팁으로 보여 준다.

const ROW_SCENE: PackedScene = preload("res://scenes/action_info_row.tscn")
const TEXT_WIDTH: float = 190.0

var action_id: StringName


func setup(id: StringName, is_usable: bool, is_selected: bool) -> void:
	action_id = id
	icon = Icons.TEXTURES[id]
	tooltip_text = Icons.name_of(id)
	disabled = not is_usable
	set_pressed_no_signal(is_selected)


## 오른쪽 아래에 적는 단축키
func show_key(text: String) -> void:
	%Key.text = text


func fade_key(opacity: float) -> void:
	%Key.modulate.a = opacity


func _make_custom_tooltip(_for_text: String) -> Object:
	var row: ActionInfoRow = ROW_SCENE.instantiate()
	row.get_node(^"%Text").custom_minimum_size.x = TEXT_WIDTH
	row.setup(action_id)
	return row
