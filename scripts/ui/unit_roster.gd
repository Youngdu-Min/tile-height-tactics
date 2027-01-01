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
		row.queue_free()
	m_rows.clear()
	for unit: BattleUnit in state.alive_units(true):
		var row: RosterRow = ROW_SCENE.instantiate()
		add_child(row)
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


## 그 유닛의 무기 버튼 가운데 weapons 만 깜박인다. 나머지 칸은 멈춘다.
func blink_weapons(unit_id: int, weapons: Array[StringName]) -> void:
	var none: Array[StringName] = []
	for row_id: int in m_rows:
		m_rows[row_id].blink_weapons(weapons if row_id == unit_id else none)


## 고른 아군의 몇 번째 무기 버튼을 누른다.
func press_weapon(index: int) -> void:
	for row: RosterRow in m_rows.values():
		row.press_weapon(index)


func button_of(unit_id: int, action_id: StringName) -> ActionButton:
	return m_rows[unit_id].button_of(action_id)


## 그 유닛의 칸. 없으면 null
func row_of(unit_id: int) -> RosterRow:
	return m_rows.get(unit_id)
