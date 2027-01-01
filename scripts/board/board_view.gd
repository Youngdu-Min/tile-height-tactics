class_name BoardView
extends Node3D
## 3D 보드. 상태와 BoardMarks 를 받아 정지 화면을 그리고, 이벤트 목록을 받으면 과정을 재생한다.
## 자식 노드는 모두 Grid 아래에 있어 칸 좌표 (x, 높이, y) 를 그대로 쓴다.

signal playback_finished
## 재생에서 이벤트 하나가 시작됐다.
signal event_played(event: BattleEvent)

const LEVEL_HEIGHT: float = 0.45
## 높이 0 타일이 바닥 아래로 보이는 두께
const BASE_DEPTH: float = 0.45
const UNIT_HEIGHT: float = 1.0
const PROJECTILE_START: float = 0.35
## 웹용 렌더러는 햇빛과 주변광을 더 밝게 더한다. PC 화면과 땅 색이 같아지도록 잰 값이다.
const WEB_AMBIENT: float = 0.36
const WEB_SUN: float = 0.3
const RANGED_TYPES: Array[StringName] = [&"marksman", &"direct", &"arc"]
const TILE_MATERIAL: ShaderMaterial = preload("res://assets/materials/tile.tres")
const SEE_THROUGH_SHADER: Shader = preload("res://shaders/tile_see_through.gdshader")
const PALETTE_MIX: float = 0.9

const YELLOW: Color = Color("ffe632")
const ORANGE: Color = Color("ff8c00")
const RED: Color = Color("f01818")
const PINK: Color = Color("ff9999")
const WET: Color = Color("328cff")
const STUN: Color = Color("ffd54a")
const BIND: Color = Color("5fe0c0")

## 높은 칸에 가려진 공격 예고와 범위를 빗금으로 비춘다.
@export var is_showing_hidden_marks: bool = true
## 유닛이나 표시된 칸을 가리는 블록은 마우스를 올리면 반투명해진다.
@export var is_seeing_through: bool = true

## 지금 화면에 보이는 상태. 재생 중에는 과정 상태다.
var state: BattleState
var marks: BoardMarks
var timeline: BattleTimeline
var is_showing_numbers: bool = false
## 재생 속도. 재생이 끝나면 1로 돌아간다.
var playback_speed: float = 1.0

var m_tiles: Dictionary[Vector2i, MeshInstance3D] = {}
var m_numbers: Dictionary[Vector2i, Label3D] = {}
var m_units: Dictionary[int, UnitView] = {}
var m_ghosts: Array[UnitView] = []
var m_see_through_material: ShaderMaterial
var m_see_through_cell: Vector2i = BoardMarks.NO_CELL
## 마지막으로 표시를 그렸을 때 카메라가 있던 방향
var m_painted_view: Vector3

@onready var rig: CameraRig = $CameraRig
@onready var sounds: SoundPlayer = $Sounds
@onready var m_grid: Node3D = $Grid
@onready var m_unit_root: Node3D = $Grid/Units
@onready var m_ghost_root: Node3D = $Grid/Ghosts
@onready var m_painter: TilePainter = $Grid/TilePainter
@onready var m_hidden_painter: TilePainter = $Grid/HiddenPainter
@onready var m_walk_painter: TilePainter = $Grid/WalkPainter
@onready var m_flood: MeshInstance3D = $Grid/Flood
@onready var m_projectile: MeshInstance3D = $Grid/Projectile


