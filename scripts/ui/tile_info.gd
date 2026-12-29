class_name TileInfo
extends PanelContainer
## 마우스를 올린 타일의 정보(오른쪽 아래). 평범한 사실은 적지 않고 해당하는 것만 적는다.


func show_cell(state: BattleState, cell: Vector2i) -> void:
	visible = cell != BoardMarks.NO_CELL
	if not visible:
		return
	%Icon.setup(state, cell)
	var hp: int = state.tile_hp(cell)
	var lines: Array[String] = [
		"[b][color=#ffffff]높이 %d[/color][/b]" % state.height(cell),
		"내구 %d/%d%s" % [hp, Balance.TILE_HP, " · [color=#ffd54a]붕괴 직전[/color]" if hp == 1 else ""],
	]
	if state.is_flooded(cell):
		lines.append("[color=#8cc4ff]물: 들어가면 즉사[/color]")
	elif state.flood_turn(cell) > 0:
		lines.append("[color=#8cc4ff]%d턴 끝에 잠김[/color]" % state.flood_turn(cell))
	var danger: ThreatMap.Danger = ThreatMap.build(state).dangers.get(cell)
	if danger:
		lines.append("[color=#ff7777]적 공격 예고[/color]" if danger.is_live else "[color=#ff9999]막힌 공격[/color]")
	%Text.text = "\n".join(lines)
