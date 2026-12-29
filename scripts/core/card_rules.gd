class_name CardRules
extends RefCounted
## 덱 카드. 유닛과 무관하게 보드 어느 칸에나 쓴다.
## pick_count 가 0이면 고를 것 없이 바로 실행된다.

const ALL: Array[StringName] = [
	&"raise", &"lower", &"shift", &"bolt", &"boltII", &"chainBolt", &"bucket", &"tsunami", &"quake1", &"quake2",
]
const NAMES: Dictionary[StringName, String] = {
	&"raise": "융기", &"lower": "침강", &"shift": "단층", &"bolt": "낙뢰", &"boltII": "낙뢰 II", &"chainBolt": "연쇄 낙뢰",
	&"bucket": "물 버킷", &"tsunami": "해일", &"quake1": "지진 1등급", &"quake2": "지진 2등급",
}

static func can_use(state: BattleState, card_id: StringName) -> bool:
	return state.phase == BattleState.Phase.PLAYER and state.deck.hand.has(card_id) and state.energy >= Balance.CARD_COST[card_id]


static func pick_count(state: BattleState, card_id: StringName) -> int:
	match card_id:
		&"shift":
			return 2
		&"bolt":
			return 1 if _top_cells(state).size() > 1 else 0
		&"boltII":
			return 0
		&"chainBolt":
			var rest: int = Balance.CHAIN_BOLT_TARGETS - _chain_sure(state).size()
			return rest if _chain_tied(state).size() > rest else 0
		_:
			return 1