func _ready() -> void:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		($Environment as WorldEnvironment).environment.ambient_light_energy = WEB_AMBIENT
		($CameraRig/Sun as DirectionalLight3D).light_energy = WEB_SUN
	m_grid.position = Vector3(-Balance.GRID_SIZE / 2.0, 0.0, -Balance.GRID_SIZE / 2.0)
	# 바닥 두께가 한 층이라 기둥은 최대 높이보다 한 층 더 길다. 모든 타일이 메시 하나를 함께 쓴다.
	var tile_mesh: ArrayMesh = TileMesh.build(LEVEL_HEIGHT, Balance.MAX_HEIGHT + 1)
	TILE_MATERIAL.set_shader_parameter(&"level_height", LEVEL_HEIGHT)
	TILE_MATERIAL.set_shader_parameter(&"base_y", -BASE_DEPTH)
	m_see_through_material = TILE_MATERIAL.duplicate()
	m_see_through_material.shader = SEE_THROUGH_SHADER
	m_see_through_material.set_shader_parameter(&"palette_mix", PALETTE_MIX)
	m_see_through_material.render_priority = -1  # 윗면의 표시보다 먼저 그린다
	for cell: Vector2i in BattleState.all_cells():
		var tile: MeshInstance3D = MeshInstance3D.new()
		tile.mesh = tile_mesh
		tile.material_override = TILE_MATERIAL
		$Grid/Tiles.add_child(tile)
		m_tiles[cell] = tile
		var number: Label3D = Label3D.new()
		number.font_size = 64
		number.outline_size = 18
		number.pixel_size = 0.0042
		$Grid/Numbers.add_child(number)
		m_numbers[cell] = number


func _process(delta: float) -> void:
	if timeline:
		timeline.advance(delta * playback_speed)
		if timeline.is_finished:
			skip()
			return
	if state:
		_place_tiles()
		_place_units()
		if timeline or (marks and m_painted_view != rig.camera.global_basis.z):  # 돌리면 가려지는 칸이 바뀐다
			_paint()
		_paint_walk()


## 새 전투: 유닛 모델을 다시 만든다.
func load_battle(battle_state: BattleState) -> void:
	timeline = null
	for view: UnitView in m_units.values():
		view.queue_free()
	m_units.clear()
	for unit: BattleUnit in battle_state.units:
		var view: UnitView = UnitView.create(unit.type, unit.is_player)
		if unit.is_elite:
			view.scale = Vector3.ONE * UnitView.ELITE_SCALE
		m_unit_root.add_child(view)
		m_units[unit.id] = view
		view.face(_direction_to_nearest_foe(battle_state, unit), true)


func refresh(battle_state: BattleState, board_marks: BoardMarks) -> void:
	state = battle_state
	marks = board_marks
	for unit: BattleUnit in state.units:
		var view: UnitView = m_units[unit.id]
		view.set_fade(1.0 if unit.is_dead else 0.0)
		view.set_bound(state.is_bound(unit))
		view.set_dimmed(unit.is_player and (unit.has_acted or state.is_stunned(unit)))
		view.rest()
		if unit.intent and not unit.is_dead:
			view.face(unit.intent.direction if unit.intent.is_charge else unit.intent.target - unit.cell)
	_place_tiles()
	_place_units()
	_place_ghosts()
	_paint()


## before 는 행동 직전의 복제본이다. 재생이 끝나면 playback_finished 를 보낸다.
func play(before: BattleState, events: Array[BattleEvent]) -> void:
	state = before
	timeline = BattleTimeline.new(before, events)
	timeline.event_started.connect(_on_event_started)
	sounds.begin_action()
	timeline.start()
	_clear_ghosts()
	if timeline.is_finished:
		skip()


## 재생을 끝낸다. 결과는 이미 정해져 있으므로 다음 refresh 가 그 상태를 그린다.
func skip() -> void:
	timeline = null
	playback_speed = 1.0
	m_projectile.hide()
	playback_finished.emit()


## 화면 좌표에 보이는 칸. 타일 옆면과 유닛도 그 칸으로 집힌다.
func cell_at(screen_position: Vector2) -> Vector2i:
	var origin: Vector3 = m_grid.to_local(rig.camera.project_ray_origin(screen_position))
	var direction: Vector3 = rig.camera.project_ray_normal(screen_position)
	var nearest: float = INF
	var found: Vector2i = BoardMarks.NO_CELL
	for cell: Vector2i in m_tiles:
		var top: float = m_tiles[cell].position.y
		if not rig.is_flat and state.unit_at(cell):
			top += UNIT_HEIGHT
			var body: AABB = AABB(Vector3(cell.x + 0.25, top - UNIT_HEIGHT, cell.y + 0.25), Vector3(0.5, UNIT_HEIGHT, 0.5))
			var body_hit: Variant = body.intersects_ray(origin, direction)
			if body_hit != null and origin.distance_to(body_hit) < nearest:
				nearest = origin.distance_to(body_hit)
				found = cell
			top -= UNIT_HEIGHT
		var column: AABB = AABB(Vector3(cell.x, -BASE_DEPTH, cell.y), Vector3(1.0, top + BASE_DEPTH, 1.0))
		var hit: Variant = column.intersects_ray(origin, direction)
		if hit != null and origin.distance_to(hit) < nearest:
			nearest = origin.distance_to(hit)
			found = cell
	return found


