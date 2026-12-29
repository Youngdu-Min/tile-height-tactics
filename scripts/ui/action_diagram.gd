class_name ActionDiagram
extends Control
## 행동을 작은 맵에서 실제 규칙으로 실행한 결과를 위에서 본 그림. 수치를 고치면 그림도 따라 바뀐다.

const TILE_MATERIAL: ShaderMaterial = preload("res://assets/materials/tile.tres")

var m_state: BattleState
var m_preview: ActionPreview
var m_size: Vector2i
var m_areas: Dictionary[Vector2i, Color] = {}
## 높이가 섞인 맵에만 층수를 적는다.
var m_has_steps: bool
var m_cell: float
var m_origin: Vector2


## scene: help.json 의 {map, units, picks}. 첫 유닛이 행동하는 유닛이다.
func setup(action_id: StringName, scene: Dictionary) -> void:
	m_state = _build_state(scene)
	m_size = Vector2i(scene.map[0].length(), scene.map.size())
	m_has_steps = "".join(scene.map).replace(scene.map[0][0], "") != ""
	var picks: Array[Vector2i] = []
	for pick: Array in scene.picks:
		picks.append(StageCatalog.to_cell(pick))
	if CardRules.ALL.has(action_id):
		var last: Vector2i = BoardMarks.NO_CELL if picks.is_empty() else picks.pop_back()
		m_preview = ActionPreview.for_card(m_state, action_id, picks, last)
	elif action_id == &"move":
		_mark(Movement.reach(m_state, m_state.units[0], Balance.PLAYER_MOVE).keys(), BoardView.GREEN)
	elif action_id == &"flood":
		_mark(BattleState.all_cells().filter(func(cell: Vector2i) -> bool: return m_state.height(cell) < Balance.FLOOD_MAX), BoardView.WET)
	else:
		m_preview = ActionPreview.for_weapon(m_state, m_state.units[0], action_id, picks[0])
		_mark(WeaponRules.range_cells(m_state, m_state.units[0], action_id), BoardView.ORANGE)
	if m_preview:
		_mark(m_preview.touched.keys(), BoardView.YELLOW)
		_mark(m_preview.wet_cells, BoardView.WET)


## 평평한 맵 구석에 선 적의 공격 범위. 상하좌우가 같으므로 한쪽만 그린다.
func setup_enemy(type: StringName) -> void:
	m_size = Vector2i(6, 6)
	m_state = _build_state({"map": ["111111", "111111", "111111", "111111", "111111", "111111"], "units": [[String(type), 0, 5]]})
	var enemy: BattleUnit = m_state.units[0]
	var cells: Array = BattleState.all_cells().filter(func(cell: Vector2i) -> bool: return EnemyBrain.can_hit(m_state, type, enemy.cell, cell))
	if type == &"charge":
		for direction: Vector2i in [Vector2i.UP, Vector2i.RIGHT]:
			cells.append_array(EnemyBrain.simulate_charge(m_state, enemy, enemy.cell, direction).path)
	m_areas.clear()
	_mark(cells, BoardView.RED)
	queue_redraw()


func _build_state(scene: Dictionary) -> BattleState:
	var state: BattleState = BattleState.new()
	state.heights.resize(Balance.GRID_SIZE * Balance.GRID_SIZE)
	state.tile_hps.resize(state.heights.size())
	state.tile_hps.fill(Balance.TILE_HP)
	state.deck = Deck.from_counts({}, 0)
	for row: int in scene.map.size():
		for column: int in scene.map[row].length():
			state.heights[BattleState.index_of(Vector2i(column, row))] = int(scene.map[row][column])
	for unit: Array in scene.units:
		var type: StringName = StringName(unit[0])
		state.units.append(BattleUnit.create(state.units.size(), type, Vector2i(int(unit[1]), int(unit[2])), BattleUnit.PLAYER_TYPES.has(type)))
	return state


func _mark(cells: Array, color: Color) -> void:
	for cell: Vector2i in cells:
		m_areas[cell] = color


