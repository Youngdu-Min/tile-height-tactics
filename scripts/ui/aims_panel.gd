class_name AimsPanel
extends RichTextLabel
## 왼쪽 위에 늘 보이는 목표. 이기면 체크한다.

const TITLE: String = "[b][color=#ffd54a]목표[/color][/b]"
const CHECKED: String = "[img=16x16]res://assets/icons/ui_check_on.svg[/img] "
const UNCHECKED: String = "[img=16x16]res://assets/icons/ui_check_off.svg[/img] "


func update_state(battle: Battle) -> void:
	var check: String = CHECKED if battle.state.is_won else UNCHECKED
	text = "%s\n%s[color=#ffffff][b]%s[/b][/color]" % [TITLE, check, StageCatalog.WIN_CONDITION]