## 칸 좌표의 점 → 화면 좌표
func to_screen(point: Vector3) -> Vector2:
	return rig.camera.unproject_position(m_grid.to_global(point))


## 윗면 중심
func top_center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5, m_tiles[cell].position.y, cell.y + 0.5)


func unit_position(unit_id: int) -> Vector3:
	return m_units[unit_id].position


func turn_unit(unit_id: int, direction: Vector2i, is_instant: bool = false) -> void:
	m_units[unit_id].face(direction, is_instant)


func glow_unit(unit_id: int, amount: float) -> void:
	if m_units.has(unit_id):
		m_units[unit_id].glow_outline(amount)


## 지형에 가려지지 않고 보이는 몸의 비율(0~1)
func visible_ratio(unit_id: int) -> float:
	const SAMPLES: int = 10
	var seen: int = 0
	for index: int in SAMPLES:
		var point: Vector3 = unit_position(unit_id) + Vector3.UP * UNIT_HEIGHT * (index + 0.5) / SAMPLES
		seen += int(_blockers_of(point).is_empty())
	return float(seen) / SAMPLES


func _place_tiles() -> void:
	var toward_camera: Vector3 = Basis(Vector3.UP, rig.rotation.y) * (Vector3(-0.36, 0.0, -0.34) if rig.is_flat else Vector3(0.0, 0.0, 0.34))
	var are_numbers_visible: bool = is_showing_numbers or rig.is_flat
	for cell: Vector2i in m_tiles:
		var level: float = timeline.level_of(cell) if timeline else float(state.height(cell))
		m_tiles[cell].position = Vector3(cell.x + 0.5, level * LEVEL_HEIGHT, cell.y + 0.5)
		var number: Label3D = m_numbers[cell]
		number.visible = are_numbers_visible
		if are_numbers_visible:
			number.text = str(state.height(cell))
			number.position = m_tiles[cell].position + toward_camera + Vector3.UP * 0.03
			number.rotation = Vector3(-PI / 2.0, rig.rotation.y, 0.0)
	var flood_level: float = timeline.flood_level() if timeline else float(state.flood_level)
	m_flood.visible = flood_level > 0.0
	if m_flood.visible:
		var depth: float = flood_level * LEVEL_HEIGHT - 0.08
		m_flood.position.y = depth / 2.0
		m_flood.scale.y = maxf(depth, 0.01)
	TILE_MATERIAL.set_shader_parameter(&"palette_mix", 1.0 if rig.is_flat else PALETTE_MIX)
	m_unit_root.visible = not rig.is_flat
	m_ghost_root.visible = not rig.is_flat


func _place_units() -> void:
	for unit: BattleUnit in state.units:
		var view: UnitView = m_units[unit.id]
		view.position = top_center(unit.cell)
		if not timeline:
			continue
		var move: BattleEvent = timeline.move_event_of(unit.id)
		if move:
			view.position = _moving_position(move)
		if timeline.shake_times.has(unit.id):
			var elapsed: float = (timeline.clock - timeline.shake_times[unit.id]) / Balance.TIME_HIT
			if elapsed < 1.0:
				view.position += rig.basis.x * sin(elapsed * 34.0) * (1.0 - elapsed) * 0.08
		if timeline.death_times.has(unit.id):
			var fade: float = clampf((timeline.clock - timeline.death_times[unit.id]) / Balance.TIME_DIE, 0.0, 1.0)
			view.set_fade(smoothstep(0.55, 1.0, fade))
	_place_projectile()


