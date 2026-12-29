class_name TilePainter
extends MeshInstance3D
## 타일 윗면에 얹는 표시(범위·경고·갈라짐·물)를 메시 하나로 그린다. 먼저 그린 것이 아래에 깔린다.
## 좌표는 칸 단위 (x, 높이, y) 이고 blink 는 깜빡임으로 더해지는 알파다.

const LIFT: float = 0.012
const DASH: float = 0.12

var m_vertices: PackedVector3Array = []
var m_colors: PackedColorArray = []
var m_blinks: PackedVector2Array = []


func begin() -> void:
	m_vertices.clear()
	m_colors.clear()
	m_blinks.clear()


func finish() -> void:
	var array_mesh: ArrayMesh = mesh
	array_mesh.clear_surfaces()
	if m_vertices.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m_vertices
	arrays[Mesh.ARRAY_COLOR] = m_colors
	arrays[Mesh.ARRAY_TEX_UV] = m_blinks
	array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func quad(corners: PackedVector3Array, color: Color, blink: float = 0.0) -> void:
	for index: int in [0, 1, 2, 0, 2, 3]:
		m_vertices.append(corners[index])
		m_colors.append(color)
		m_blinks.append(Vector2(blink, 0.0))


func rect(area: Rect2, height: float, color: Color, blink: float = 0.0) -> void:
	var top: float = height + LIFT
	quad([Vector3(area.position.x, top, area.position.y), Vector3(area.end.x, top, area.position.y),
		Vector3(area.end.x, top, area.end.y), Vector3(area.position.x, top, area.end.y)], color, blink)


func fill(cell: Vector2i, height: float, color: Color, blink: float = 0.0) -> void:
	rect(Rect2(cell, Vector2.ONE), height, color, blink)


## 윗면에 눕힌 띠
func strip(from: Vector2, to: Vector2, height: float, width: float, color: Color, blink: float = 0.0) -> void:
	var side: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	var top: float = height + LIFT
	quad([Vector3(from.x + side.x, top, from.y + side.y), Vector3(to.x + side.x, top, to.y + side.y),
		Vector3(to.x - side.x, top, to.y - side.y), Vector3(from.x - side.x, top, from.y - side.y)], color, blink)


## 영역을 하나의 도형으로 보이게 바깥 테두리만 긋는다.
func border(cell: Vector2i, height: float, area: Array[Vector2i], width: float, color: Color, blink: float = 0.0, is_dashed: bool = false) -> void:
	for direction: Vector2i in BattleState.DIRECTIONS:
		if area.has(cell + direction):
			continue
		var middle: Vector2 = Vector2(cell) + Vector2(0.5, 0.5) + Vector2(direction) * (0.5 - width / 2.0)
		var from: Vector2 = middle - Vector2(direction).orthogonal() / 2.0
		var to: Vector2 = middle + Vector2(direction).orthogonal() / 2.0
		if is_dashed:
			dashes(from, to, height, width, color, blink)
		else:
			strip(from, to, height, width, color, blink)


func dashes(from: Vector2, to: Vector2, height: float, width: float, color: Color, blink: float = 0.0) -> void:
	var count: int = maxi(1, roundi(from.distance_to(to) / DASH / 2.0))
	for index: int in count:
		strip(from.lerp(to, (index + 0.2) / count), from.lerp(to, (index + 0.8) / count), height, width, color, blink)


func arrow(cell: Vector2i, height: float, direction: Vector2i, color: Color) -> void:
	var center: Vector2 = Vector2(cell) + Vector2(0.5, 0.5)
	var forward: Vector2 = Vector2(direction).normalized()
	var side: Vector2 = forward.orthogonal() * 0.17
	var neck: Vector2 = center + forward * 0.12
	strip(center - forward * 0.32, neck, height, 0.1, color)
	var top: float = height + LIFT
	var tip: Vector2 = center + forward * 0.36
	quad([Vector3(neck.x + side.x, top, neck.y + side.y), Vector3(tip.x, top, tip.y),
		Vector3(tip.x, top, tip.y), Vector3(neck.x - side.x, top, neck.y - side.y)], color)


## 두 칸의 경계를 따라 턱의 옆면에 세운 띠. direction 은 낮은 칸 쪽이다.
func wall_strip(edge: Vector2, direction: Vector2, bottom: float, top: float, width: float, color: Color) -> void:
	var base: Vector2 = edge + direction * LIFT
	var side: Vector2 = direction.orthogonal() * width * 0.5
	quad([Vector3(base.x + side.x, bottom + LIFT, base.y + side.y), Vector3(base.x + side.x, top + LIFT, base.y + side.y),
		Vector3(base.x - side.x, top + LIFT, base.y - side.y), Vector3(base.x - side.x, bottom + LIFT, base.y - side.y)], color)


