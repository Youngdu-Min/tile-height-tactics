class_name ActionButton
extends Button
## 아이콘만 있는 행동 버튼. 카드는 왼쪽 위에 비용 결정이 붙는다.

var action_id: StringName


## cost 가 음수면 비용 배지를 숨긴다.
func setup(id: StringName, cost: int, is_usable: bool, is_selected: bool) -> void:
	action_id = id
	icon = Icons.TEXTURES[id]
	tooltip_text = Icons.tooltip_of(id)
	disabled = not is_usable
	set_pressed_no_signal(is_selected)
	$Cost.visible = cost >= 0
	$Cost/Value.text = str(cost)
	$Cost.modulate.a = 1.0 if is_usable else 0.4
