class_name TurnPanel
extends Control
## 오른쪽 위: 회전, 도움말, 메뉴 버튼과 그 밑의 남은 턴(시계), 홍수 수위

signal rotate_requested(direction: int)
signal help_requested
signal menu_requested


func _ready() -> void:
	%RotateLeft.pressed.connect(rotate_requested.emit.bind(-1))
	%RotateRight.pressed.connect(rotate_requested.emit.bind(1))
	%Help.pressed.connect(help_requested.emit)
	%Menu.pressed.connect(menu_requested.emit)


func update_state(state: BattleState) -> void:
	var turns_left: int = maxi(0, state.turn_limit - state.turn + 1)
	%Turns.text = str(turns_left)
	%Clock.tooltip_text = "남은 턴 %d/%d" % [turns_left, state.turn_limit]
	%Flood.visible = state.has_flood
	%Flood.tooltip_text = "수위 %d/%d" % [state.flood_level, Balance.FLOOD_MAX]
	%FloodPips.set_counts(state.flood_level, Balance.FLOOD_MAX)


func update_view(is_flat: bool) -> void:
	%RotateLeft.disabled = is_flat
	%RotateRight.disabled = is_flat