func _moving_position(event: BattleEvent) -> Vector3:
	var from: Vector3 = top_center(event.from_cell)
	var to: Vector3 = top_center(event.cell)
	var forward: float = timeline.progress
	var down: float = smoothstep(0.25, 0.75, timeline.progress)
	if event.kind == BattleEvent.Kind.FALL:  # 턱 밖으로 밀려난 뒤 가속하며 떨어진다
		forward = minf(1.0, timeline.progress * 1.8)
		down = pow(maxf(0.0, timeline.progress - 0.3) / 0.7, 2.0)
	var hop: float = sin(timeline.progress * PI) * 0.16 if absf(from.y - to.y) > 0.01 else 0.0
	return Vector3(lerpf(from.x, to.x, forward), lerpf(from.y, to.y, down) + hop, lerpf(from.z, to.z, forward))


func _place_projectile() -> void:
	m_projectile.hide()
	if not timeline or timeline.batch.is_empty() or timeline.batch[0].kind != BattleEvent.Kind.ATTACK:
		return
	var attacker: BattleUnit = state.units[timeline.batch[0].unit_id]
	if not RANGED_TYPES.has(attacker.type) or timeline.progress < PROJECTILE_START:
		return
	var flight: float = (timeline.progress - PROJECTILE_START) / (1.0 - PROJECTILE_START)
	var from: Vector3 = top_center(attacker.cell) + Vector3.UP * 0.5
	var to: Vector3 = top_center(timeline.batch[0].cell) + Vector3.UP * 0.5
	m_projectile.show()
	m_projectile.position = from.lerp(to, flight)
	if attacker.type == &"arc":
		m_projectile.position.y += sin(flight * PI) * 1.6


func _place_ghosts() -> void:
	_clear_ghosts()
	if not marks.preview:
		return
	for unit_id: int in marks.preview.moves:
		var unit: BattleUnit = state.units[unit_id]
		var ghost: UnitView = UnitView.create_ghost(unit.type, unit.is_player)
		m_ghost_root.add_child(ghost)
		ghost.position = top_center(marks.preview.moves[unit_id])
		ghost.rotation.y = m_units[unit_id].rotation.y
		m_ghosts.append(ghost)


func _clear_ghosts() -> void:
	for ghost: UnitView in m_ghosts:
		ghost.queue_free()
	m_ghosts.clear()


func _on_event_started(event: BattleEvent) -> void:
	sounds.play_event(event, state)
	event_played.emit(event)
	for unit_id: int in m_units:
		if unit_id != event.unit_id:
			m_units[unit_id].rest()
	match event.kind:
		BattleEvent.Kind.MOVE:
			if event.is_slide:
				m_units[event.unit_id].play(&"Jump_Idle")
			else:
				m_units[event.unit_id].play(&"Running_A" if event.is_dash else &"Walking_A", 1.6)
				m_units[event.unit_id].face(event.cell - event.from_cell)
		BattleEvent.Kind.FALL:
			m_units[event.unit_id].play(&"Jump_Idle")
		BattleEvent.Kind.ATTACK:
			m_units[event.unit_id].face(event.cell - state.units[event.unit_id].cell)
			m_units[event.unit_id].play_attack()
		BattleEvent.Kind.COLLIDE:
			m_units[event.unit_id].play(&"Hit_A", 1.6)
			m_units[event.other_id].play(&"Hit_A", 1.6)
		BattleEvent.Kind.DAMAGE:
			m_units[event.unit_id].play(&"Hit_A", 1.6)
		BattleEvent.Kind.DIE:
			m_units[event.unit_id].play_death()


# ---- 타일 위 표시. 아래에 깔리는 것부터 그린다.

func _paint() -> void:
	m_painted_view = rig.camera.global_basis.z
	m_painter.begin()
	m_hidden_painter.begin()
	_paint_cracks()
	if timeline:
		_paint_water()
		_paint_threat(ThreatMap.build(state))
	else:
		_paint_choices()
		if marks.preview:
			_paint_preview(marks.preview)
		if marks.selected_id >= 0:
			_paint_selection(state.units[marks.selected_id].cell)
		_paint_threat(marks.threat)
		if marks.hover_cell != BoardMarks.NO_CELL:
			m_painter.border(marks.hover_cell, _top(marks.hover_cell), [], 0.035, Color(1.0, 1.0, 1.0, 0.8))
	_paint_stuns()
	m_painter.finish()
	m_hidden_painter.finish()
	_update_see_through()


