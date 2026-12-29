class_name BattleState
extends RefCounted
## 전투의 전체 상태와 기본 규칙(높이·피해·낙사·붕괴·충돌). 화면을 모른다.
## 프리뷰는 copy() 한 복제본에 실제와 같은 함수를 실행해서 얻는다.

enum Phase { PLAYER, ENVIRONMENT, ENEMY, OVER }

const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const CAUSE_NAMES: Dictionary[StringName, String] = {
	&"fall": "낙사", &"collapse": "붕괴 낙사", &"drown": "익사", &"collide": "충돌", &"direct": "직접 피해", &"enemy": "적 공격",
}
const ENVIRONMENT_CAUSES: Array[StringName] = [&"fall", &"collapse", &"drown"]

var turn: int = 1
var turn_limit: int = 6
var phase: Phase = Phase.PLAYER
var is_won: bool = false
var over_reason: String = ""
var energy: int = Balance.ENERGY_PER_TURN
var has_flood: bool = false
var flood_level: int = 0
var deck: Deck
var units: Array[BattleUnit] = []
var heights: PackedInt32Array = []
var tile_hps: PackedInt32Array = []

var events: Array[BattleEvent] = []
## 직전 행동이 닿은 칸 → 밀린 방향(없으면 ZERO). 프리뷰의 노란 영역
var touched: Dictionary[Vector2i, Vector2i] = {}
## 직전 행동에서 버킷 물이 덮은 칸
var wet_cells: Array[Vector2i] = []
var chain: int = 0
var logs: Array[String] = []
var turn_records: Array[TurnRecord] = []
var current_record: TurnRecord = TurnRecord.new()
var is_debug_editing: bool = false

var m_seen_depths: Dictionary[int, bool] = {}
var m_spread_cells: Dictionary[Vector2i, bool] = {}


func copy() -> BattleState:
	var state: BattleState = BattleState.new()
	state.turn = turn
	state.turn_limit = turn_limit
	state.phase = phase
	state.is_won = is_won
	state.over_reason = over_reason
	state.energy = energy
	state.has_flood = has_flood
	state.flood_level = flood_level
	state.deck = deck.copy()
	for unit: BattleUnit in units:
		state.units.append(unit.copy())
	state.heights = heights.duplicate()
	state.tile_hps = tile_hps.duplicate()
	state.current_record = current_record.copy()
	return state


static func all_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for row: int in Balance.GRID_SIZE:
		for column: int in Balance.GRID_SIZE:
			cells.append(Vector2i(column, row))
	return cells


static func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < Balance.GRID_SIZE and cell.y < Balance.GRID_SIZE


static func distance(from: Vector2i, to: Vector2i) -> int:
	return absi(from.x - to.x) + absi(from.y - to.y)


static func index_of(cell: Vector2i) -> int:
	return cell.y * Balance.GRID_SIZE + cell.x


func height(cell: Vector2i) -> int:
	return heights[index_of(cell)]


func tile_hp(cell: Vector2i) -> int:
	return tile_hps[index_of(cell)]


func is_over() -> bool:
	return phase == Phase.OVER


func is_flooded(cell: Vector2i) -> bool:
	return flood_level > height(cell)


## 수위가 끝까지 오르면 잠기는 칸
func will_flood(cell: Vector2i) -> bool:
	return has_flood and Balance.FLOOD_MAX > height(cell)


## 이 칸이 잠기는 턴. 잠기지 않으면 0
func flood_turn(cell: Vector2i) -> int:
	if not will_flood(cell) or is_flooded(cell):
		return 0
	var next_rise: int = ceili(float(turn) / Balance.FLOOD_INTERVAL) * Balance.FLOOD_INTERVAL
	return next_rise + (height(cell) - flood_level) * Balance.FLOOD_INTERVAL


func unit_at(cell: Vector2i) -> BattleUnit:
	for unit: BattleUnit in units:
		if not unit.is_dead and unit.cell == cell:
			return unit
	return null


func alive_units(is_player: bool) -> Array[BattleUnit]:
	return units.filter(func(unit: BattleUnit) -> bool: return not unit.is_dead and unit.is_player == is_player)


func is_stunned(unit: BattleUnit) -> bool:
	return unit.stunned_through >= turn


func is_bound(unit: BattleUnit) -> bool:
	return unit.bound_through >= turn


## 적은 이번 적 차례를, 아군은 다음 턴을 잃는다.
func stun(unit: BattleUnit, turns: int) -> void:
	unit.stunned_through = maxi(unit.stunned_through, _status_end(unit, turns))


func bind(unit: BattleUnit, turns: int) -> void:
	unit.bound_through = maxi(unit.bound_through, _status_end(unit, turns))


func add_log(message: String) -> void:
	logs.append("T%d %s" % [turn, message])


func touch(cell: Vector2i, direction: Vector2i = Vector2i.ZERO) -> void:
	touched[cell] = direction


func begin_action() -> void:
	touched = {}
	wet_cells = []
	begin_chain()


func begin_chain() -> void:
	chain = 0
	m_seen_depths = {}
	m_spread_cells = {}


func note_chain() -> void:
	current_record.chain = maxi(current_record.chain, chain)


