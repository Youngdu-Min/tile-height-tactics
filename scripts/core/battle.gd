class_name Battle
extends RefCounted
## 전투 하나의 진행: 시작 배치, 행동 실행, 턴 종료, 되돌리기, 계측.

var state: BattleState
var stage_index: int = 0
var stage: Dictionary
var is_debug_used: bool = false
## 턴 되돌리기를 이미 썼는지. 전투당 한 번이다.
var is_turn_undone: bool = false

var m_turn_start: BattleState
## 아직 취소할 수 있는 이동마다, 움직인 유닛과 그 직전 상태
var m_moved_ids: Array[int] = []
var m_move_starts: Array[BattleState] = []
## 이번 턴에 무기나 카드를 썼는지
var m_has_acted: bool = false


## definition 을 주면 목록의 스테이지 대신 그 정의로 시작한다.
func _init(index: int, definition: Dictionary = {}) -> void:
	stage_index = index
	stage = StageCatalog.all()[index] if definition.is_empty() else definition
	state = BattleState.new()
	state.has_flood = stage.flood
	for row: Array in stage.heights:
		state.heights.append_array(PackedInt32Array(row))
	state.tile_hps.resize(state.heights.size())
	state.tile_hps.fill(Balance.TILE_HP)
	for crack: Array in stage.cracks:
		state.tile_hps[BattleState.index_of(StageCatalog.to_cell(crack))] = int(crack[2])
	for type: StringName in BattleUnit.PLAYER_TYPES:
		if stage.players.has(type):
			_add_unit(type, StageCatalog.to_cell(stage.players[type]), true, "")
	var counts: Dictionary[StringName, int] = {}
	for enemy: Array in stage.enemies:
		var type: StringName = StringName(enemy[0])
		var is_repeated: bool = stage.enemies.filter(func(other: Array) -> bool: return other[0] == enemy[0]).size() > 1
		counts[type] = counts.get(type, 0) + 1
		_add_unit(type, Vector2i(int(enemy[1]), int(enemy[2])), false, "AB"[counts[type] - 1] if is_repeated else "", enemy.size() > 3 and enemy[3] == StageCatalog.ELITE)
	state.deck = Deck.from_counts(stage.deck, Balance.DECK_SEED + index)
	EnemyBrain.plan_all(state)
	mark_turn_start()


func is_tutorial() -> bool:
	return stage_index == StageCatalog.TUTORIAL_INDEX


## 카드는 unit_id 를 -1로 넘긴다. 프리뷰도 복제본에 이 함수를 그대로 쓴다.
static func perform(target_state: BattleState, unit_id: int, action_id: StringName, picks: Array[Vector2i]) -> void:
	target_state.events = []
	target_state.begin_action()
	var old_cells: Array[Vector2i] = []
	for unit: BattleUnit in target_state.units:
		old_cells.append(unit.cell)
	var old_heights: PackedInt32Array = target_state.heights.duplicate()
	var action_name: String
	if unit_id < 0:
		CardRules.use(target_state, action_id, picks)
		action_name = CardRules.NAMES[action_id]
	else:
		WeaponRules.use(target_state, target_state.units[unit_id], action_id, picks[0])
		action_name = WeaponRules.NAMES[action_id]
	target_state.apply_collapse_falls(old_cells, old_heights)
	target_state.drown_units()
	target_state.note_chain()
	if unit_id < 0:
		target_state.energy -= Balance.CARD_COST[action_id]
		target_state.deck.discard(action_id)
	else:
		target_state.units[unit_id].has_acted = true
	target_state.current_record.actions.append(action_name)
	target_state.add_log(action_name)


## 무기나 카드를 쓴다. 그 앞의 이동은 모두 확정된다.
func act(unit_id: int, action_id: StringName, picks: Array[Vector2i]) -> void:
	m_has_acted = true
	_forget_moves()
	perform(state, unit_id, action_id, picks)
	finish_if_cleared()


func move_unit(unit: BattleUnit, goal: Movement.Step) -> void:
	m_moved_ids.append(unit.id)
	m_move_starts.append(_snapshot())
	state.events = []
	Movement.walk(state, unit, goal)
	unit.has_moved = true
	state.add_log("%s 이동" % unit.display_name)


