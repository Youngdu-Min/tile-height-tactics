class_name SidePanel
extends PanelContainer
## 보조 패널(P): 선택 유닛, 적 예고 목록, 높이 디버그, 지표, 로그

## 0이면 디버그 편집을 끈다.
signal debug_height_changed(change: int)
signal intents_toggled
signal save_requested

@onready var m_text: RichTextLabel = %Text
@onready var m_log: RichTextLabel = %Log
@onready var m_debug_buttons: Dictionary[int, Button] = {1: %Raise, -1: %Lower, 0: %Off}


func _ready() -> void:
	%Intents.pressed.connect(intents_toggled.emit)
	%Save.pressed.connect(save_requested.emit)
	%Save.visible = OS.has_feature("editor")  # 내보낸 게임은 res:// 에 쓸 수 없다
	for change: int in m_debug_buttons:
		m_debug_buttons[change].pressed.connect(func() -> void: debug_height_changed.emit(change))


func update_state(battle: Battle, selected_id: int, is_showing_intents: bool, debug_change: int) -> void:
	var state: BattleState = battle.state
	%Intents.set_pressed_no_signal(is_showing_intents)
	%Raise.set_pressed_no_signal(debug_change == 1)
	%Lower.set_pressed_no_signal(debug_change == -1)
	var lines: Array[String] = ["[b]선택 유닛[/b]"]
	if selected_id >= 0:
		var unit: BattleUnit = state.units[selected_id]
		lines.append("%s  HP %d/%d · (%d,%d)%s" % [unit.display_name, unit.hp, unit.max_hp, unit.cell.x, unit.cell.y, " · [color=#ff7777]경직[/color]" if state.is_stunned(unit) else ""])
	else:
		lines.append("[color=#9a9aa4]없음[/color]")
	lines.append("\n[b]적 예고[/b]")
	if is_showing_intents:
		for enemy: BattleUnit in state.alive_units(false):
			lines.append("%s (%d,%d) HP %d/%d · %s" % [enemy.display_name, enemy.cell.x, enemy.cell.y, enemy.hp, enemy.max_hp, BattleReport.intent_text(state, enemy)])
	else:
		lines.append("[color=#9a9aa4]꺼짐[/color]")
	lines.append("\n[b]지표[/b]")
	lines.append_array(BattleReport.metric_lines(battle.metrics()))
	if battle.is_debug_used:
		lines.append("[color=#ff7777]디버그 높이 편집 사용[/color]")
	m_text.text = "\n".join(lines)
	var recent: Array[String] = state.logs.slice(-40)
	recent.reverse()
	m_log.text = "\n".join(recent)
