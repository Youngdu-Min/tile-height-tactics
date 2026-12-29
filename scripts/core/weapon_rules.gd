class_name WeaponRules
extends RefCounted
## 아군 무기. 자원을 쓰지 않고 유닛의 행동 하나를 쓴다. 무기가 둘이어도 한 턴에 하나만 쓴다.

## 유닛 종류 → 가진 무기. 이동을 마치면 첫 무기를 자동으로 잡는다.
const OF: Dictionary[StringName, Array] = {
	&"marksman": [&"marksman"], &"binder": [&"strike", &"binder"], &"sapper": [&"sapper"],
}
const NAMES: Dictionary[StringName, String] = {
	&"marksman": "사수", &"strike": "베기", &"binder": "포박", &"sapper": "공병",
}


static func can_use(state: BattleState, unit: BattleUnit) -> bool:
	return state.phase == BattleState.Phase.PLAYER and not unit.is_dead and not unit.has_acted and not state.is_stunned(unit)


static func can_hit(state: BattleState, weapon: StringName, from: Vector2i, target: Vector2i) -> bool:
	var reach: int = BattleState.distance(from, target)
	if reach == 0 or (from.x != target.x and from.y != target.y):
		return false
	var rise: int = state.height(target) - state.height(from)
	match weapon:
		&"marksman":
			return reach <= Balance.MARKSMAN_RANGE and rise <= 0 and not is_blocked(state, from, target)
		&"strike", &"binder":
			return reach == 1 and rise == 0
		_:
			return reach == 1 and absi(rise) <= Balance.SAPPER_HEIGHT


## 적이 없어도 닿는 칸 전부
static func range_cells(state: BattleState, unit: BattleUnit, weapon: StringName) -> Array[Vector2i]:
	return BattleState.all_cells().filter(func(cell: Vector2i) -> bool: return can_hit(state, weapon, unit.cell, cell))


static func targets(state: BattleState, unit: BattleUnit, weapon: StringName) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for enemy: BattleUnit in state.alive_units(false):
		if can_hit(state, weapon, unit.cell, enemy.cell):
			cells.append(enemy.cell)
	return cells


static func use(state: BattleState, unit: BattleUnit, weapon: StringName, target: Vector2i) -> void:
	state.events.append(BattleEvent.create(BattleEvent.Kind.ATTACK, target, unit.id))
	state.touch(target)
	var enemy: BattleUnit = state.unit_at(target)
	if not enemy:
		return
	match weapon:
		&"marksman":
			state.damage(enemy, Balance.MARKSMAN_DAMAGE, &"direct")
		&"strike":
			state.damage(enemy, Balance.STRIKE_DAMAGE, &"direct")
		&"binder":
			state.damage(enemy, Balance.BINDER_DAMAGE, &"direct")
			if not enemy.is_dead:
				state.bind(enemy, Balance.BINDER_TURNS)
		&"sapper":
			state.damage(enemy, Balance.SAPPER_DAMAGE, &"direct")
			if not enemy.is_dead:
				state.knock_back(enemy, (target - unit.cell).sign(), Balance.SAPPER_PUSH)


## 직사가 막히는 칸. 막히지 않으면 target 을 그대로 돌려준다.
static func block_cell(state: BattleState, from: Vector2i, target: Vector2i) -> Vector2i:
	if from.x != target.x and from.y != target.y:
		return target
	var direction: Vector2i = (target - from).sign()
	for step: int in range(1, BattleState.distance(from, target)):
		var cell: Vector2i = from + direction * step
		if state.height(cell) >= state.height(from) + Balance.LOS_BLOCK_HEIGHT or state.unit_at(cell):
			return cell
	return target


static func is_blocked(state: BattleState, from: Vector2i, target: Vector2i) -> bool:
	return block_cell(state, from, target) != target
