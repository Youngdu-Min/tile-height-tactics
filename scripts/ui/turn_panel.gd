class_name TurnPanel
extends Control
## 오른쪽 위: 회전, 도움말, 메뉴 버튼과 그 밑의 홍수 수위

signal rotate_requested(direction: int)
signal help_requested
signal menu_requested


func _ready() -> void:
	%RotateLeft.pressed.connect(rotate_requested.emit.bind(-1))
	%RotateRight.pressed.connect(rotate_requested.emit.bind(1))
	%Help.pressed.connect(help_requested.emit)
	%Menu.pressed.connect(menu_requested.emit)


func update_state(state: BattleState) -> void:
	%Flood.visible = state.has_flood
	%Flood.tooltip_text = "수위 %d/%d" % [state.flood_level, Balance.FLOOD_MAX]
	%FloodPips.set_counts(state.flood_level, Balance.FLOOD_MAX)


## 왼쪽, 오른쪽 회전 버튼의 밝기(0~1)
func glow_rotate(amounts: Vector2) -> void:
	%RotateLeft.modulate = Color.WHITE.lerp(Color(2.4, 2.0, 0.8), amounts.x)
	%RotateRight.modulate = Color.WHITE.lerp(Color(2.4, 2.0, 0.8), amounts.y)


func update_view(is_flat: bool) -> void:
	%RotateLeft.disabled = is_flat
	%RotateRight.disabled = is_flat
