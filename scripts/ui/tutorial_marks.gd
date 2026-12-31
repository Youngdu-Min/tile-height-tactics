class_name TutorialMarks
extends Control
## 연습의 화살표, 자판 그림, 칸 테두리, 튀어나오는 글자. 무엇을 보일지는 Tutorial 이 정한다.

const GOLD: Color = Color("ffd54a")
const INK: Color = Color(0.04, 0.04, 0.06)
const KEY_SIZE: float = 58.0

class PoppedText:
	extends RefCounted
	var text: String
	var point: Vector2
	var font_size: int
	var color: Color
	var duration: float
	var age: float = 0.0


var has_arrow: bool = false
## 화살표 끝이 가리키는 곳과 방향
var arrow_tip: Vector2
var arrow_angle: float = 0.0
## 깜빡이는 칸 테두리. 네 점이거나 비어 있다.
var outline: PackedVector2Array = []
var outline_color: Color = GOLD
var has_keys: bool = false
## Q와 E가 눌린 정도(0~1)
var key_presses: Vector2 = Vector2.ZERO
## 자판 그림의 가운데
var key_points: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]

var m_popups: Array[PoppedText] = []


func _process(delta: float) -> void:
	for popup: PoppedText in m_popups.duplicate():
		popup.age += delta
		if popup.age >= popup.duration:
			m_popups.erase(popup)
	queue_redraw()


func _draw() -> void:
	var wave: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 170.0)
	if not outline.is_empty():
		var closed: PackedVector2Array = outline.duplicate()
		closed.append(outline[0])
		draw_polyline(closed, Color(INK, 0.7), 8.0, true)
		draw_polyline(closed, Color(outline_color, 0.35 + 0.65 * wave), 4.5, true)
	if has_arrow:
		_draw_arrow(arrow_tip - Vector2.from_angle(arrow_angle) * 9.0 * wave)
	if has_keys:
		_draw_key("Q", key_points[0], key_presses.x, -1.0)
		_draw_key("E", key_points[1], key_presses.y, 1.0)
	for popup: PoppedText in m_popups:
		_draw_popup(popup)


func pop_up(text: String, point: Vector2, font_size: int, color: Color, duration: float) -> PoppedText:
	var popup: PoppedText = PoppedText.new()
	popup.text = text
	popup.point = point
	popup.font_size = font_size
	popup.color = color
	popup.duration = duration
	m_popups.append(popup)
	return popup


## 튀어나온 글자만 남기고 모두 지운다.
func clear_guides() -> void:
	has_arrow = false
	outline = []
	outline_color = GOLD
	has_keys = false
	key_presses = Vector2.ZERO


func clear() -> void:
	clear_guides()
	m_popups.clear()


func _draw_arrow(tip: Vector2) -> void:
	var points: PackedVector2Array = []
	for point: Vector2 in [Vector2(0, 0), Vector2(-20, -17), Vector2(-20, -7), Vector2(-42, -7), Vector2(-42, 7), Vector2(-20, 7), Vector2(-20, 17)]:
		points.append(tip + point.rotated(arrow_angle))
	draw_colored_polygon(points, GOLD)
	points.append(points[0])
	draw_polyline(points, INK, 2.5, true)


## 자판 하나와 그 위의 도는 방향. side 는 왼쪽 회전이 -1, 오른쪽 회전이 1이다.
func _draw_key(letter: String, center: Vector2, press: float, side: float) -> void:
	var sink: Vector2 = Vector2(0.0, 7.0 * press)
	var face: Rect2 = Rect2(center, Vector2.ZERO).grow(KEY_SIZE / 2.0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(9)
	style.bg_color = Color(0.42, 0.42, 0.47)
	draw_style_box(style, Rect2(face.position, face.size + Vector2(0.0, 9.0)))
	style.bg_color = Color(0.9, 0.9, 0.93).lerp(GOLD, press)
	style.border_color = INK
	style.set_border_width_all(2)
	draw_style_box(style, Rect2(face.position + sink, face.size))
	_draw_text(letter, center + sink, 32, INK, 0)
	var arc_center: Vector2 = center + Vector2(0.0, -34.0)
	var color: Color = Color.WHITE.lerp(GOLD, press)
	var points: PackedVector2Array = []
	for index: int in 17:
		var angle: float = lerpf(0.12, PI - 0.55, index / 16.0)
		# 왼쪽 회전은 오른쪽에서 왼쪽으로, 오른쪽 회전은 그 반대로 휜다.
		points.append(arc_center + Vector2(-side * cos(angle) * 26.0, -sin(angle) * 20.0))
	draw_polyline(points, INK, 9.0, true)
	draw_polyline(points, color, 5.0, true)
	var end: Vector2 = points[16]
	var heading: float = (end - points[14]).angle()
	Glyphs.arrow_head(self, end + Vector2.from_angle(heading) * 14.0, heading, 22.0, INK)
	Glyphs.arrow_head(self, end + Vector2.from_angle(heading) * 11.0, heading, 16.0, color)


## 커지며 튀어나와 제 크기로 돌아오고, 끝에서 흐려진다.
func _draw_popup(popup: PoppedText) -> void:
	var grow: float = clampf(popup.age / 0.28, 0.0, 1.0)
	var zoom: float = 1.0 + 0.7 * sin(grow * PI) if grow < 1.0 else 1.0
	var alpha: float = minf(1.0, popup.age / 0.08) * clampf((popup.duration - popup.age) / 0.25, 0.0, 1.0)
	draw_set_transform(popup.point, 0.0, Vector2.ONE * zoom)
	_draw_text(popup.text, Vector2.ZERO, popup.font_size, Color(popup.color, alpha), roundi(popup.font_size * 0.35))
	draw_set_transform(Vector2.ZERO)


func _draw_text(text: String, center: Vector2, font_size: int, color: Color, outline_size: int) -> void:
	var font: Font = get_theme_font(&"font", &"Heading")
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var origin: Vector2 = center + Vector2(-width / 2.0, (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0)
	if outline_size > 0:
		draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline_size, Color(INK, color.a))
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
