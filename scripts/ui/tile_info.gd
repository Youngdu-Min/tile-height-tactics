class_name TileInfo
extends VBoxContainer
## 마우스를 올린 타일의 정보(오른쪽 아래). 창을 아래부터 높이·내구, 타일 종류, 잠김 예고 순으로 쌓는다.


func show_cell(state: BattleState, cell: Vector2i) -> void:
	visible = cell != BoardMarks.NO_CELL
	if not visible:
		return
	var is_water: bool = state.is_flooded(cell)
	%Icon.show_cell(state, cell)
	%Durability.set_counts(state.tile_hp(cell), Balance.TILE_HP)
	%KindIcon.show_kind(is_water)
	%Kind.text = "물" if is_water else "지면"
	var flood_turn: int = state.flood_turn(cell)
	%FloodPanel.visible = flood_turn > 0
	%Flood.text = "%d턴 끝에 잠김" % flood_turn
