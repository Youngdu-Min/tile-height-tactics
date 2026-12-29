class_name ActionPreview
extends RefCounted
## 행동의 정지 프리뷰. 복제본에 실제와 같은 함수를 실행하고 지금 상태와 비교한다.

## 다음으로 고를 수 있는 칸
var targets: Array[Vector2i] = []
## 실행 결과. 아직 대상을 다 고르지 않았으면 null
var result: BattleState
var touched: Dictionary[Vector2i, Vector2i] = {}
var wet_cells: Array[Vector2i] = []
## 자리가 바뀌는 유닛 id → 도착 칸
var moves: Dictionary[int, Vector2i] = {}
var dead_ids: Array[int] = []
var hp_losses: Dictionary[int, int] = {}
var new_heights: Dictionary[Vector2i, int] = {}
var new_cracks: Dictionary[Vector2i, int] = {}
var stunned_ids: Array[int] = []
var bound_ids: Array[int] = []


static func for_weapon(state: BattleState, unit: BattleUnit, weapon: StringName, hover: Vector2i) -> ActionPreview:
	var preview: ActionPreview = ActionPreview.new()
	preview.targets = WeaponRules.targets(state, unit, weapon)
	if preview.targets.has(hover):
		preview._run(state, unit.id, weapon, [hover])
	return preview


static func for_card(state: BattleState, card_id: StringName, picks: Array[Vector2i], hover: Vector2i) -> ActionPreview:
	var preview: ActionPreview = ActionPreview.new()
	var count: int = CardRules.pick_count(state, card_id)
	if picks.size() < count:
		preview.targets = CardRules.targets(state, card_id, picks)
	for pick: Vector2i in picks:
		preview.touched[pick] = Vector2i.ZERO
	var chosen: Array[Vector2i] = picks.duplicate()
	if picks.size() < count:
		if not preview.targets.has(hover):
			return preview
		chosen.append(hover)
	if chosen.size() >= count:
		preview._run(state, -1, card_id, chosen)
	else:
		preview.touched[hover] = Vector2i.ZERO
		if card_id == &"shift":  # 단층의 첫 칸은 오를 것이 정해져 있다
			preview.new_heights[hover] = state.height(hover) + 1
	return preview


func _run(state: BattleState, unit_id: int, action_id: StringName, picks: Array[Vector2i]) -> void:
	result = state.copy()
	Battle.perform(result, unit_id, action_id, picks)
	touched.merge(result.touched, true)
	wet_cells = result.wet_cells
	for before: BattleUnit in state.units:
		if not before.is_dead:
			_compare_unit(before, result.units[before.id])
	for cell: Vector2i in BattleState.all_cells():
		if state.height(cell) != result.height(cell):
			new_heights[cell] = result.height(cell)
		var stage: int = Balance.crack_stage(result.tile_hp(cell))
		if stage > Balance.crack_stage(state.tile_hp(cell)):
			new_cracks[cell] = stage


func _compare_unit(before: BattleUnit, after: BattleUnit) -> void:
	if before.cell != after.cell:
		moves[before.id] = after.cell
	if after.is_dead:
		dead_ids.append(before.id)
		return
	if after.hp < before.hp:
		hp_losses[before.id] = before.hp - after.hp
	if after.stunned_through > before.stunned_through:
		stunned_ids.append(before.id)
	if after.bound_through > before.bound_through:
		bound_ids.append(before.id)
