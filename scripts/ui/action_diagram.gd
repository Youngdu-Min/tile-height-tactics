class_name ActionDiagram
extends Control
## 행동을 작은 맵에서 실제 규칙으로 실행한 결과를 비스듬히 본 그림. 방향은 게임의 첫 카메라와 같다. 수치를 고치면 그림도 따라 바뀐다.

const TILE_MATERIAL: ShaderMaterial = preload("res://assets/materials/tile.tres")
## 한 층의 높이(반너비의 배수)
const LEVEL: float = 0.5
const FLATTEN: Vector2 = Vector2(1.0, 0.5)
const EDGE: Color = Color(0.0, 0.0, 0.0, 0.35)

var m_state: BattleState
var m_preview: ActionPreview
var m_size: Vector2i
var m_areas: Dictionary[Vector2i, Color] = {}
## 칸 위에 적을 피해. 적 공격 그림에만 쓴다.
var m_damages: Dictionary[Vector2i, int] = {}
## 그림에서 가장 낮은 칸의 높이. 그 아래는 그리지 않는다.
var m_floor: int
## 칸 마름모의 반너비
var m_half: float
var m_origin: Vector2


## scene: help.json 의 {map, units, picks}. 첫 유닛이 행동하는 유닛이다.
func setup(action_id: StringName, scene: Dictionary) -> void:
	m_state = _build_state(scene)
	m_size = Vector2i(scene.map[0].length(), scene.map.size())
	var picks: Array[Vector2i] = []
	for pick: Array in scene.picks:
		picks.append(StageCatalog.to_cell(pick))
	if CardRules.ALL.has(action_id):
		var last: Vector2i = BoardMarks.NO_CELL if picks.is_empty() else picks.pop_back()
		m_preview = ActionPreview.for_card(m_state, action_id, picks, last)
	elif action_id == &"move":
		_mark(Movement.reach(m_state, m_state.units[0], Balance.PLAYER_MOVE).keys(), UnitView.PLAYER_COLOR)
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


## 평지에서 적의 공격이 닿는 칸과 피해. 적이 한가운데에 있다.
func setup_attack(type: StringName, attack: StringName) -> void:
	m_damages = EnemyAttacks.damages(type, attack)
	var reach: int = 2
	for offset: Vector2i in m_damages:
		reach = maxi(reach, maxi(offset.x, offset.y))
	m_size = Vector2i.ONE * (reach * 2 + 1)
	m_state = _build_state({"map": [str(EnemyAttacks.FLAT_HEIGHT)], "units": [[String(type), reach, reach]]})
	m_areas.clear()
	_mark(m_damages.keys().map(func(offset: Vector2i) -> Vector2i: return offset + m_state.units[0].cell), BoardView.RED)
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
	m_floor = Balance.MAX_HEIGHT
	for cell: Vector2i in _cells():
		m_floor = mini(m_floor, _height(cell))
	_fit()
	var level_colors: PackedColorArray = TILE_MATERIAL.get_shader_parameter(&"level_colors")
	for cell: Vector2i in _cells():
		_draw_cell(cell, level_colors[_height(cell)])
	# 유닛과 글자는 앞 블록에 가리지 않게 블록을 다 그린 뒤에 세운다.
	for unit: BattleUnit in m_state.units:
		Glyphs.token(self, unit.type, _stand(unit.cell), _radius())
	for offset: Vector2i in m_damages:
		_draw_text(str(m_damages[offset]), offset + m_state.units[0].cell, m_half, Color.WHITE)
	if m_preview:
		for cell: Vector2i in m_preview.new_heights:
			if not m_state.unit_at(cell):
				_draw_text("%+d" % (m_preview.new_heights[cell] - _height(cell)), cell, m_half * 0.9, BoardOverlay.NEW_HEIGHT)
		_draw_result()
	elif not m_areas.is_empty() and not m_state.units[0].is_player and m_areas.has(m_state.units[0].cell):  # 홍수에 잠긴 유닛
		Glyphs.cross(self, _stand(m_state.units[0].cell), _radius() * 0.8, Glyphs.DEATH)


## 뒤쪽 칸부터
func _cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for depth: int in m_size.x + m_size.y - 1:
		for column: int in m_size.x:
			if depth - column >= 0 and depth - column < m_size.y:
				cells.append(Vector2i(column, depth - column))
	return cells


## 적 공격 그림은 보드보다 넓은 평지다.
func _height(cell: Vector2i) -> int:
	return EnemyAttacks.FLAT_HEIGHT if not m_damages.is_empty() else m_state.height(cell)


