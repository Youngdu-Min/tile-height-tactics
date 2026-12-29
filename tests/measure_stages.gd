extends SceneTree
## 스테이지별 난이도 측정. 규칙만 실행하고 화면은 쓰지 않는다.
## 실행: godot --headless --path . -s res://tests/measure_stages.gd -- <스테이지 번호 1~9> <판 수>
## random = 아무 행동이나 함, weapons = 카드 없이 최선의 한 수, cards = 카드까지 포함해 최선의 한 수,
## cards_only = 무기 없이 이동과 카드만으로 최선의 한 수

const MODES: Array[String] = ["random", "weapons", "cards", "cards_only"]
const RANDOM_GAMES_PER_GAME: int = 20

var m_scratch: Battle


func _init() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var stage_index: int = int(arguments[0]) - 1
	var game_count: int = int(arguments[1])
	m_scratch = Battle.new(stage_index)
	for mode: String in MODES:
		var games: int = game_count * (RANDOM_GAMES_PER_GAME if mode == "random" else 1)
		var wins: int = 0
		var turns: int = 0
		var lost_hp: int = 0
		var kills: int = 0
		var environment_kills: int = 0
		for game: int in games:
			seed(1000 * stage_index + game)
			var battle: Battle = Battle.new(stage_index)
			while not battle.state.is_over():
				if mode == "random":
					_play_random(battle)
				else:
					_play_greedy(battle, mode != "cards_only", mode != "weapons")
				battle.end_turn()
			var metrics: Dictionary = battle.metrics()
			kills += metrics.kills
			environment_kills += metrics.environment_kills
			if battle.state.is_won:
				wins += 1
				turns += battle.state.turn
				for unit: BattleUnit in battle.state.units:
					if unit.is_player:
						lost_hp += unit.max_hp - unit.hp
		print("%d %s games=%d wins=%d avg_turn=%.1f avg_lost_hp=%.1f kills=%d env=%d first_turn_choices=%d" % [
			stage_index + 1, mode, games, wins, float(turns) / maxi(wins, 1), float(lost_hp) / maxi(wins, 1),
			kills, environment_kills, _plans(Battle.new(stage_index).state, true, true, false).size()])
	quit()


## 계획 하나 = [유닛 번호(-1이면 카드), 이동할 칸, 행동, 대상 칸들]
func _plans(state: BattleState, has_weapons: bool, has_cards: bool, is_compound: bool) -> Array[Array]:
	var plans: Array[Array] = []
	for unit: BattleUnit in state.alive_units(true):
		if has_weapons and WeaponRules.can_use(state, unit):
			for weapon: StringName in WeaponRules.OF[unit.type]:
				for target: Vector2i in WeaponRules.targets(state, unit, weapon):
					plans.append([unit.id, unit.cell, weapon, [target]])
		if Movement.can_move(state, unit):
			for cell: Vector2i in Movement.reach(state, unit, Balance.PLAYER_MOVE):
				if cell == unit.cell:
					continue
				plans.append([unit.id, cell, &"", []])
				if has_weapons and is_compound:
					var old_cell: Vector2i = unit.cell
					unit.cell = cell
					for weapon: StringName in WeaponRules.OF[unit.type]:
						for target: Vector2i in WeaponRules.targets(state, unit, weapon):
							plans.append([unit.id, cell, weapon, [target]])
					unit.cell = old_cell
	if not has_cards:
		return plans
	var seen: Array[StringName] = []
	for card_id: StringName in state.deck.hand:
		if seen.has(card_id) or not CardRules.can_use(state, card_id):
			continue
		seen.append(card_id)
		_add_picks(state, card_id, [], plans)
	return plans


func _add_picks(state: BattleState, card_id: StringName, picks: Array[Vector2i], plans: Array[Array]) -> void:
	if picks.size() >= CardRules.pick_count(state, card_id):
		plans.append([-1, Vector2i.ZERO, card_id, picks])
		return
	for cell: Vector2i in CardRules.targets(state, card_id, picks):
		var next: Array[Vector2i] = picks.duplicate()
		next.append(cell)
		_add_picks(state, card_id, next, plans)


func _execute(battle: Battle, plan: Array) -> void:
	var state: BattleState = battle.state
	if plan[0] >= 0:
		var unit: BattleUnit = state.units[plan[0]]
		if plan[1] != unit.cell:
			battle.move_unit(unit, Movement.reach(state, unit, Balance.PLAYER_MOVE)[plan[1]])
		if plan[2] == &"":
			return
	var picks: Array[Vector2i] = []
	picks.assign(plan[3])
	Battle.perform(state, plan[0], plan[2], picks)


func _play_random(battle: Battle) -> void:
	while randf() > 0.1:
		var plans: Array[Array] = _plans(battle.state, true, true, false)
		if plans.is_empty():
			return
		# 카드 칸 수에 쏠리지 않게 행동 종류를 먼저 고른다.
		var kinds: Dictionary[String, Array] = {}
		for plan: Array in plans:
			kinds.get_or_add("%d %s" % [plan[0], plan[2]], []).append(plan)
		_execute(battle, kinds[kinds.keys().pick_random()].pick_random())


func _play_greedy(battle: Battle, has_weapons: bool, has_cards: bool) -> void:
	while not battle.state.alive_units(false).is_empty():
		var best: Array = []
		var best_score: float = _score(battle.state, [])
		for plan: Array in _plans(battle.state, has_weapons, has_cards, true):
			var score: float = _score(battle.state, plan) + randf() * 2.0
			if score > best_score + 2.0:
				best_score = score
				best = plan
		if best.is_empty():
			return
		_execute(battle, best)


## 행동 뒤 턴을 끝냈을 때의 결과로 매긴다. 뽑을 카드는 보지 않는다.
func _score(state: BattleState, plan: Array) -> float:
	m_scratch.state = state.copy()
	if not plan.is_empty():
		_execute(m_scratch, plan)
	m_scratch.end_turn()
	var score: float = 0.0
	for unit: BattleUnit in m_scratch.state.units:
		if unit.is_player:
			score -= 60.0 if unit.is_dead else (unit.max_hp - unit.hp) * 4.0
		elif not unit.is_dead:
			score -= 30.0 + unit.hp * 5.0
	return score
