class_name EnemyCard
extends PanelContainer
## 클릭한 적의 정보(왼쪽 아래): 공격 범위 그림, 체력·이동·피해, 걸린 상태, 다음 공격


## enemy_id 가 음수면 숨긴다.
func show_enemy(state: BattleState, enemy_id: int) -> void:
	visible = enemy_id >= 0
	if not visible:
		return
	var enemy: BattleUnit = state.units[enemy_id]
	%Info.setup_unit(enemy)
	var lines: Array[String] = []
	if state.is_stunned(enemy):
		lines.append("[color=#%s]경직: 이동·공격 못 함[/color]" % BoardView.STUN.to_html(false))
	elif state.is_bound(enemy):
		lines.append("[color=#%s]속박: 이동 못 함[/color]" % BoardView.BIND.to_html(false))
	lines.append("다음 공격: %s" % _next_attack(state, enemy))
	%Status.text = "\n".join(lines)


func _next_attack(state: BattleState, enemy: BattleUnit) -> String:
	if not enemy.intent or state.is_stunned(enemy):
		return "없음"
	if enemy.intent.is_charge:
		return "돌진"
	var target: BattleUnit = state.unit_at(enemy.intent.target)
	return target.display_name if target else "빈 칸"