func _paint_cracks() -> void:
	for cell: Vector2i in m_tiles:
		var stage: int = Balance.crack_stage(state.tile_hp(cell))
		if stage == 0:
			continue
		if stage == 4:
			m_painter.fill(cell, _top(cell), Color(0.07, 0.035, 0.02, 0.25))
		var width: float = 0.08 if stage == 4 else 0.035 + 0.01 * stage
		m_painter.crack(cell, _top(cell), stage, width, Color(0.09, 0.05, 0.03, 0.9))


func _paint_choices() -> void:
	_paint_moves()
	_paint_area(marks.target_cells, ORANGE, 0.38, 0.1)
	if not marks.walk.is_empty():
		var goal: Vector2i = marks.walk[-1]
		m_painter.fill(goal, _top(goal), Color(UnitView.PLAYER_COLOR, 0.5), 0.22)
		m_painter.border(goal, _top(goal), [], 0.06, Color("a8d4ff"))


## 적의 이동 범위는 같은 빨강인 공격 예고와 헷갈리지 않게 옅고 깜빡이지 않는다.
func _paint_moves() -> void:
	if marks.selected_id < 0 or state.units[marks.selected_id].is_player:
		_paint_area(marks.move_cells, UnitView.PLAYER_COLOR, 0.25)
		return
	for cell: Vector2i in marks.move_cells:
		m_painter.fill(cell, _top(cell), Color(UnitView.ENEMY_COLOR, 0.15))
		m_painter.border(cell, _top(cell), marks.move_cells, 0.05, Color(UnitView.ENEMY_COLOR, 0.7))
	_paint_hidden(marks.move_cells, UnitView.ENEMY_COLOR, 0.35)


## 이동 경로. 네 모서리 선이 계속 움직이므로 매 프레임 다시 그린다.
func _paint_walk() -> void:
	const LINE: Color = Color("eaf4ff")
	const SHADE: Color = Color(0.0, 0.0, 0.0, 0.6)
	m_walk_painter.begin()
	if not timeline and marks and marks.walk.size() > 1:
		_paint_walk_line(marks.walk, 0.13, SHADE)
		_paint_walk_line(marks.walk, 0.06, LINE)
		for cell: Vector2i in marks.walk.slice(1, -1):
			m_walk_painter.ring(top_center(cell), 0.065, 0.065, LINE)
		_paint_goal_corners(marks.walk[-1], 0.13, SHADE)
		_paint_goal_corners(marks.walk[-1], 0.06, LINE)
	m_walk_painter.finish()


## 높이가 다른 칸 사이는 경계에서 수직으로 꺾고, 도착 칸에는 들어가지 않고 경계에서 끝낸다.
func _paint_walk_line(walk: Array[Vector2i], width: float, color: Color) -> void:
	for index: int in range(1, walk.size()):
		var from: Vector2 = Vector2(walk[index - 1]) + Vector2(0.5, 0.5)
		var to: Vector2 = Vector2(walk[index]) + Vector2(0.5, 0.5)
		var edge: Vector2 = (from + to) / 2.0
		var from_top: float = _top(walk[index - 1])
		var to_top: float = _top(walk[index])
		m_walk_painter.strip(from, edge, from_top, width, color)
		if not is_equal_approx(from_top, to_top):
			var lower_side: Vector2 = to - from if to_top < from_top else from - to
			m_walk_painter.wall_strip(edge, lower_side, minf(from_top, to_top), maxf(from_top, to_top), width, color)
		if index < walk.size() - 1:
			m_walk_painter.strip(edge, to, to_top, width, color)