## 블록과 그 위에 선 것까지 모두 들어오는 가장 큰 크기로 맞춘다.
func _fit() -> void:
	m_half = 1.0
	m_origin = Vector2.ZERO
	var bounds: Rect2 = Rect2(_top(Vector2i.ZERO), Vector2.ZERO)
	for cell: Vector2i in _cells():
		var top: Vector2 = _top(cell)
		bounds = bounds.expand(top - Vector2(1.0, 0.5)).expand(top + Vector2(1.0, 0.5 + LEVEL * (_height(cell) - m_floor + 1)))
	for unit: BattleUnit in m_state.units:
		bounds = bounds.expand(_stand(unit.cell) - Vector2(0.0, _radius()))
	if m_preview:
		for event: BattleEvent in m_preview.result.events:
			if event.kind == BattleEvent.Kind.BOLT:
				bounds = bounds.expand(_bolt_center(event.cell) + Vector2(0.4, -0.65))
	bounds = bounds.grow(0.08)
	m_half = minf(size.x / bounds.size.x, size.y / bounds.size.y)
	m_origin = size / 2.0 - bounds.get_center() * m_half


## 칸 윗면의 가운데
func _top(cell: Vector2i) -> Vector2:
	return m_origin + Vector2(cell.x - cell.y, (cell.x + cell.y) * 0.5 - (_height(cell) - m_floor) * LEVEL) * m_half


## 윗면에 세운 유닛 표시의 가운데
func _stand(cell: Vector2i) -> Vector2:
	return _top(cell) - Vector2(0.0, m_half * 0.2)


func _radius() -> float:
	return minf(m_half * 0.52, 12.0)


func _bolt_center(cell: Vector2i) -> Vector2:
	return _stand(cell) + Vector2(0.45, -0.45) * m_half


## 블록, 범위 색, 갈라짐
func _draw_cell(cell: Vector2i, color: Color) -> void:
	var top: Vector2 = _top(cell)
	var half: Vector2 = Vector2(m_half, m_half * 0.5)
	var levels: int = _height(cell) - m_floor + 1
	Glyphs.block(self, top + Vector2(0.0, levels * LEVEL * m_half), top, half, color, RuleDiagram.DIRT)
	for level: int in range(1, levels):
		var line: Vector2 = top + Vector2(0.0, level * LEVEL * m_half)
		draw_polyline([line - Vector2(half.x, 0.0), line + Vector2(0.0, half.y), line + Vector2(half.x, 0.0)], EDGE, 1.0, true)
	if m_areas.has(cell):
		draw_colored_polygon(Glyphs.diamond(top, half), Color(m_areas[cell], 0.45))
	var outline: PackedVector2Array = Glyphs.diamond(top, half)
	outline.append(outline[0])
	draw_polyline(outline, EDGE, 1.0, true)
	if m_preview and m_preview.new_cracks.has(cell) and not m_preview.new_heights.has(cell):
		draw_set_transform(top, 0.0, FLATTEN)
		Glyphs.crack(self, Rect2(Vector2.ZERO, Vector2.ZERO).grow(m_half * 0.8), m_preview.new_cracks[cell])
		draw_set_transform(Vector2.ZERO)


func _draw_text(text: String, cell: Vector2i, font_size: float, color: Color) -> void:
	var font: Font = get_theme_font(&"bold_font", &"RichTextLabel")
	var pixels: int = clampi(roundi(font_size), 8, 22)
	var baseline: Vector2 = _top(cell) + Vector2(-m_half, pixels * 0.36)
	draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, m_half * 2.0, pixels, 4, Color.BLACK)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, m_half * 2.0, pixels, color)


func _draw_result() -> void:
	var actor: BattleUnit = m_state.units[0] if not m_state.units.is_empty() else null
	if actor and actor.type == &"marksman":
		var from: Vector2 = _stand(actor.cell)
		var to: Vector2 = _stand(m_preview.touched.keys()[0])
		var gap: Vector2 = (to - from).normalized() * _radius()
		Glyphs.arrow(self, from + gap, to - gap, 2.0, Glyphs.AIM)
	for event: BattleEvent in m_preview.result.events:
		if event.kind == BattleEvent.Kind.BOLT:
			Glyphs.bolt(self, _bolt_center(event.cell), m_half * 0.5)
	for unit_id: int in m_preview.stunned_ids:
		_draw_ring(m_state.units[unit_id].cell, BoardView.STUN)
	for unit_id: int in m_preview.bound_ids:
		_draw_ring(m_state.units[unit_id].cell, BoardView.BIND)
	for unit_id: int in m_preview.moves:
		Glyphs.arrow(self, _stand(m_state.units[unit_id].cell), _stand(m_preview.moves[unit_id]), 2.0, BoardOverlay.PUSH)
	for unit_id: int in m_preview.dead_ids:
		if m_preview.moves.has(unit_id):  # 낙사만 표시한다
			Glyphs.cross(self, _stand(m_preview.moves[unit_id]), _radius() * 0.8, Glyphs.DEATH)


## 윗면에 눕힌 고리
func _draw_ring(cell: Vector2i, color: Color) -> void:
	draw_set_transform(_top(cell), 0.0, FLATTEN)
	Glyphs.dashed_ring(self, Vector2.ZERO, m_half * 0.8, 2.5, color)
	draw_set_transform(Vector2.ZERO)