func set_height(cell: Vector2i, new_height: int) -> void:
	new_height = clampi(new_height, 0, Balance.MAX_HEIGHT)
	if new_height == height(cell):
		return
	heights[index_of(cell)] = new_height
	events.append(BattleEvent.create(BattleEvent.Kind.HEIGHT, cell, -1, new_height))
	if phase == Phase.PLAYER and not is_debug_editing:
		current_record.has_terrain = true


## 내구가 0이 되면 높이 -1로 무너지고 내구가 복구되며, 인접 4타일로 피해가 번진다.
func damage_tile(cell: Vector2i, amount: int, depth: int = 0) -> void:
	if depth > 0:  # 번진 피해는 한 행동에서 타일당 한 번
		if m_spread_cells.has(cell):
			return
		m_spread_cells[cell] = true
	var left: int = tile_hp(cell) - amount
	if left > 0:
		tile_hps[index_of(cell)] = left
		events.append(BattleEvent.create(BattleEvent.Kind.TILE_HP, cell, -1, left))
		return
	tile_hps[index_of(cell)] = Balance.TILE_HP
	events.append(BattleEvent.create(BattleEvent.Kind.COLLAPSE, cell, -1, Balance.TILE_HP))
	set_height(cell, height(cell) - 1)
	add_log("(%d,%d) 붕괴 → 높이 %d" % [cell.x, cell.y, height(cell)])
	if depth > 0 and not m_seen_depths.has(depth):  # 연쇄 길이는 번진 단계 수로 센다
		m_seen_depths[depth] = true
		chain += 1
	if depth >= Balance.COLLAPSE_CHAIN_MAX:
		return
	for direction: Vector2i in DIRECTIONS:
		if is_inside(cell + direction):
			damage_tile(cell + direction, Balance.COLLAPSE_SPREAD, depth + 1)


func kill(unit: BattleUnit, cause: StringName) -> void:
	if unit.is_dead:
		return
	unit.is_dead = true
	unit.hp = maxi(0, unit.hp)
	unit.death_cause = cause
	var event: BattleEvent = BattleEvent.create(BattleEvent.Kind.DIE, unit.cell, unit.id)
	event.cause = cause
	events.append(event)
	add_log("%s 사망 (%s)" % [unit.display_name, CAUSE_NAMES[cause]])
	if not unit.is_player:
		current_record.kill_names.append(unit.display_name)
		current_record.kill_causes.append(cause)


func damage(unit: BattleUnit, amount: int, cause: StringName) -> void:
	if unit.is_dead:
		return
	unit.hp -= amount
	var event: BattleEvent = BattleEvent.create(BattleEvent.Kind.DAMAGE, unit.cell, unit.id, maxi(0, unit.hp))
	event.cause = cause
	events.append(event)
	add_log("%s -%d (%s)" % [unit.display_name, amount, CAUSE_NAMES[cause]])
	if unit.hp <= 0:
		kill(unit, cause)


func collide(mover: BattleUnit, blocker: BattleUnit) -> void:
	add_log("%s → %s 충돌" % [mover.display_name, blocker.display_name])
	chain += 1
	var event: BattleEvent = BattleEvent.create(BattleEvent.Kind.COLLIDE, blocker.cell, mover.id)
	event.other_id = blocker.id
	events.append(event)
	damage(mover, Balance.COLLISION_DAMAGE, &"collide")
	damage(blocker, Balance.COLLISION_DAMAGE, &"collide")


## 한 칸 밀려 들어간다. 낙차가 크면 즉사한다.
func slide(unit: BattleUnit, to: Vector2i, push: Vector2i) -> void:
	var from: Vector2i = unit.cell
	var is_fatal: bool = height(from) - height(to) >= Balance.FALL_KILL_HEIGHT
	unit.cell = to
	var event: BattleEvent = BattleEvent.move(unit.id, from, to, is_fatal, true)
	event.direction = push
	events.append(event)
	if is_fatal:
		kill(unit, &"fall")


## 넉백. 유닛에 부딪히면 둘 다 다치고, 부딪힌 쪽이 이어서 밀린다(당구).
func knock_back(unit: BattleUnit, direction: Vector2i, steps: int, depth: int = 0) -> void:
	for step: int in steps:
		if unit.is_dead:
			return
		var next: Vector2i = unit.cell + direction
		if not is_inside(next) or height(next) > height(unit.cell):
			return
		var blocker: BattleUnit = unit_at(next)
		if blocker:
			touch(blocker.cell)
			collide(unit, blocker)
			if depth + 1 < Balance.KNOCKBACK_CHAIN_MAX:
				knock_back(blocker, direction, 1, depth + 1)
			return
		touch(next, direction)
		slide(unit, next, direction)


## 발밑이 무너져 제자리에서 크게 내려앉은 유닛은 즉사한다. 행동 전의 칸과 높이를 넘겨받는다.
func apply_collapse_falls(old_cells: Array[Vector2i], old_heights: PackedInt32Array) -> void:
	for unit: BattleUnit in units:
		if unit.is_dead or unit.cell != old_cells[unit.id]:
			continue
		if old_heights[index_of(unit.cell)] - height(unit.cell) >= Balance.FALL_KILL_HEIGHT:
			kill(unit, &"collapse")


func drown_units() -> void:
	for unit: BattleUnit in units:
		if not unit.is_dead and is_flooded(unit.cell):
			kill(unit, &"drown")


func _status_end(unit: BattleUnit, turns: int) -> int:
	return turn + (turns if unit.is_player else turns - 1)
