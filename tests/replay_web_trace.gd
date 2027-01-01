extends SceneTree
## 웹 프로토타입을 무작위로 플레이한 기록(web_trace.txt)을 같은 행동으로 다시 두고 줄 단위로 대조한다.
## 실행: godot --headless --path . -s res://tests/replay_web_trace.gd

const TRACE_PATH: String = "res://tests/web_trace.txt"
const STAGES_PATH: String = "res://tests/web_stages.json"
const CappedBattle = preload("res://tests/capped_battle.gd")
const MAX_REPORTS: int = 5
const ARROWS: Dictionary[Vector2i, String] = {
	Vector2i.ZERO: "", Vector2i.UP: "↑", Vector2i.RIGHT: "→", Vector2i.DOWN: "↓", Vector2i.LEFT: "←",
}

var m_battle: Battle


func _init() -> void:
	var line_number: int = 0
	var mismatches: int = 0
	# 기록은 웹판 배치로 만들었으므로 지금 게임의 stages.json 대신 그때 배치로 재생한다.
	StageCatalog.s_stages.assign(JSON.parse_string(FileAccess.get_file_as_string(STAGES_PATH)))
	Deck.is_reshuffling = true  # 덱을 다시 채울 때 섞는 것도 웹판 규칙이다.
	var battles: int = 0
	var action: String = ""
	for line: String in FileAccess.get_file_as_string(TRACE_PATH).split("\n", false):
		line_number += 1
		var expected: String = line.substr(2)
		var actual: String = expected
		match line[0]:
			"G":
				# 턴 제한도 웹판 규칙이다.
				m_battle = CappedBattle.new(int(expected), int(StageCatalog.all()[int(expected)].turn_limit))
				battles += 1
			"A":
				action = expected
				actual = _play(expected)
			"V":
				actual = _describe_events()
			"S":
				actual = _describe_state()
			"R":
				var metrics: Dictionary = m_battle.metrics()
				actual = "%d,%d,%d,%d,%d" % [metrics.turns, metrics.terrain_turns, metrics.kills, metrics.environment_kills, metrics.longest_chain]
		if actual != expected:
			mismatches += 1
			if mismatches <= MAX_REPORTS:
				print("줄 %d (행동: %s)\n  웹  %s\n  고도 %s" % [line_number, action, expected, actual])
	print("전투 %d판, %d줄 대조, 불일치 %d" % [battles, line_number, mismatches])
	quit(1 if mismatches > 0 else 0)


## 행동을 실행하고, 고를 수 있던 칸 수까지 같은지 볼 수 있게 같은 형식으로 돌려준다.
func _play(command: String) -> String:
	var words: PackedStringArray = command.split(" ")
	var state: BattleState = m_battle.state
	match words[0]:
		"end":
			m_battle.end_turn()
		"move":
			var unit: BattleUnit = state.units[int(words[1])]
			var steps: Dictionary[Vector2i, Movement.Step] = Movement.reach(state, unit, Balance.PLAYER_MOVE)
			if not Movement.can_move(state, unit) or not steps.has(_to_cell(words[2])):
				return "이동 불가"
			m_battle.move_unit(unit, steps[_to_cell(words[2])])
		"weapon":
			var unit: BattleUnit = state.units[int(words[1])]
			if not WeaponRules.can_use(state, unit) or not WeaponRules.targets(state, unit, unit.type).has(_to_cell(words[2])):
				return "공격 불가"
			Battle.perform(state, unit.id, unit.type, [_to_cell(words[2])])
		"card":
			var card_id: StringName = StringName(words[1])
			if not CardRules.can_use(state, card_id):
				return "카드 사용 불가"
			var picks: Array[Vector2i] = []
			var target_counts: Array[int] = []
			var count: int = CardRules.pick_count(state, card_id)
			for pick: String in words[4].split(";", false):
				var targets: Array[Vector2i] = CardRules.targets(state, card_id, picks)
				if not targets.has(_to_cell(pick)):
					return "대상 불가"
				target_counts.append(targets.size())
				picks.append(_to_cell(pick))
			Battle.perform(state, -1, card_id, picks)
			return "card %s %d %s %s" % [card_id, count, ",".join(target_counts), words[4]]
	return command


