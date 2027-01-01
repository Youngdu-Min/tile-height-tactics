class_name BattleReport
extends RefCounted
## 계측과 적의 예고를 글로 바꾼다. 보조 패널이 쓴다.

const GOOD: String = "66ff66"
const BAD: String = "ff7777"


## 개발용 지표 4개를 BBCode 로. 앞의 셋은 설계 목표를 넘으면 초록이다.
static func metric_lines(metrics: Dictionary) -> Array[String]:
	var environment: float = _ratio(metrics.environment_kills, metrics.kills)
	var terrain: float = _ratio(metrics.terrain_turns, metrics.turns)
	var pace: float = _ratio(metrics.kills, metrics.turns)
	return [
		_line("환경 처치(낙사·붕괴·익사)", "%.0f%%" % (environment * 100.0), environment >= Balance.GOAL_ENVIRONMENT_KILLS,
			"%.0f%% 이상" % (Balance.GOAL_ENVIRONMENT_KILLS * 100.0)),
		_line("지형 조작 턴", "%.0f%%" % (terrain * 100.0), terrain >= Balance.GOAL_TERRAIN_TURNS,
			"%.0f%% 이상" % (Balance.GOAL_TERRAIN_TURNS * 100.0)),
		_line("턴당 처치", "%.2f" % pace, pace >= Balance.GOAL_KILLS_PER_TURN, "%.1f 이상" % Balance.GOAL_KILLS_PER_TURN),
		_line("최대 연쇄", str(metrics.longest_chain), metrics.longest_chain > 0, ""),
	]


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