## 도착 칸 테두리 바깥의 네 모서리 선. 이 선만 커졌다 작아졌다 한다.
func _paint_goal_corners(cell: Vector2i, width: float, color: Color) -> void:
	const RADIUS: float = 0.2
	var reach: float = lerpf(0.56, 0.7, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 340.0)) - RADIUS
	for corner: int in 4:
		var offset: Vector2 = Vector2.ONE.rotated(corner * PI / 2.0) * reach
		m_walk_painter.corner_arc(top_center(cell) + Vector3(offset.x, 0.0, offset.y), corner, RADIUS, width, color)


func _paint_preview(preview: ActionPreview) -> void:
	_paint_area(preview.wet_cells, WET, 0.42)
	var touched: Array[Vector2i] = preview.touched.keys()
	_paint_area(touched, YELLOW, 0.5)
	for cell: Vector2i in touched:
		if preview.touched[cell] != Vector2i.ZERO:
			m_painter.arrow(cell, _top(cell), preview.touched[cell], Color("00aaff"))
	for cell: Vector2i in preview.new_cracks:
		m_painter.crack(cell, _top(cell), preview.new_cracks[cell], 0.05, Color(1.0, 0.84, 0.35, 0.5), 0.5)
	for unit_id: int in preview.stunned_ids:
		_paint_stun(top_center(state.units[unit_id].cell), 0.5, 0.5)


func _paint_area(cells: Array[Vector2i], color: Color, alpha: float, blink: float = 0.22) -> void:
	for cell: Vector2i in cells:
		m_painter.fill(cell, _top(cell), Color(color, alpha), blink)
		m_painter.border(cell, _top(cell), cells, 0.05, Color(color, 0.55), 0.45)
	_paint_hidden(cells, color)


func _paint_selection(cell: Vector2i) -> void:
	var area: Rect2 = Rect2(cell, Vector2.ONE).grow(-0.1)
	var corners: PackedVector2Array = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
	for index: int in 4:
		m_painter.strip(corners[index], corners[(index + 1) % 4], _top(cell), 0.055, Color.WHITE)


func _paint_threat(threat: ThreatMap) -> void:
	var live: Array[Vector2i] = []
	var blocked: Array[Vector2i] = []
	for cell: Vector2i in threat.dangers:
		(live if threat.dangers[cell].is_live else blocked).append(cell)
	for cell: Vector2i in live:
		m_painter.fill(cell, _top(cell), Color(RED, 0.4), 0.18)
		m_painter.border(cell, _top(cell), live, 0.075, Color(RED, 0.55), 0.45)
	for cell: Vector2i in blocked:
		m_painter.fill(cell, _top(cell), Color(PINK, 0.14))
		m_painter.border(cell, _top(cell), blocked, 0.05, Color(PINK, 0.85), 0.0, true)
	for cell: Vector2i in threat.dangers:
		if threat.dangers[cell].arrow != Vector2i.ZERO:
			m_painter.arrow(cell, _top(cell), threat.dangers[cell].arrow, RED if threat.dangers[cell].is_live else PINK)
	_paint_hidden(live, RED)
	_paint_hidden(blocked, PINK)


func _paint_hidden(cells: Array[Vector2i], color: Color, strength: float = 1.0) -> void:
	if not is_showing_hidden_marks:
		return
	for cell: Vector2i in cells:
		if not _blockers_of(top_center(cell)).is_empty():
			m_hidden_painter.fill(cell, _top(cell), Color(color, 0.6 * strength))
			m_hidden_painter.border(cell, _top(cell), [], 0.06, Color(color, 0.9 * strength))


## 마우스를 올린 블록이 뒤의 유닛이나 표시된 칸을 가리면 그 블록만 반투명하게 바꾼다.
func _update_see_through() -> void:
	var cell: Vector2i = BoardMarks.NO_CELL
	if is_seeing_through and not timeline and _is_hiding_something(marks.hover_cell):
		cell = marks.hover_cell
	if cell == m_see_through_cell:
		return
	if m_tiles.has(m_see_through_cell):
		m_tiles[m_see_through_cell].material_override = TILE_MATERIAL
	if m_tiles.has(cell):
		m_tiles[cell].material_override = m_see_through_material
	m_see_through_cell = cell