## 환경(홍수·익사) → 적(예고 실행 → 이동) → 익사 → 새 예고 → 승패
func end_turn() -> void:
	_forget_moves()
	state.events = []
	state.phase = BattleState.Phase.ENVIRONMENT
	if state.has_flood and state.turn % Balance.FLOOD_INTERVAL == 0 and state.flood_level < Balance.FLOOD_MAX:
		state.flood_level += 1
		state.events.append(BattleEvent.create(BattleEvent.Kind.FLOOD, Vector2i.ZERO, -1, state.flood_level))
		state.add_log("수위 %d" % state.flood_level)
	state.drown_units()
	state.phase = BattleState.Phase.ENEMY
	for enemy: BattleUnit in state.units:
		if not enemy.is_dead and not enemy.is_player:
			_run_enemy(enemy)
	state.drown_units()
	EnemyBrain.plan_all(state)
	_close_turn()
	if state.is_over():
		return
	state.turn += 1
	state.phase = BattleState.Phase.PLAYER
	state.energy = Balance.ENERGY_PER_TURN
	state.deck.discard_hand()
	state.deck.draw_hand()
	for unit: BattleUnit in state.alive_units(true):
		unit.has_moved = false
		unit.has_acted = false
	mark_turn_start()


## 지금 상태를 이번 턴의 처음으로 삼는다.
func mark_turn_start() -> void:
	m_has_acted = false
	_forget_moves()
	m_turn_start = _snapshot()


func can_undo_move() -> bool:
	return state.phase == BattleState.Phase.PLAYER and not is_tutorial() and not m_move_starts.is_empty()


## 마지막 이동을 취소하고 그 유닛의 id 를 돌려준다.
func undo_move() -> int:
	state = m_move_starts.pop_back()
	return m_moved_ids.pop_back()


func can_undo_turn() -> bool:
	return state.phase == BattleState.Phase.PLAYER and not is_tutorial() and not is_turn_undone and (m_has_acted or not m_move_starts.is_empty())


func undo_turn() -> void:
	is_turn_undone = true
	state = m_turn_start
	mark_turn_start()


## 내 턴에 적을 전멸시켰으면 턴 종료를 기다리지 않고 이긴다.
func finish_if_cleared() -> void:
	if not state.is_over() and state.alive_units(false).is_empty():
		_close_turn()


## 계측 {turns, terrain_turns, kills, environment_kills, longest_chain}
func metrics() -> Dictionary:
	var result: Dictionary = {turns = state.turn_records.size(), terrain_turns = 0, kills = 0, environment_kills = 0, longest_chain = 0}
	for record: TurnRecord in state.turn_records:
		result.terrain_turns += int(record.has_terrain)
		result.kills += record.kill_causes.size()
		for cause: StringName in record.kill_causes:
			result.environment_kills += int(BattleState.ENVIRONMENT_CAUSES.has(cause))
		result.longest_chain = maxi(result.longest_chain, record.chain)
	return result


func _run_enemy(enemy: BattleUnit) -> void:
	if state.is_stunned(enemy):
		state.add_log("%s 경직" % enemy.display_name)
		enemy.intent = null
		return
	state.begin_chain()
	var has_charged: bool = EnemyBrain.execute(state, enemy)
	if state.is_bound(enemy):
		if not enemy.is_dead:
			state.add_log("%s 속박" % enemy.display_name)
	elif not enemy.is_dead and not has_charged:
		EnemyBrain.move(state, enemy)
	state.note_chain()


func _forget_moves() -> void:
	m_moved_ids.clear()
	m_move_starts.clear()


## copy() 는 지난 기록을 빼므로 따로 챙긴다.
func _snapshot() -> BattleState:
	var snapshot: BattleState = state.copy()
	snapshot.logs = state.logs.duplicate()
	snapshot.turn_records = state.turn_records.duplicate()
	return snapshot


## 이번 턴의 기록을 남기고 승패를 가린다.
func _close_turn() -> void:
	state.current_record.turn = state.turn
	state.turn_records.append(state.current_record)
	state.current_record = TurnRecord.new()
	_judge()


func _judge() -> void:
	if state.alive_units(false).is_empty():
		state.is_won = true
		state.over_reason = "적 전멸"
	elif state.alive_units(true).is_empty():
		state.over_reason = "아군 전멸"
	else:
		return
	state.phase = BattleState.Phase.OVER


func _add_unit(type: StringName, cell: Vector2i, is_player: bool, suffix: String, is_elite: bool = false) -> void:
	state.units.append(BattleUnit.create(state.units.size(), type, cell, is_player, suffix, is_elite))
