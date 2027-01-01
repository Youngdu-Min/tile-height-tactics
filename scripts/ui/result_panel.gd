class_name ResultPanel
extends PanelContainer
## 전투 결과: 승패와 다음에 할 일

signal next_requested
signal retry_requested
signal stage_list_requested


func _ready() -> void:
	%Next.pressed.connect(next_requested.emit)
	%Retry.pressed.connect(retry_requested.emit)
	%StageList.pressed.connect(stage_list_requested.emit)


func open(battle: Battle) -> void:
	var state: BattleState = battle.state
	%Title.text = "%s · %s" % ["승리" if state.is_won else "패배", state.over_reason]
	var next_index: int = battle.stage_index + 1
	%Next.visible = state.is_won and next_index < StageCatalog.all().size()
	if %Next.visible:
		%Next.text = "다음: %s" % StageCatalog.all()[next_index].name
	show()
