class_name TileIcon
extends Control
## 타일 하나를 비스듬히 본 그림. 층수만큼 쌓이고 갈라짐과 물이 보인다.

const HALF: Vector2 = Vector2(22.0, 11.0)
const LEVEL: float = 9.0

var m_height: int
var m_crack: int
var m_water: int


func setup(state: BattleState, cell: Vector2i) -> void:
	m_height = state.height(cell)
	m_crack = Balance.crack_stage(state.tile_hp(cell))
	m_water = state.flood_level if state.is_flooded(cell) else 0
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


func _draw_block(bottom: Vector2, top: Vector2, color: Color) -> void:
	var left: Vector2 = Vector2(-HALF.x, 0.0)
	var front: Vector2 = Vector2(0.0, HALF.y)
	draw_colored_polygon([top + left, top + front, bottom + front, bottom + left], color.darkened(0.45))
	draw_colored_polygon([top + front, top - left, bottom - left, bottom + front], color.darkened(0.3))
	draw_colored_polygon([top + left, top - front, top - left, top + front], color)