func _draw() -> void:
	m_cell = minf(size.x / m_size.x, size.y / m_size.y)
	m_origin = (size - Vector2(m_size) * m_cell) / 2.0
	var level_colors: PackedColorArray = TILE_MATERIAL.get_shader_parameter(&"level_colors")
	for cell: Vector2i in BattleState.all_cells():
		if cell.x >= m_size.x or cell.y >= m_size.y:
			continue
		var area: Rect2 = Rect2(m_origin + Vector2(cell) * m_cell, Vector2.ONE * m_cell)
		draw_rect(area.grow(-0.5), level_colors[m_state.height(cell)])
		if m_areas.has(cell):
			draw_rect(area.grow(-0.5), Color(m_areas[cell], 0.45))
		if m_preview:
			_draw_change(cell, area)
	for unit: BattleUnit in m_state.units:
		Glyphs.token(self, unit.type, _center(unit.cell), minf(m_cell * 0.42, 12.0))
	if m_has_steps:
		_draw_heights()
	if m_preview:
		_draw_result()
	elif not m_areas.is_empty() and not m_state.units[0].is_player and m_areas.has(m_state.units[0].cell):  # 홍수에 잠긴 유닛
		Glyphs.cross(self, _center(m_state.units[0].cell), m_cell * 0.34, Glyphs.DEATH)


func _draw_heights() -> void:
	for row: int in m_size.y:
		for column: int in m_size.x:
			var corner: Vector2 = m_origin + Vector2(column, row) * m_cell
			_draw_text(str(m_state.height(Vector2i(column, row))), Rect2(corner, Vector2(9.0, 11.0)), 10, Color.WHITE)


## 갈라짐과 높이 변화
func _draw_change(cell: Vector2i, area: Rect2) -> void:
	if m_preview.new_heights.has(cell):
		if not m_state.unit_at(cell):
			_draw_text("%+d" % (m_preview.new_heights[cell] - m_state.height(cell)), area, int(m_cell * 0.6), BoardOverlay.NEW_HEIGHT)
	elif m_preview.new_cracks.has(cell):
		Glyphs.crack(self, area, m_preview.new_cracks[cell])


func _draw_text(text: String, area: Rect2, font_size: int, color: Color) -> void:
	var font: Font = get_theme_font(&"bold_font", &"RichTextLabel")
	var baseline: Vector2 = Vector2(area.position.x, area.get_center().y + font_size * 0.36)
	draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, font_size, 4, Color.BLACK)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, font_size, color)


func _draw_result() -> void:
	var actor: BattleUnit = m_state.units[0] if not m_state.units.is_empty() else null
	if actor and actor.type == &"marksman":
		var target: Vector2 = _center(m_preview.touched.keys()[0])
		Glyphs.arrow(self, _center(actor.cell) + Vector2(m_cell * 0.45, 0.0), target - Vector2(m_cell * 0.4, 0.0), 2.0, Glyphs.AIM)
	for event: BattleEvent in m_preview.result.events:
		if event.kind == BattleEvent.Kind.BOLT:
			Glyphs.bolt(self, _center(event.cell) + Vector2(m_cell * 0.3, -m_cell * 0.35), m_cell * 0.4)
	for unit_id: int in m_preview.moves:
		Glyphs.arrow(self, _center(m_state.units[unit_id].cell), _center(m_preview.moves[unit_id]), 2.5, BoardOverlay.PUSH)
	for unit_id: int in m_preview.stunned_ids:
		Glyphs.dashed_ring(self, _center(m_state.units[unit_id].cell), m_cell * 0.46, 2.0, BoardView.STUN)
	for unit_id: int in m_preview.bound_ids:
		Glyphs.dashed_ring(self, _center(m_state.units[unit_id].cell), m_cell * 0.46, 2.5, BoardView.BIND)
	for unit_id: int in m_preview.dead_ids:
		if m_preview.moves.has(unit_id):  # 낙사만 표시한다
			Glyphs.cross(self, _center(m_preview.moves[unit_id]), minf(m_cell * 0.34, 10.0), Glyphs.DEATH)


func _center(cell: Vector2i) -> Vector2:
	return m_origin + (Vector2(cell) + Vector2(0.5, 0.5)) * m_cell