func _is_hiding_something(blocker: Vector2i) -> bool:
	if blocker == BoardMarks.NO_CELL:
		return false
	var points: Array[Vector3] = []
	var toward_camera: Vector3 = Basis(Vector3.UP, rig.rotation.y) * Vector3(0.0, 0.0, 0.3)
	for unit: BattleUnit in state.units:
		if not unit.is_dead:
			points.append(top_center(unit.cell) + toward_camera)  # 발끝만 가려져도 가린 것으로 본다
	var cells: Array[Vector2i] = marks.move_cells + marks.target_cells + marks.threat.dangers.keys()
	if marks.preview:
		cells.append_array(marks.preview.touched.keys() + marks.preview.wet_cells + marks.preview.moves.values())
	for cell: Vector2i in cells:
		points.append(top_center(cell))
	return points.any(func(point: Vector3) -> bool: return _blockers_of(point).has(blocker))


## 카메라에서 이 점을 볼 때 앞을 막는 칸들
func _blockers_of(point: Vector3) -> Array[Vector2i]:
	const STEP: float = 0.05
	var blockers: Array[Vector2i] = []
	var toward_camera: Vector3 = m_grid.global_basis.inverse() * rig.camera.global_basis.z
	var position_now: Vector3 = point
	while position_now.y < Balance.MAX_HEIGHT * LEVEL_HEIGHT:
		position_now += toward_camera * STEP
		var cell: Vector2i = Vector2i(floori(position_now.x), floori(position_now.z))
		if m_tiles.has(cell) and _top(cell) > position_now.y and not blockers.has(cell):
			blockers.append(cell)
	return blockers


func _paint_water() -> void:
	var wet_cells: Array[Vector2i] = timeline.wet_times.keys()
	for cell: Vector2i in wet_cells:
		var area: Rect2 = Rect2(cell, Vector2.ONE)
		if timeline.splash_time >= 0.0:
			var radius: float = (timeline.clock - timeline.splash_time) / Balance.TIME_RING
			var center: Vector2 = Vector2(timeline.splash_cell) + Vector2(0.5, 0.5)
			area = area.intersection(Rect2(center, Vector2.ZERO).grow(radius))
		else:
			var filled: float = minf(1.0, (timeline.clock - timeline.wet_times[cell]) / (Balance.TIME_WATER * 2.0))
			var direction: Vector2 = Vector2(timeline.wet_directions[cell])
			area.size = Vector2.ONE - direction.abs() * (1.0 - filled)
			area.position += (Vector2.ONE - area.size) * Vector2(direction.x < 0.0, direction.y < 0.0)
		if area.has_area():
			m_painter.water(cell, area, _top(cell), _top(cell) + 0.1, wet_cells.filter(func(other: Vector2i) -> bool: return _top(other) == _top(cell)))
	for cell: Vector2i in timeline.flash_times:
		var elapsed: float = (timeline.clock - timeline.flash_times[cell]) / Balance.TIME_BOLT
		if elapsed < 1.0:
			m_painter.fill(cell, _top(cell), Color(1.0, 1.0, 0.82, 0.85 * (1.0 - elapsed)))


func _paint_stuns() -> void:
	for unit: BattleUnit in state.units:
		if not unit.is_dead and not rig.is_flat and state.is_stunned(unit):
			_paint_stun(m_units[unit.id].position, 1.0, 0.0)


## 경직: 머리를 두른 노란 점선 고리
func _paint_stun(feet: Vector3, alpha: float, blink: float) -> void:
	m_painter.ring(feet + Vector3.UP * 0.78, 0.4, 0.07, Color(STUN, alpha), blink, true)


func _top(cell: Vector2i) -> float:
	return m_tiles[cell].position.y


static func _direction_to_nearest_foe(battle_state: BattleState, unit: BattleUnit) -> Vector2i:
	var foes: Array[BattleUnit] = battle_state.alive_units(not unit.is_player)
	if foes.is_empty():
		return Vector2i.ZERO
	foes.sort_custom(func(first: BattleUnit, second: BattleUnit) -> bool:
		return BattleState.distance(unit.cell, first.cell) < BattleState.distance(unit.cell, second.cell))
	return foes[0].cell - unit.cell
