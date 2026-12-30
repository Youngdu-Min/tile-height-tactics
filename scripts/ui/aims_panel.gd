class_name AimsPanel
extends PanelContainer
## 오른쪽 위에 늘 보이는 승리 조건과 도전 과제. 첫 턴을 마치면 도전 과제의 지금 값도 보여 준다.


func update_state(battle: Battle) -> void:
	%WinCondition.text = StageCatalog.win_condition(battle.stage)
	var has_record: bool = not battle.state.turn_records.is_empty()
	var lines: Array[String] = BattleReport.metric_lines(battle.metrics()) if has_record else BattleReport.challenge_lines()
	%Challenges.text = "\n".join(lines.slice(0, BattleReport.CHALLENGES.size()))