func _describe_state() -> String:
	var state: BattleState = m_battle.state
	var tiles: String = ""
	for cell: Vector2i in BattleState.all_cells():
		tiles += "%d%d" % [state.height(cell), state.tile_hp(cell)]
	var units: Array[String] = []
	for unit: BattleUnit in state.units:
		var intent: String = ""
		if unit.intent and not unit.is_dead:
			intent = "c" + _text(unit.intent.direction) if unit.intent.is_charge else "a" + _text(unit.intent.target)
		units.append("%s,%d,%d,%d,%d,%d,%s" % [_text(unit.cell), unit.hp, int(unit.is_dead),
			int(unit.has_moved) + int(unit.has_acted) * 2, unit.stunned_through, unit.bound_through, intent])
	var threat: ThreatMap = ThreatMap.build(state)
	var dangers: Array[String] = []
	for cell: Vector2i in threat.dangers:
		var danger: ThreatMap.Danger = threat.dangers[cell]
		dangers.append(_text(cell) + ("!" if danger.is_live else "~") + ARROWS[danger.arrow])
	dangers.sort()
	var losses: Array[String] = []
	for unit: BattleUnit in state.units:
		if threat.losses.has(unit.id):
			losses.append("%d=%d" % [unit.id, threat.losses[unit.id]])
	var lines: Array[String] = []
	for blocked: ThreatMap.BlockedLine in threat.blocked_lines:
		lines.append("%s,%s,%s" % [_text(blocked.from), _text(blocked.to), _text(blocked.blocker)])
	var over: String = "-" if not state.is_over() else "WIN" if state.is_won else "LOSE"
	return "|".join(["T%d" % state.turn, over, "E%d" % state.energy, "L%d" % state.flood_level, tiles, ";".join(units),
		",".join(state.deck.hand), ",".join(state.deck.draw_pile), ",".join(state.deck.discard_pile), str(state.chain),
		str(state.current_record.chain) + ("t" if state.current_record.has_terrain else ""), str(state.logs.size()),
		" ".join(dangers), ",".join(losses), ";".join(lines)])


## 공격 이벤트는 3D 캐릭터의 동작용으로 더한 것이라 웹 기록에 없다.
func _describe_events() -> String:
	var texts: Array[String] = []
	for event: BattleEvent in m_battle.state.events:
		match event.kind:
			BattleEvent.Kind.MOVE:
				texts.append("M%d:%s>%s%s%s" % [event.unit_id, _text(event.from_cell), _text(event.cell), "s" if event.is_slide else "", "d" if event.is_dash else ""])
			BattleEvent.Kind.FALL:
				texts.append("F%d:%s>%s" % [event.unit_id, _text(event.from_cell), _text(event.cell)])
			BattleEvent.Kind.WATER:
				texts.append("W%s%s" % [_text(event.cell), "r%d" % event.ring if event.ring >= 0 else ""])
			BattleEvent.Kind.COLLIDE:
				texts.append("C%d-%d" % [event.unit_id, event.other_id])
			BattleEvent.Kind.DAMAGE:
				texts.append("D%d=%d%s" % [event.unit_id, event.value, event.cause])
			BattleEvent.Kind.DIE:
				texts.append("X%d%s" % [event.unit_id, event.cause])
			BattleEvent.Kind.BOLT:
				texts.append("B%s" % _text(event.cell))
			BattleEvent.Kind.HEIGHT:
				texts.append("H%s=%d" % [_text(event.cell), event.value])
			BattleEvent.Kind.TILE_HP:
				texts.append("T%s=%d" % [_text(event.cell), event.value])
			BattleEvent.Kind.COLLAPSE:
				texts.append("K%s" % _text(event.cell))
			BattleEvent.Kind.FLOOD:
				texts.append("L%d" % event.value)
	return " ".join(texts)


func _to_cell(text: String) -> Vector2i:
	var parts: PackedStringArray = text.split(",")
	return Vector2i(int(parts[0]), int(parts[1]))


func _text(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]
