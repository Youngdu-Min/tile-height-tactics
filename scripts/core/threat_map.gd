class_name ThreatMap
extends RefCounted
## 적 예고를 '공격받을 칸'으로 바꾼다. 프리뷰 중에는 결과 지형으로 다시 계산하므로
## 타일을 올려 공격을 끊으면 그 자리에서 무효(점선)로 바뀐다.

class Danger:
	extends RefCounted
	## false면 지금 지형으로는 닿지 않는 예고
	var is_live: bool = false
	## 돌진 방향. 돌진이 아니면 ZERO
	var arrow: Vector2i


## 막힌 돌진·사격의 경로. 막은 칸 앞에서 끝난다.
class BlockedLine:
	extends RefCounted
	var from: Vector2i
	var to: Vector2i
	var blocker: Vector2i


var dangers: Dictionary[Vector2i, Danger] = {}
## 유닛 id → 예고대로면 잃을 체력
var losses: Dictionary[int, int] = {}
var blocked_lines: Array[BlockedLine] = []


static func build(state: BattleState) -> ThreatMap:
	var map: ThreatMap = ThreatMap.new()
	for enemy: BattleUnit in state.alive_units(false):
		if not enemy.intent:
			continue
		if enemy.intent.is_charge:
			map._add_charge(state, enemy)
		else:
			map._add_attack(state, enemy)
	return map


static func line(from: Vector2i, to: Vector2i, blocker: Vector2i) -> BlockedLine:
	var blocked: BlockedLine = BlockedLine.new()
	blocked.from = from
	blocked.to = to
	blocked.blocker = blocker
	return blocked


func _add_attack(state: BattleState, enemy: BattleUnit) -> void:
	var target: Vector2i = enemy.intent.target
	var unit: BattleUnit = state.unit_at(target)
	var is_stunned: bool = state.is_stunned(enemy)
	var is_live: bool = not is_stunned and unit and unit.is_player and EnemyBrain.can_hit(state, enemy.type, enemy.cell, target)
	_mark(target, is_live)
	if is_live:
		_add_loss(unit, enemy)
	elif not is_stunned and enemy.type == &"direct":
		var blocker: Vector2i = WeaponRules.block_cell(state, enemy.cell, target)
		if blocker != target:
			blocked_lines.append(line(enemy.cell, blocker - (blocker - enemy.cell).sign(), blocker))


func _add_charge(state: BattleState, enemy: BattleUnit) -> void:
	var direction: Vector2i = enemy.intent.direction
	var run: EnemyBrain.ChargeRun = EnemyBrain.simulate_charge(state, enemy, enemy.cell, direction)
	var is_live: bool = not state.is_stunned(enemy)
	for cell: Vector2i in run.path:
		_mark(cell, is_live, direction)
	if run.hit:
		_mark(run.hit.cell, is_live, direction)
		if is_live and run.hit.is_player:
			_add_loss(run.hit, enemy)
	if run.has_wall:
		blocked_lines.append(line(enemy.cell, enemy.cell if run.path.is_empty() else run.path[-1], run.wall))


func _mark(cell: Vector2i, is_live: bool, arrow: Vector2i = Vector2i.ZERO) -> void:
	if not dangers.has(cell):
		dangers[cell] = Danger.new()
	var danger: Danger = dangers[cell]
	danger.is_live = danger.is_live or is_live
	if danger.arrow == Vector2i.ZERO:
		danger.arrow = arrow


func _add_loss(unit: BattleUnit, enemy: BattleUnit) -> void:
	losses[unit.id] = losses.get(unit.id, 0) + Balance.ENEMY_DAMAGE[enemy.type]
