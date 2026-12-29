class_name ActionInfoRow
extends HBoxContainer
## 행동이나 적 하나의 설명: 그림, 이름, 비용, 한두 줄


func setup(action_id: StringName) -> void:
	var texts: Dictionary = HelpCatalog.action(action_id)
	%Diagram.setup(action_id, texts)
	var title: String = _title(action_id)
	if Balance.CARD_COST.has(action_id):
		title += "  [img=11x14]res://assets/icons/crystal_full.svg[/img] [color=#6fc0ff]%d[/color]" % Balance.CARD_COST[action_id]
	_show_text(title, texts)


## 아직 덱에 들어오지 않은 행동
func setup_locked(action_id: StringName) -> void:
	setup(action_id)
	%Text.text = "%s\n%d스테이지부터" % [_title(action_id), StageCatalog.unlock_stage_of(action_id)]
	modulate.a = 0.45


func setup_enemy(type: StringName) -> void:
	%Diagram.setup_enemy(type)
	_show_text("[b][color=#ffffff]%s[/color][/b]" % BattleUnit.NAMES[type], HelpCatalog.section("enemies")[type])


## 싸우고 있는 적 하나
func setup_unit(enemy: BattleUnit) -> void:
	%Diagram.setup_enemy(enemy.type)
	var texts: Dictionary = HelpCatalog.section("enemies")[enemy.type]
	_show_text("[b][color=#ffffff]%s[/color][/b]" % enemy.display_name, {
		what = "HP %d/%d · 이동 %d" % [enemy.hp, enemy.max_hp, Balance.ENEMY_MOVE[enemy.type]],
		note = "%s\n%s" % [texts.note, texts.rule],
	})


func _title(action_id: StringName) -> String:
	return "[img=18x18]%s[/img] [b][color=#ffffff]%s[/color][/b]" % [Icons.TEXTURES[action_id].resource_path, Icons.name_of(action_id)]


func _show_text(title: String, texts: Dictionary) -> void:
	%Text.text = "%s\n%s" % [title, texts.what]
	if texts.note:
		%Text.text += "\n[color=#ffd54a]%s[/color]" % texts.note
