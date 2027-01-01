class_name BoardOverlay
extends Control
## 보드 위에 언제나 보여야 하는 표시(체력 칸, 프리뷰 화살표)를 2D로 겹쳐 그리고, 보드의 마우스 입력을 받는다.

signal cell_hovered(cell: Vector2i)
signal cell_clicked(cell: Vector2i)
signal cancelled

const BACKING: Color = Color(0.03, 0.03, 0.04, 0.88)
const LOSS: Color = Color(1.0, 0.86, 0.31)
const BLOCKED: Color = Color("ff9d3d")
const PUSH: Color = Color("9ad8ff")
const NEW_HEIGHT: Color = Color(1.0, 0.9, 0.47)

var board: BoardView
## 고른 아군을 다시 누르면 잡힐 행동. 그 아군에 마우스를 올리면 아이콘으로 보인다.
var next_action: StringName

var m_hover: Vector2i = BoardMarks.NO_CELL
## 공유 깜빡임 위상 0~1
var m_blink: float = 0.0


func _ready() -> void:
	mouse_exited.connect(func() -> void: _set_hover(BoardMarks.NO_CELL))


func _process(_delta: float) -> void:
	m_blink = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 340.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hover(board.cell_at(event.position))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			cancelled.emit()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_set_hover(board.cell_at(event.position))
			if m_hover != BoardMarks.NO_CELL:
				cell_clicked.emit(m_hover)


func _draw() -> void:
	if not board or not board.state:
		return
	if board.timeline:
		_draw_bolt()
	elif board.marks:
		_draw_marks(board.marks)
	for unit: BattleUnit in _units_in_draw_order():
		_draw_unit(unit)
	if not board.timeline and next_action != &"" and board.marks.selected_id >= 0:
		_draw_next_action(board.state.units[board.marks.selected_id])


## 겹치면 뒤에 그린 것이 위에 보인다: 나머지 → 피해 볼 유닛 → 고른 유닛 → 마우스를 올린 유닛
func _units_in_draw_order() -> Array[BattleUnit]:
	var layers: Array[Array] = [[], [], [], []]
	for unit: BattleUnit in board.state.units:
		if unit.is_dead:
			continue
		var layer: int = 0
		if not board.timeline and board.marks:
			if unit.cell == m_hover:
				layer = 3
			elif unit.id == board.marks.selected_id:
				layer = 2
			elif board.marks.hp_loss_of(unit) > 0:
				layer = 1
		layers[layer].append(unit)
	var units: Array[BattleUnit] = []
	for layer_units: Array in layers:
		units.append_array(layer_units)
	return units


## 다른 UI가 마우스를 잡고 있는 동안(카드 끌기) 가리키는 칸을 알려 준다.
func point_at(point: Vector2) -> void:
	_set_hover(board.cell_at(point))


func _set_hover(cell: Vector2i) -> void:
	if cell != m_hover:
		m_hover = cell
		cell_hovered.emit(cell)


func _draw_marks(marks: BoardMarks) -> void:
	if marks.preview:
		for cell: Vector2i in marks.preview.new_heights:
			_draw_new_height(cell, marks.preview.new_heights[cell])
	for line: ThreatMap.BlockedLine in marks.threat.blocked_lines:
		_draw_blocked(line, BLOCKED)
	if marks.blocked_shot:
		_draw_blocked(marks.blocked_shot, Glyphs.AIM)
	if not marks.preview:
		return
	for unit_id: int in marks.preview.moves:
		var from: Vector2 = _screen(board.state.units[unit_id].cell)
		var to: Vector2 = _screen(marks.preview.moves[unit_id])
		draw_line(from, to - (to - from).normalized() * 10.0, PUSH, 3.5, true)
		Glyphs.arrow_head(self, to, (to - from).angle(), 15.0, PUSH)
	for unit_id: int in marks.preview.dead_ids:
		_draw_death(marks.preview.result.units[unit_id].cell)


## 바뀐 뒤의 윗면이 놓일 자리
func _draw_new_height(cell: Vector2i, height: int) -> void:
	var corners: PackedVector2Array = []
	for offset: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		corners.append(board.to_screen(Vector3(cell.x + offset.x, height * BoardView.LEVEL_HEIGHT, cell.y + offset.y)))
	draw_colored_polygon(corners, Color(NEW_HEIGHT, 0.3))
	for index: int in 4:
		draw_dashed_line(corners[index], corners[(index + 1) % 4], NEW_HEIGHT, 2.0, 5.0)


## 막힌 경로는 막은 칸 앞에서 끝나고, 막은 자리에 충돌 표시가 찍힌다.
func _draw_blocked(line: ThreatMap.BlockedLine, color: Color) -> void:
	var tint: Color = Color(color, 0.55 + 0.45 * m_blink)
	if line.from != line.to:
		draw_dashed_line(_screen(line.from), _screen(line.to), tint, 3.0, 7.0)
	var center: Vector2 = _screen(line.blocker) + Vector2(0.0, -5.0)
	draw_circle(center, 9.0, Color(0.0, 0.0, 0.0, 0.5), true, -1.0, true)
	draw_circle(center, 9.0, tint, false, 3.0, true)
	for index: int in 8:
		var ray: Vector2 = Vector2.from_angle(index * PI / 4.0 + PI / 8.0)
		draw_line(center + ray * 11.5, center + ray * 16.0, tint, 2.4, true)


