class_name Glyphs
extends RefCounted
## 보드 위 표시와 도움말 그림이 함께 쓰는 2D 도형

const SHAPES: Dictionary[StringName, StringName] = {
	&"marksman": &"triangle", &"binder": &"circle", &"sapper": &"square",
	&"melee": &"circle", &"direct": &"triangle", &"arc": &"diamond", &"charge": &"square",
}
const BIND_ICON: Texture2D = preload("res://assets/icons/binder.svg")
const DEATH: Color = Color("ff4a3d")
const AIM: Color = Color("00e5ff")
const ELITE: Color = Color("ffd24a")


static func shape(canvas: CanvasItem, kind: StringName, center: Vector2, radius: float, color: Color) -> void:
	match kind:
		&"circle":
			canvas.draw_circle(center, radius, color, true, -1.0, true)
		&"square":
			canvas.draw_rect(Rect2(center, Vector2.ZERO).grow(radius * 0.88), color)
		&"triangle":
			canvas.draw_colored_polygon([center + Vector2(0.0, -radius * 1.1), center + Vector2(radius * 1.1, radius * 0.85), center + Vector2(-radius * 1.1, radius * 0.85)], color)
		&"diamond":
			canvas.draw_colored_polygon([center + Vector2(0.0, -radius * 1.25), center + Vector2(radius, 0.0), center + Vector2(0.0, radius * 1.25), center + Vector2(-radius, 0.0)], color)


## 비스듬히 본 칸의 윗면. half 는 마름모의 반너비와 반높이
static func diamond(center: Vector2, half: Vector2) -> PackedVector2Array:
	return [center - Vector2(half.x, 0.0), center - Vector2(0.0, half.y), center + Vector2(half.x, 0.0), center + Vector2(0.0, half.y)]


## 비스듬히 본 블록: 앞의 두 면과 윗면
static func block(canvas: CanvasItem, bottom: Vector2, top: Vector2, half: Vector2, color: Color, side_color: Color) -> void:
	var left: Vector2 = Vector2(-half.x, 0.0)
	var front: Vector2 = Vector2(0.0, half.y)
	canvas.draw_colored_polygon([top + left, top + front, bottom + front, bottom + left], side_color.darkened(0.45))
	canvas.draw_colored_polygon([top + front, top - left, bottom - left, bottom + front], side_color.darkened(0.3))
	canvas.draw_colored_polygon(diamond(top, half), color)


## 진영 색 원 위에 종류 도형
static func token(canvas: CanvasItem, type: StringName, center: Vector2, radius: float) -> void:
	var color: Color = UnitView.PLAYER_COLOR if BattleUnit.PLAYER_TYPES.has(type) else UnitView.ENEMY_COLOR
	canvas.draw_circle(center, radius, color.darkened(0.25), true, -1.0, true)
	canvas.draw_circle(center, radius, Color.BLACK, false, 1.5, true)
	shape(canvas, SHAPES[type], center, radius * 0.5, Color.WHITE)