## 윗면에 눕힌 4분의 1 호. quarter 는 0~3 이고 바깥쪽 모서리를 감싼다.
func corner_arc(center: Vector3, quarter: int, radius: float, width: float, color: Color) -> void:
	const SEGMENTS: int = 6
	var base: Vector3 = center + Vector3.UP * LIFT
	for index: int in SEGMENTS:
		var from: Vector2 = Vector2.from_angle((quarter + float(index) / SEGMENTS) * PI / 2.0)
		var to: Vector2 = Vector2.from_angle((quarter + float(index + 1) / SEGMENTS) * PI / 2.0)
		var outer: float = radius + width / 2.0
		var inner: float = radius - width / 2.0
		quad([base + Vector3(from.x, 0.0, from.y) * outer, base + Vector3(to.x, 0.0, to.y) * outer,
			base + Vector3(to.x, 0.0, to.y) * inner, base + Vector3(from.x, 0.0, from.y) * inner], color)


func ring(center: Vector3, radius: float, width: float, color: Color, blink: float = 0.0, is_dashed: bool = false) -> void:
	const SEGMENTS: int = 24
	for index: int in SEGMENTS:
		if is_dashed and index % 3 == 2:
			continue
		var from: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * index / SEGMENTS)
		var to: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (index + 1) / SEGMENTS)
		var base: Vector3 = center + Vector3.UP * LIFT
		quad([base + from * radius, base + to * radius, base + to * (radius - width), base + from * (radius - width)], color, blink)


## 남은 내구 = 갈라짐 그림. 단계가 오를수록 금이 많아지고, 4단계는 굵고 검다.
func crack(cell: Vector2i, height: float, stage: int, width: float, color: Color, blink: float = 0.0) -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash(Vector3i(cell.x, cell.y, stage))
	var branch_count: int = [0, 2, 3, 5, 6][stage]
	for branch: int in branch_count:
		var angle: float = TAU * branch / branch_count + random.randf() * 0.9
		var from: Vector2 = Vector2(0.5, 0.5) + Vector2.from_angle(angle) * 0.05
		for joint: int in 3:
			angle += random.randf_range(-0.45, 0.45)
			var to: Vector2 = _clamp_inside(from + Vector2.from_angle(angle) * (0.12 + 0.05 * joint))
			strip(Vector2(cell) + from, Vector2(cell) + to, height, width * (1.0 - joint * 0.25), color, blink)
			from = to
		if stage >= 3 and branch % 2 == 0:  # 많이 갈라진 단계는 잔금이 갈라져 나온다
			var end: Vector2 = _clamp_inside(from + Vector2.from_angle(random.randf() * TAU) * 0.12)
			strip(Vector2(cell) + from, Vector2(cell) + end, height, width * 0.5, color, blink)


## 한 칸 안에 차오른 물. area 는 지금까지 물이 닿은 부분이고, 물끼리 맞닿은 쪽(joined)에는 옆면과 물거품을 그리지 않는다.
func water(cell: Vector2i, area: Rect2, bottom: float, top: float, joined: Array[Vector2i]) -> void:
	const SIDE_COLOR: Color = Color(0.12, 0.39, 0.88, 0.55)
	const FOAM_COLOR: Color = Color(0.78, 0.92, 1.0, 0.9)
	rect(area, top, Color(0.24, 0.59, 1.0, 0.6))
	for direction: Vector2i in BattleState.DIRECTIONS:
		var middle: Vector2 = area.get_center() + area.size / 2.0 * Vector2(direction)
		var reach: float = (middle - Vector2(cell) - Vector2(0.5, 0.5)).dot(direction)
		if joined.has(cell + direction) and is_equal_approx(reach, 0.5):
			continue
		var side: Vector2 = Vector2(direction).orthogonal().abs() * area.size / 2.0
		var from: Vector2 = middle - side
		var to: Vector2 = middle + side
		quad([Vector3(from.x, top, from.y), Vector3(to.x, top, to.y), Vector3(to.x, bottom, to.y), Vector3(from.x, bottom, from.y)], SIDE_COLOR)
		strip(from, to, top + 0.002, 0.05, FOAM_COLOR)


func _clamp_inside(point: Vector2) -> Vector2:
	return point.clamp(Vector2(0.06, 0.06), Vector2(0.94, 0.94))
