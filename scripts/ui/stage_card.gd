class_name StageCard
extends PanelContainer
## 스테이지 하나: 규모, 쓸 수 있는 행동(노랑 = 새로 열림), 승리 조건

signal chosen


func _ready() -> void:
	%Start.pressed.connect(chosen.emit)


func setup(stage: Dictionary, is_unlocked: bool, is_cleared: bool) -> void:
	%Title.text = stage.name
	%Size.text = "아군 %d · 적 %d · %d턴" % [stage.units.size(), stage.enemies.size(), stage.turn_limit]
	%WinCondition.text = StageCatalog.win_condition(stage) if is_unlocked else "잠김"
	%Start.visible = is_unlocked
	%Start.text = "다시 하기" if is_cleared else "시작"
	modulate.a = 1.0 if is_unlocked else 0.45
	var actions: Array[StringName] = StageCatalog.actions_of(stage)
	if stage.flood:
		actions.append(&"flood")
	for action_id: StringName in actions:
		_add_icon(action_id, stage.unlock.has(action_id))


func _add_icon(action_id: StringName, is_new: bool) -> void:
	var box: PanelContainer = PanelContainer.new()
	box.theme_type_variation = &"IconBoxNew" if is_new else &"IconBox"
	box.tooltip_text = Icons.name_of(action_id)
	var icon: TextureRect = TextureRect.new()
	icon.texture = Icons.TEXTURES[action_id]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(17, 17)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.modulate = Color(0.08, 0.08, 0.08) if is_new else Color.WHITE
	box.add_child(icon)
	%Icons.add_child(box)