## 정예 표시: 금색 왕관
static func elite(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	var points: PackedVector2Array = []
	for point: Vector2 in [Vector2(-1.0, 0.75), Vector2(-1.0, -0.6), Vector2(-0.45, 0.0), Vector2(0.0, -0.9), Vector2(0.45, 0.0), Vector2(1.0, -0.6), Vector2(1.0, 0.75)]:
		points.append(center + point * radius)
	canvas.draw_colored_polygon(points, ELITE)
	points.append(points[0])
	canvas.draw_polyline(points, Color.BLACK, 1.5, true)


static func arrow_head(canvas: CanvasItem, tip: Vector2, angle: float, size_px: float, color: Color) -> void:
	canvas.draw_colored_polygon([tip, tip - Vector2.from_angle(angle - 0.45) * size_px, tip - Vector2.from_angle(angle + 0.45) * size_px], color)


static func arrow(canvas: CanvasItem, from: Vector2, to: Vector2, width: float, color: Color) -> void:
	var head: float = width * 4.0
	canvas.draw_line(from, to - (to - from).normalized() * head * 0.7, color, width, true)
	arrow_head(canvas, to, (to - from).angle(), head, color)


static func cross(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var arm: Vector2 = Vector2.ONE * radius * 0.5
	canvas.draw_circle(center, radius, Color(0.08, 0.0, 0.0, 0.72), true, -1.0, true)
	canvas.draw_circle(center, radius, color, false, radius * 0.16, true)
	canvas.draw_line(center - arm, center + arm, color, radius * 0.25, true)
	canvas.draw_line(center + Vector2(arm.x, -arm.y), center + Vector2(-arm.x, arm.y), color, radius * 0.25, true)


static func dashed_ring(canvas: CanvasItem, center: Vector2, radius: float, width: float, color: Color) -> void:
	for index: int in 8:
		canvas.draw_arc(center, radius, TAU * index / 8.0, TAU * (index + 0.65) / 8.0, 6, color, width, true)


## 속박 배지: 청록 원 안의 사슬
static func bind(canvas: CanvasItem, center: Vector2, radius: float, alpha: float = 1.0) -> void:
	canvas.draw_circle(center, radius, Color(BoardView.BIND.darkened(0.72), alpha), true, -1.0, true)
	canvas.draw_circle(center, radius, Color(BoardView.BIND, alpha), false, 2.0, true)
	canvas.draw_texture_rect(BIND_ICON, Rect2(center, Vector2.ZERO).grow(radius * 0.8), false, Color(BoardView.BIND, alpha))


static func bolt(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	var points: PackedVector2Array = []
	for point: Vector2 in [Vector2(0.3, -1.0), Vector2(-0.6, 0.15), Vector2(-0.05, 0.15), Vector2(-0.3, 1.0), Vector2(0.6, -0.2), Vector2(0.05, -0.2)]:
		points.append(center + point * radius)
	canvas.draw_colored_polygon(points, Color("fff27a"))
	points.append(points[0])
	canvas.draw_polyline(points, Color.BLACK, 1.2, true)


## 단계가 오를수록 금이 많고 굵다.
static func crack(canvas: CanvasItem, area: Rect2, stage: int) -> void:
	var branch_count: int = [0, 2, 3, 5, 6][stage]
	for branch: int in branch_count:
		var angle: float = TAU * branch / branch_count + 0.5
		var middle: Vector2 = area.get_center() + Vector2.from_angle(angle) * area.size.x * 0.2
		var end: Vector2 = middle + Vector2.from_angle(angle + (0.6 if branch % 2 == 0 else -0.6)) * area.size.x * 0.22
		canvas.draw_polyline([area.get_center(), middle, end], Color(0.09, 0.05, 0.03, 0.9), area.size.x * (0.03 + 0.012 * stage), true)


## 머리와 몸통만 있는 말 모양. feet 는 발이 닿는 점이다.
static func pawn(canvas: CanvasItem, feet: Vector2, height: float, color: Color) -> void:
	var outline: Color = Color(0.0, 0.0, 0.0, 0.75)
	var head: Vector2 = feet - Vector2(0.0, height * 0.76)
	var body: PackedVector2Array = []
	for point: Vector2 in [Vector2(-0.3, -0.06), Vector2(-0.13, -0.62), Vector2(0.13, -0.62), Vector2(0.3, -0.06), Vector2(0.16, 0.02), Vector2(-0.16, 0.02)]:
		body.append(feet + point * height)
	var edge: PackedVector2Array = body.duplicate()
	edge.append(body[0])
	canvas.draw_polyline(edge, outline, 2.5, true)
	canvas.draw_circle(head, height * 0.24 + 1.25, outline, true, -1.0, true)
	canvas.draw_colored_polygon(body, color)
	canvas.draw_circle(head, height * 0.24, color, true, -1.0, true)
