class_name ActionButton
extends Button
## 아이콘만 있는 무기 버튼. 설명은 그림이 있는 툴팁으로 보여 준다.

const ROW_SCENE: PackedScene = preload("res://scenes/action_info_row.tscn")
const TEXT_WIDTH: float = 190.0

var action_id: StringName


func setup(id: StringName, is_usable: bool, is_selected: bool) -> void:
	action_id = id
	icon = Icons.TEXTURES[id]
	tooltip_text = Icons.name_of(id)
	disabled = not is_usable
	set_pressed_no_signal(is_selected)


func _make_custom_tooltip(_for_text: String) -> Object:
	var row: ActionInfoRow = ROW_SCENE.instantiate()
	row.get_node(^"%Text").custom_minimum_size.x = TEXT_WIDTH
	row.setup(action_id)
	return row
