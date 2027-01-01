class_name BoardMarks
extends RefCounted
## 상태와 선택에서 '보드에 무엇을 표시할지'만 계산한다. 그리는 쪽은 이 값만 읽는다.

const NO_CELL: Vector2i = Vector2i(-1, -1)

## 플레이어가 지금 고르고 있는 것. mode 는 빈 이름, move, 무기, 카드 중 하나다.
class Selection:
	extends RefCounted
	var unit_id: int = -1
	## 정보를 보고 있는 적. 아군과 함께 고르지 않는다.
	var enemy_id: int = -1
	var mode: StringName
	var picks: Array[Vector2i] = []
	var hover: Vector2i = NO_CELL
	## 마우스를 올린 행동 버튼
	var hovered_action: StringName


var selected_id: int = -1
var hover_cell: Vector2i = NO_CELL
var preview: ActionPreview
var threat: ThreatMap
## 이동 가능 칸. 적을 골랐으면 그 적의 이동 범위
var move_cells: Array[Vector2i] = []
## 카드의 대상 후보나 무기가 닿는 칸
var target_cells: Array[Vector2i] = []
## 이동 경로. 출발 칸 → 도착 칸
var walk: Array[Vector2i] = []
## 막힌 사격. 막히지 않았으면 null
var blocked_shot: ThreatMap.BlockedLine


static func build(state: BattleState, selection: Selection) -> BoardMarks:
	var marks: BoardMarks = BoardMarks.new()
	marks.selected_id = maxi(selection.unit_id, selection.enemy_id)
	marks.hover_cell = selection.hover
	marks._build_preview(state, selection)
	marks.threat = ThreatMap.build(marks.preview.result if marks.preview and marks.preview.result else state)
	if selection.unit_id >= 0:
		var unit: BattleUnit = state.units[selection.unit_id]
		if selection.mode == &"move" and selection.hovered_action == &"" and Movement.can_move(state, unit):
			marks._add_walk(state, unit, selection.hover)
		if unit.type == &"marksman" and WeaponRules.can_use(state, unit):
			marks._add_blocked_shot(state, unit, selection)
	elif selection.enemy_id >= 0 and selection.mode == &"":
		marks._add_enemy_reach(state, state.units[selection.enemy_id])
	return marks


## 잃을 체력 칸 수. 내 행동의 결과와 적의 예고를 함께 센다.
func hp_loss_of(unit: BattleUnit) -> int:
	var loss: int = threat.losses.get(unit.id, 0)
	if preview:
		loss += preview.hp_losses.get(unit.id, 0)
	return mini(loss, unit.hp)


func _build_preview(state: BattleState, selection: Selection) -> void:
	var action: StringName = selection.mode
	var hover: Vector2i = selection.hover
	var unit: BattleUnit = state.units[selection.unit_id] if selection.unit_id >= 0 else null
	var hovered: StringName = selection.hovered_action
	# 무기를 잡은 채 다른 무기 버튼에 올리면 그 무기의 범위를 보여 준다.
	if hovered != &"" and (action == &"" or action == &"move" or not CardRules.ALL.has(hovered)):
		action = hovered
		hover = NO_CELL
	elif action == &"move":
		action = &""
	if CardRules.ALL.has(action):
		if CardRules.can_use(state, action):
			preview = ActionPreview.for_card(state, action, selection.picks, hover)
			target_cells = preview.targets
	elif action != &"" and unit and WeaponRules.can_use(state, unit):
		preview = ActionPreview.for_weapon(state, unit, action, hover)
		target_cells = WeaponRules.range_cells(state, unit, action)


func _add_walk(state: BattleState, unit: BattleUnit, hover: Vector2i) -> void:
	var steps: Dictionary[Vector2i, Movement.Step] = Movement.reach(state, unit, Balance.PLAYER_MOVE)
	for cell: Vector2i in steps:
		if steps[cell].cost > 0:
			move_cells.append(cell)
	if move_cells.has(hover):
		walk = Movement.path_to(steps[hover])


func _add_enemy_reach(state: BattleState, enemy: BattleUnit) -> void:
	if state.is_stunned(enemy) or state.is_bound(enemy):
		return
	move_cells = Movement.reach(state, enemy, Balance.ENEMY_MOVE[enemy.type]).keys()


func _add_blocked_shot(state: BattleState, unit: BattleUnit, selection: Selection) -> void:
	if selection.mode != unit.type or selection.hover == NO_CELL or not state.unit_at(selection.hover):
		return
	var blocker: Vector2i = WeaponRules.block_cell(state, unit.cell, selection.hover)
	if blocker != selection.hover:
		blocked_shot = ThreatMap.line(unit.cell, blocker - (blocker - unit.cell).sign(), blocker)
