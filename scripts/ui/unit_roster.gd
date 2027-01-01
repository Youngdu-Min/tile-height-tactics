class_name UnitRoster
extends VBoxContainer
## 왼쪽 위 아군 목록. 누르면 그 유닛을 고른다.

signal unit_chosen(unit_id: int)

const ROW_SCENE: PackedScene = preload("res://scenes/roster_row.tscn")

var m_rows: Dictionary[int, RosterRow] = {}


func load_units(state: BattleState) -> void:
	for row: RosterRow in m_rows.values():
		row.queue_free()
	m_rows.clear()
	for unit: BattleUnit in state.alive_units(true):
		var row: RosterRow = ROW_SCENE.instantiate()
		add_child(row)
		row.setup(unit)
		row.pressed.connect(unit_chosen.emit.bind(unit.id))
		m_rows[unit.id] = row


func update_state(state: BattleState, selection: BoardMarks.Selection) -> void:
	for unit_id: int in m_rows:
		m_rows[unit_id].update_state(state, state.units[unit_id])
	update_selection(state, selection)


## 연출이 시작될 때는 체력을 미리 보이지 않게 이것만 부른다.
func update_selection(state: BattleState, selection: BoardMarks.Selection) -> void:
	for unit_id: int in m_rows:
		m_rows[unit_id].set_open(unit_id == selection.unit_id and not state.units[unit_id].is_dead)
