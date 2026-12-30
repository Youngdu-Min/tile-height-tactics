class_name UnitRoster
extends VBoxContainer
## 왼쪽 위 아군 목록. 누르면 그 유닛을 고르고, 고른 칸에서 무기를 고른다.

signal unit_chosen(unit_id: int)
signal action_chosen(action_id: StringName)
signal action_hovered(action_id: StringName)

const ROW_SCENE: PackedScene = preload("res://scenes/roster_row.tscn")

var m_rows: Dictionary[int, RosterRow] = {}


func load_units(state: BattleState) -> void:
	for row: RosterRow in m_rows.values():
		row.get_parent().queue_free()
	m_rows.clear()
	for unit: BattleUnit in state.alive_units(true):
		var row: RosterRow = ROW_SCENE.instantiate()
		# 골라서 커져도 다른 칸이 밀리지 않게 자리를 미리 비워 둔다.
		var slot: Control = Control.new()
		slot.custom_minimum_size.y = RosterRow.OPEN_HEIGHT
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(slot)
		slot.add_child(row)
		row.setup(unit)
		row.pressed.connect(unit_chosen.emit.bind(unit.id))
		row.action_chosen.connect(action_chosen.emit)
		row.action_hovered.connect(action_hovered.emit)
		m_rows[unit.id] = row


func update_state(state: BattleState, selection: BoardMarks.Selection) -> void:
	for unit_id: int in m_rows:
		m_rows[unit_id].update_state(state, state.units[unit_id])
	update_weapons(state, selection)


## 연출이 시작될 때는 체력을 미리 보이지 않게 이것만 부른다.
func update_weapons(state: BattleState, selection: BoardMarks.Selection) -> void:
	for unit_id: int in m_rows:
		m_rows[unit_id].update_weapons(state, state.units[unit_id], selection)
