class_name StageIntro
extends ColorRect
## 스테이지 시작 카드: 승리 조건, 도전 과제, 새로 열린 행동

signal started
signal stage_list_requested

const ROW_SCENE: PackedScene = preload("res://scenes/action_info_row.tscn")


func _ready() -> void:
	%Start.pressed.connect(started.emit)
	%StageList.pressed.connect(stage_list_requested.emit)


func open(stage: Dictionary) -> void:
	%Title.text = stage.name
	%WinCondition.text = StageCatalog.win_condition(stage)
	%Challenges.text = "\n".join(BattleReport.challenge_lines())
	%Note.text = stage.note
	%Note.visible = stage.note != ""
	%Unlocked.visible = not stage.unlock.is_empty()
	for child: Node in %Rows.get_children():
		child.queue_free()
	for action_id: String in stage.unlock:
		var row: ActionInfoRow = ROW_SCENE.instantiate()
		%Rows.add_child(row)
		row.setup(StringName(action_id))
	show()
