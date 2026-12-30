class_name ResultPanel
extends PanelContainer
## 전투 결과: 승패와 지표 4개, 턴별 기록

signal next_requested
signal retry_requested
signal stage_list_requested


func _ready() -> void:
	%Next.pressed.connect(next_requested.emit)
	%Retry.pressed.connect(retry_requested.emit)
	%StageList.pressed.connect(stage_list_requested.emit)


func open(battle: Battle) -> void:
	var state: BattleState = battle.state
	var metrics: Dictionary = battle.metrics()
	var passed: int = BattleReport.challenge_results(metrics).count(true)
	%Title.text = "%s · %s" % ["승리" if state.is_won else "패배", state.over_reason]
	var lines: Array[String] = BattleReport.metric_lines(metrics)
	lines.append("[b]도전 과제 %d/3[/b]" % passed)
	if battle.is_debug_used:
		lines.append("[color=#ff7777]디버그 높이 편집 사용[/color]")
	%Metrics.text = "\n".join(lines)
	%Turns.text = BattleReport.turn_table(state.turn_records)
	var next_index: int = battle.stage_index + 1
	%Next.visible = state.is_won and next_index < StageCatalog.all().size()
	if %Next.visible:
		%Next.text = "다음: %s" % StageCatalog.all()[next_index].name
	show()