func _draw_death(cell: Vector2i) -> void:
	var center: Vector2 = board.to_screen(board.top_center(cell) + Vector3.UP * (0.0 if board.rig.is_flat else 0.75))
	Glyphs.cross(self, center, 16.0, Color(Glyphs.DEATH, 0.55 + 0.45 * m_blink))


func _draw_bolt() -> void:
	if board.timeline.batch.is_empty() or board.timeline.batch[0].kind != BattleEvent.Kind.BOLT:
		return
	var target: Vector2 = _screen(board.timeline.batch[0].cell)
	var fade: float = 1.0 - board.timeline.progress
	var points: PackedVector2Array = []
	for index: int in 9:
		var jitter: float = randf_range(-16.0, 16.0) if index < 8 else 0.0
		points.append(Vector2(target.x + 40.0 * (1.0 - index / 8.0) + jitter, target.y * index / 8.0))
	draw_polyline(points, Color(0.55, 0.75, 1.0, 0.45 * fade), 14.0, true)
	draw_polyline(points, Color(1.0, 1.0, 0.85, fade), 4.0, true)


## 체력 1당 칸 하나. 깜빡이는 칸이 이번에 잃을 체력이다.
func _draw_unit(unit: BattleUnit) -> void:
	var is_flat: bool = board.rig.is_flat
	var color: Color = UnitView.PLAYER_COLOR if unit.is_player else UnitView.ENEMY_COLOR
	var anchor: Vector2 = board.to_screen(board.unit_position(unit.id) + Vector3.UP * (0.0 if is_flat else 1.08))
	var cell_width: float = 11.0 if is_flat and not unit.is_player else 7.0
	var width: float = unit.max_hp * (cell_width + 1.0) - 1.0
	var origin: Vector2 = anchor + Vector2(-width / 2.0, 19.0 if is_flat else -11.0)
	if is_flat:
		_draw_token(unit, anchor, color)
	draw_rect(Rect2(origin, Vector2(width, 9.0)).grow(2.0), BACKING)
	var loss: int = 0 if board.timeline else board.marks.hp_loss_of(unit)
	for index: int in unit.max_hp:
		var tint: Color = Color(1.0, 1.0, 1.0, 0.13)
		if index < unit.hp:
			tint = color if index < unit.hp - loss else Color(LOSS, 0.3 + 0.7 * m_blink)
		draw_rect(Rect2(origin + Vector2(index * (cell_width + 1.0), 0.0), Vector2(cell_width, 9.0)), tint)
	var will_be_bound: bool = not board.timeline and board.marks.preview and board.marks.preview.bound_ids.has(unit.id)
	if board.state.is_bound(unit) or will_be_bound:
		var badge: Vector2 = anchor + Vector2(20.0, -20.0) if is_flat else origin + Vector2(width / 2.0, -16.0)
		Glyphs.bind(self, badge, 11.0, 1.0 if board.state.is_bound(unit) else 0.3 + 0.7 * m_blink)


## 체력 칸의 오른쪽 끝에 붙인다.
func _draw_next_action(unit: BattleUnit) -> void:
	if unit.cell != m_hover:
		return
	var is_flat: bool = board.rig.is_flat
	var anchor: Vector2 = board.to_screen(board.unit_position(unit.id) + Vector3.UP * (0.0 if is_flat else 1.08))
	var center: Vector2 = anchor + Vector2(unit.max_hp * 4.0 + 17.0, 23.0 if is_flat else -7.0)
	draw_circle(center, 14.0, BACKING, true, -1.0, true)
	draw_circle(center, 14.0, UnitView.PLAYER_COLOR, false, 2.0, true)
	draw_texture_rect(Icons.TEXTURES[next_action], Rect2(center - Vector2.ONE * 10.0, Vector2.ONE * 20.0), false)


## 납작 뷰의 유닛: 진영 색 원 위에 종류 도형
func _draw_token(unit: BattleUnit, center: Vector2, color: Color) -> void:
	var is_dimmed: bool = unit.is_player and unit.has_acted
	draw_circle(center, 18.0, color.darkened(0.55 if is_dimmed else 0.25), true, -1.0, true)
	draw_circle(center, 18.0, Color.WHITE if board.marks.selected_id == unit.id else Color.BLACK, false, 2.5, true)
	Glyphs.shape(self, Glyphs.SHAPES[unit.type], center, 9.0, Color.WHITE)
	if board.state.is_stunned(unit):
		draw_circle(center, 22.0, BoardView.STUN, false, 3.0, true)
	if board.state.is_bound(unit):
		draw_circle(center, 26.0, BoardView.BIND, false, 3.0, true)


func _screen(cell: Vector2i) -> Vector2:
	return board.to_screen(board.top_center(cell))
