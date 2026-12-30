class_name AimsPanel
extends RichTextLabel
## 왼쪽 위에 늘 보이는 목표와 도전 과제. 지금 기준을 만족하면 체크한다. 첫 턴을 마치면 도전 과제의 지금 값도 보여 준다.

const TITLE: String = "[b][color=#ffd54a]%s[/color][/b]"
const CHECKED: String = "[img=16x16]res://assets/icons/ui_check_on.svg[/img] "
const UNCHECKED: String = "[img=16x16]res://assets/icons/ui_check_off.svg[/img] "


func update_state(battle: Battle) -> void:
	var metrics: Dictionary = battle.metrics()
	var has_record: bool = not battle.state.turn_records.is_empty()
	var challenges: Array[String] = BattleReport.metric_lines(metrics) if has_record else BattleReport.challenge_lines()
	var results: Array[bool] = BattleReport.challenge_results(metrics)
	var lines: Array[String] = [
		TITLE % "목표",
		_check(battle.state.is_won) + "[color=#ffffff][b]%s[/b][/color]" % StageCatalog.win_condition(battle.stage),
		TITLE % "도전 과제 (선택)",
	]
	for index: int in results.size():
		lines.append(_check(results[index]) + challenges[index])
	text = "\n".join(lines)


func _check(is_done: bool) -> String:
	return CHECKED if is_done else UNCHECKED
