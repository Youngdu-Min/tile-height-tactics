class_name EnemyAttacks
extends RefCounted
## 적 종류마다 쓰는 공격과, 평지에서 닿는 칸·피해·때릴 수 있는 높이. 판정은 EnemyBrain 의 규칙을 그대로 쓴다.

const OF: Dictionary[StringName, Array] = {
	&"melee": [&"slash"], &"direct": [&"shot"], &"arc": [&"lob"], &"charge": [&"rush"],
}
const NAMES: Dictionary[StringName, String] = {&"slash": "베기", &"shot": "사격", &"lob": "곡사", &"rush": "돌진"}
const FLAT_HEIGHT: int = 1


## 적이 선 칸에서 떨어진 거리 → 피해. 보드 밖까지 닿으므로 구석에서 한쪽만 재고 상하좌우로 뒤집는다.
static func damages(type: StringName, attack: StringName) -> Dictionary[Vector2i, int]:
	var result: Dictionary[Vector2i, int] = {}
	for cell: Vector2i in _cells(_flat_state(), type, attack):
		for side: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			result[cell * side] = Balance.ENEMY_DAMAGE[type]
	return result


## 옆 칸이 change 층 높을 때(음수면 낮을 때) 때릴 수 있는지
static func can_hit_height(type: StringName, attack: StringName, change: int) -> bool:
	var state: BattleState = _flat_state()
	state.heights[BattleState.index_of(Vector2i.RIGHT)] = FLAT_HEIGHT + change
	return _cells(state, type, attack).has(Vector2i.RIGHT)


## 보드 구석 (0, 0) 에 선 적이 때릴 수 있는 칸
static func _cells(state: BattleState, type: StringName, attack: StringName) -> Array[Vector2i]:
	if attack != &"rush":
		return BattleState.all_cells().filter(func(cell: Vector2i) -> bool: return EnemyBrain.can_hit(state, type, Vector2i.ZERO, cell))
	var cells: Array[Vector2i] = []
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		cells.append_array(EnemyBrain.simulate_charge(state, null, Vector2i.ZERO, direction).path)
	return cells


static func _flat_state() -> BattleState:
	var state: BattleState = BattleState.new()
	state.heights.resize(Balance.GRID_SIZE * Balance.GRID_SIZE)
	state.heights.fill(FLAT_HEIGHT)
	return state
