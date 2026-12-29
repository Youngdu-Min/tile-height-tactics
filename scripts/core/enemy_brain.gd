class_name EnemyBrain
extends RefCounted
## 적의 예고·공격·이동. 예고는 지금 서 있는 자리 기준이고, 실행도 제자리에서 한다.

class ChargeRun:
	extends RefCounted
	var path: Array[Vector2i] = []
	var hit: BattleUnit
	var has_wall: bool = false
	var wall: Vector2i


## 돌진 적은 근접과 같은 조건으로 때린다.
static func can_hit(state: BattleState, type: StringName, from: Vector2i, target: Vector2i) -> bool:
	var reach: int = BattleState.distance(from, target)
	if reach == 0:
		return false
	match type:
		&"arc":
			return reach <= Balance.ARC_RANGE
		&"direct":
			return (from.x == target.x or from.y == target.y) and reach <= Balance.DIRECT_RANGE \
				and state.height(target) <= state.height(from) and not WeaponRules.is_blocked(state, from, target)
		_:
			return reach == 1 and state.height(from) == state.height(target)


static func simulate_charge(state: BattleState, enemy: BattleUnit, from: Vector2i, direction: Vector2i) -> ChargeRun:
	var run: ChargeRun = ChargeRun.new()
	var current: Vector2i = from
	for step: int in Balance.CHARGE_DISTANCE:
		var next: Vector2i = current + direction
		if not BattleState.is_inside(next):
			break
		if state.height(next) > state.height(current):
			run.has_wall = true
			run.wall = next
			break
		var unit: BattleUnit = state.unit_at(next)
		if unit and unit != enemy:
			run.hit = unit
			break
		current = next
		run.path.append(next)
	return run


static func plan_all(state: BattleState) -> void:
	for enemy: BattleUnit in state.alive_units(false):
		enemy.intent = _plan(state, enemy)


## 돌진했으면 true. 그 턴에는 이동하지 않는다.
static func execute(state: BattleState, enemy: BattleUnit) -> bool:
	var intent: EnemyIntent = enemy.intent
	enemy.intent = null
	if not intent:
		return false
	if intent.is_charge:
		_charge(state, enemy, intent.direction)
		return true
	var target: BattleUnit = state.unit_at(intent.target)
	if not target or not target.is_player:
		state.add_log("%s 빗나감 (%d,%d)" % [enemy.display_name, intent.target.x, intent.target.y])
	elif not can_hit(state, enemy.type, enemy.cell, intent.target):
		state.add_log("%s 막힘 (%d,%d)" % [enemy.display_name, intent.target.x, intent.target.y])
	else:
		state.events.append(BattleEvent.create(BattleEvent.Kind.ATTACK, intent.target, enemy.id))
		state.damage(target, Balance.ENEMY_DAMAGE[enemy.type], &"enemy")
		if enemy.type == &"charge" and not target.is_dead:
			state.knock_back(target, (intent.target - enemy.cell).sign(), Balance.CHARGE_KNOCKBACK)
	return false


## 다음 턴에 때릴 수 있는 자리를 고른다. 그 자리가 곧 예고가 된다.
static func move(state: BattleState, enemy: BattleUnit) -> void:
	var players: Array[BattleUnit] = state.alive_units(true)
	if players.is_empty():
		return
	var best: Movement.Step
	var best_score: float = -INF
	for step: Movement.Step in Movement.reach(state, enemy, Balance.ENEMY_MOVE[enemy.type]).values():
		var score: float = _score_cell(state, enemy, step, players)
		if score > best_score:
			best_score = score
			best = step
	if best.cost > 0:
		Movement.walk(state, enemy, best)


static func _score_cell(state: BattleState, enemy: BattleUnit, step: Movement.Step, players: Array[BattleUnit]) -> float:
	var nearest: int = BattleState.distance(players[0].cell, step.cell)
	var is_in_reach: bool = false
	for player: BattleUnit in players:
		nearest = mini(nearest, BattleState.distance(player.cell, step.cell))
		is_in_reach = is_in_reach or can_hit(state, enemy.type, step.cell, player.cell)
	var score: float = -nearest * 10.0 - step.cost * 0.1
	if state.will_flood(step.cell):  # 곧 잠길 칸에 제 발로 들어가지 않는다
		score -= 500.0
	if is_in_reach:
		score += 100.0
	if enemy.type == &"charge":
		for direction: Vector2i in BattleState.DIRECTIONS:
			var run: ChargeRun = simulate_charge(state, enemy, step.cell, direction)
			if run.hit and run.hit.is_player:
				score += 80.0
				break
	return score


static func _plan(state: BattleState, enemy: BattleUnit) -> EnemyIntent:
	if enemy.type == &"charge":
		var best: ChargeRun = null
		var best_direction: Vector2i
		for direction: Vector2i in BattleState.DIRECTIONS:
			var run: ChargeRun = simulate_charge(state, enemy, enemy.cell, direction)
			if run.hit and run.hit.is_player and (not best or run.path.size() < best.path.size()):
				best = run
				best_direction = direction
		if best:
			return EnemyIntent.charge(best_direction)
	var target: BattleUnit = null
	for player: BattleUnit in state.alive_units(true):
		if can_hit(state, enemy.type, enemy.cell, player.cell) and (not target or _is_better_target(enemy, player, target)):
			target = player
	return EnemyIntent.attack(target.cell) if target else null


## 체력이 적은 쪽, 같으면 가까운 쪽
static func _is_better_target(enemy: BattleUnit, player: BattleUnit, current: BattleUnit) -> bool:
	if player.hp != current.hp:
		return player.hp < current.hp
	return BattleState.distance(player.cell, enemy.cell) < BattleState.distance(current.cell, enemy.cell)


static func _charge(state: BattleState, enemy: BattleUnit, direction: Vector2i) -> void:
	var run: ChargeRun = simulate_charge(state, enemy, enemy.cell, direction)
	for cell: Vector2i in run.path:
		var event: BattleEvent = BattleEvent.move(enemy.id, enemy.cell, cell)
		event.is_dash = true
		state.events.append(event)
		enemy.cell = cell
	if run.has_wall:
		state.add_log("%s 턱에 막힘 (%d,%d) 내구 -%d" % [enemy.display_name, run.wall.x, run.wall.y, Balance.CHARGE_TILE_DAMAGE])
		state.damage_tile(run.wall, Balance.CHARGE_TILE_DAMAGE)
	elif run.hit:
		state.add_log("%s → %s 돌진" % [enemy.display_name, run.hit.display_name])
		state.events.append(BattleEvent.create(BattleEvent.Kind.ATTACK, run.hit.cell, enemy.id))
		state.damage(run.hit, Balance.ENEMY_DAMAGE[enemy.type], &"enemy")
		if not run.hit.is_dead:
			state.knock_back(run.hit, direction, Balance.CHARGE_KNOCKBACK)
	else:
		state.add_log("%s 헛돌진" % enemy.display_name)