## 이미 고른 칸(picks) 다음에 고를 수 있는 칸
static func targets(state: BattleState, card_id: StringName, picks: Array[Vector2i]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = BattleState.all_cells()
	match card_id:
		&"raise":
			return cells.filter(func(cell: Vector2i) -> bool: return state.height(cell) < Balance.MAX_HEIGHT)
		&"lower":
			return cells.filter(func(cell: Vector2i) -> bool: return state.height(cell) > 0)
		&"shift":
			if not picks.is_empty():
				return _lowerable_neighbors(state, picks[0])
			return cells.filter(func(cell: Vector2i) -> bool:
				return state.height(cell) < Balance.MAX_HEIGHT and not _lowerable_neighbors(state, cell).is_empty())
		&"bolt", &"boltII":
			return _top_cells(state)
		&"chainBolt":
			return _chain_tied(state).filter(func(cell: Vector2i) -> bool: return not picks.has(cell))
		&"tsunami":
			return cells.filter(func(cell: Vector2i) -> bool: return WaterFlow.edge_direction(cell) != Vector2i.ZERO)
		_:
			return cells


static func use(state: BattleState, card_id: StringName, picks: Array[Vector2i]) -> void:
	match card_id:
		&"raise":
			_shift_height(state, picks[0], 1)
			state.touch(picks[0])
		&"lower":
			_shift_height(state, picks[0], -1)
			state.touch(picks[0])
		&"shift":
			_shift_height(state, picks[0], 1)
			_shift_height(state, picks[1], -1)
			state.touch(picks[0])
			state.touch(picks[1])
		&"bolt":
			_strike(state, _top_cells(state)[0] if picks.is_empty() else picks[0])
		&"boltII":
			for cell: Vector2i in _top_cells(state):
				_strike(state, cell)
		&"chainBolt":
			var cells: Array[Vector2i] = _chain_sure(state)
			cells.append_array(_chain_tied(state) if picks.is_empty() else picks)
			for cell: Vector2i in cells.slice(0, Balance.CHAIN_BOLT_TARGETS):
				_chain_strike(state, cell)
		&"bucket":
			WaterFlow.splash(state, picks[0])
		&"tsunami":
			var direction: Vector2i = WaterFlow.edge_direction(picks[0])
			for cell: Vector2i in BattleState.all_cells():
				if not BattleState.is_inside(cell - direction):
					WaterFlow.stream(state, cell, direction)
		&"quake1":
			for cell: Vector2i in _square(picks[0], Balance.QUAKE1_SIZE):
				state.touch(cell)
				state.damage_tile(cell, Balance.QUAKE1_TILE_DAMAGE)
			_shift_height(state, picks[0], -1)
		&"quake2":
			_quake_wide(state, picks[0])


static func _quake_wide(state: BattleState, center: Vector2i) -> void:
	var cells: Array[Vector2i] = _square(center, Balance.QUAKE2_SIZE)
	var inner: int = floori(Balance.QUAKE2_SIZE / 2.0) - 1
	for cell: Vector2i in cells:
		state.touch(cell)
		state.damage_tile(cell, Balance.QUAKE2_TILE_DAMAGE)
	for cell: Vector2i in cells:
		var ring: int = maxi(absi(cell.x - center.x), absi(cell.y - center.y))
		_shift_height(state, cell, -1 if ring <= inner else 1)
	for cell: Vector2i in cells:
		var unit: BattleUnit = state.unit_at(cell)
		if unit:
			state.stun(unit, Balance.QUAKE2_STUN)


## 낙뢰. 맞은 유닛의 인접 적 하나에게 한 번 더 튄다.
static func _strike(state: BattleState, cell: Vector2i) -> void:
	_drop_bolt(state, cell)
	var unit: BattleUnit = state.unit_at(cell)
	if unit:
		state.damage(unit, Balance.BOLT_DAMAGE, &"direct")
		for direction: Vector2i in BattleState.DIRECTIONS:
			var neighbor: BattleUnit = state.unit_at(cell + direction)
			if neighbor and not neighbor.is_player:
				state.chain += 1
				_drop_bolt(state, neighbor.cell)
				state.damage(neighbor, Balance.BOLT_JUMP_DAMAGE, &"direct")
				break
	state.damage_tile(cell, Balance.BOLT_TILE_DAMAGE)


static func _chain_strike(state: BattleState, cell: Vector2i) -> void:
	_drop_bolt(state, cell)
	var unit: BattleUnit = state.unit_at(cell)
	if unit:
		state.damage(unit, Balance.CHAIN_BOLT_DAMAGE, &"direct")


static func _drop_bolt(state: BattleState, cell: Vector2i) -> void:
	state.touch(cell)
	state.events.append(BattleEvent.create(BattleEvent.Kind.BOLT, cell))


static func _shift_height(state: BattleState, cell: Vector2i, change: int) -> void:
	state.set_height(cell, state.height(cell) + change)


static func _lowerable_neighbors(state: BattleState, cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for direction: Vector2i in BattleState.DIRECTIONS:
		if BattleState.is_inside(cell + direction) and state.height(cell + direction) > 0:
			cells.append(cell + direction)
	return cells


static func _square(center: Vector2i, size: int) -> Array[Vector2i]:
	var radius: int = floori(size / 2.0)
	return BattleState.all_cells().filter(func(cell: Vector2i) -> bool:
		return absi(cell.x - center.x) <= radius and absi(cell.y - center.y) <= radius)


static func _cells_with_height(state: BattleState, level: int) -> Array[Vector2i]:
	return BattleState.all_cells().filter(func(cell: Vector2i) -> bool: return state.height(cell) == level)


static func _top_cells(state: BattleState) -> Array[Vector2i]:
	return _cells_with_height(state, Array(state.heights).max())


## 연쇄 낙뢰의 순위 경계 높이. 이보다 높은 칸은 반드시 맞고, 같은 칸 중에서 나머지를 고른다.
static func _chain_cut(state: BattleState) -> int:
	var levels: PackedInt32Array = state.heights.duplicate()
	levels.sort()
	return levels[levels.size() - Balance.CHAIN_BOLT_TARGETS]


static func _chain_sure(state: BattleState) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for level: int in range(Balance.MAX_HEIGHT, _chain_cut(state), -1):
		cells.append_array(_cells_with_height(state, level))
	return cells


static func _chain_tied(state: BattleState) -> Array[Vector2i]:
	return _cells_with_height(state, _chain_cut(state))
