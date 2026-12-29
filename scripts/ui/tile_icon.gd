class_name TileIcon
extends Control
## 타일 하나를 비스듬히 본 그림. 칸을 보일 때는 층수만큼 쌓고 한가운데에 높이를 적는다.

const HALF: Vector2 = Vector2(22.0, 11.0)
const LEVEL: float = 9.0
const NUMBER_SIZE: int = 22

var m_height: int
var m_crack: int
var m_water: int
var m_has_number: bool


func show_cell(state: BattleState, cell: Vector2i) -> void:
	m_height = state.height(cell)
	m_crack = Balance.crack_stage(state.tile_hp(cell))
	m_water = state.flood_level if state.is_flooded(cell) else 0
	m_has_number = true
	queue_redraw()


## 높이와 상관없이 종류만 나타내는 타일 한 장
func show_kind(is_water: bool) -> void:
	m_height = 0
	m_crack = 0
	m_water = 1 if is_water else 0
	m_has_number = false
	queue_redraw()


func _draw() -> void:
	var base: Vector2 = Vector2(size.x / 2.0, size.y - HALF.y - 1.0)
	var top: Vector2 = base + Vector2.UP * LEVEL * (m_height + 1)
	_draw_block(base, top, RuleDiagram.STONE)
	for level: int in range(1, m_height + 1):
		var line: Vector2 = base + Vector2.UP * LEVEL * level
		draw_polyline([line - Vector2(HALF.x, 0.0), line + Vector2(0.0, HALF.y), line + Vector2(HALF.x, 0.0)], Color(0.0, 0.0, 0.0, 0.4), 1.0, true)
	if m_crack > 0:
		draw_set_transform(top, 0.0, Vector2(1.0, HALF.y / HALF.x))
		Glyphs.crack(self, Rect2(Vector2.ZERO, Vector2.ZERO).grow(HALF.x * 0.8), m_crack)
		draw_set_transform(Vector2.ZERO)
	if m_water > 0:
		_draw_block(top, base + Vector2.UP * LEVEL * (m_water + 1), Color(BoardView.WET, 0.6))
	if m_has_number:
		_draw_number((base + top) / 2.0)


func _draw_number(center: Vector2) -> void:
	var font: Font = get_theme_default_font()
	var text: String = str(m_height)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE).x
	var origin: Vector2 = center + Vector2(-width / 2.0, (font.get_ascent(NUMBER_SIZE) - font.get_descent(NUMBER_SIZE)) / 2.0)
	draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE, 8, Color(0.05, 0.05, 0.07))
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE, Color.WHITE)


func _draw_block(bottom: Vector2, top: Vector2, color: Color) -> void:
	var left: Vector2 = Vector2(-HALF.x, 0.0)
	var front: Vector2 = Vector2(0.0, HALF.y)
	draw_colored_polygon([top + left, top + front, bottom + front, bottom + left], color.darkened(0.45))
	draw_colored_polygon([top + front, top - left, bottom - left, bottom + front], color.darkened(0.3))
	draw_colored_polygon([top + left, top - front, top - left, top + front], color)
