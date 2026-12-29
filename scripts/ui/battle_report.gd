class_name BattleReport
extends RefCounted
## 계측을 글로 바꾼다. 결과 창과 보조 패널이 함께 쓴다.

const GOOD: String = "66ff66"
const BAD: String = "ff7777"


## 지표 4개를 BBCode 로. 앞의 셋만 목표가 있다.
static func metric_lines(metrics: Dictionary) -> Array[String]:
	var environment: float = _ratio(metrics.environment_kills, metrics.kills)
	var terrain: float = _ratio(metrics.terrain_turns, metrics.turns)
	var pace: float = _ratio(metrics.kills, metrics.turns)
	return [
		_line("환경 처치", "%.0f%%" % (environment * 100.0), environment >= Balance.GOAL_ENVIRONMENT_KILLS,
			"목표 %.0f%%" % (Balance.GOAL_ENVIRONMENT_KILLS * 100.0)),
		_line("지형 조작 턴", "%.0f%%" % (terrain * 100.0), terrain >= Balance.GOAL_TERRAIN_TURNS,
			"목표 %.0f%%" % (Balance.GOAL_TERRAIN_TURNS * 100.0)),
		_line("턴당 처치", "%.2f" % pace, pace >= Balance.GOAL_KILLS_PER_TURN,
			"목표 %.1f" % Balance.GOAL_KILLS_PER_TURN),
		_line("최대 연쇄", str(metrics.longest_chain), metrics.longest_chain > 0, ""),
	]


static func passed_goals(metrics: Dictionary) -> int:
	return int(_ratio(metrics.environment_kills, metrics.kills) >= Balance.GOAL_ENVIRONMENT_KILLS) \
		+ int(_ratio(metrics.terrain_turns, metrics.turns) >= Balance.GOAL_TERRAIN_TURNS) \
		+ int(_ratio(metrics.kills, metrics.turns) >= Balance.GOAL_KILLS_PER_TURN)


## 턴별 기록 표
static func turn_table(records: Array[TurnRecord]) -> String:
	var cells: Array[String] = ["턴", "행동", "지형", "처치", "사유", "연쇄"]
	for record: TurnRecord in records:
		var causes: Array[String] = []
		for index: int in record.kill_names.size():
			causes.append("%s:%s" % [record.kill_names[index], BattleState.CAUSE_NAMES[record.kill_causes[index]]])
		cells.append_array([str(record.turn), _or_dash(record.actions), "O" if record.has_terrain else "X",
			str(record.kill_names.size()), _or_dash(causes), str(record.chain)])
	var table: String = "[table=6]"
	for index: int in cells.size():
		table += "[cell border=#555555 padding=6,3,6,3]%s[/cell]" % ("[b]%s[/b]" % cells[index] if index < 6 else cells[index])
	return table + "[/table]"


static func intent_text(state: BattleState, enemy: BattleUnit) -> String:
	if state.is_stunned(enemy):
		return "경직"
	if not enemy.intent:
		return "예고 없음"
	var bound: String = " · 속박" if state.is_bound(enemy) else ""
	var damage: int = Balance.ENEMY_DAMAGE[enemy.type]
	if enemy.intent.is_charge:
		return "%s 돌진 %d딜%s" % ["↑→↓←"[BattleState.DIRECTIONS.find(enemy.intent.direction)], damage, bound]
	return "(%d,%d) 공격 %d딜%s" % [enemy.intent.target.x, enemy.intent.target.y, damage, bound]


static func _line(label: String, value: String, is_good: bool, detail: String) -> String:
	return "%s  [b][color=#%s]%s[/color][/b]  [color=#9a9aa4]%s[/color]" % [label, GOOD if is_good else BAD, value, detail]


static func _ratio(part: int, whole: int) -> float:
	return float(part) / whole if whole > 0 else 0.0


static func _or_dash(texts: Array[String]) -> String:
	return "-" if texts.is_empty() else ", ".join(texts)
