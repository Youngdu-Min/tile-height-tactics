class_name LegendSwatch
extends Control
## 범례 한 칸: 보드에 나오는 표시를 그대로 줄여 그린다.

var m_kind: String


func setup(kind: String) -> void:
	m_kind = kind


func _draw() -> void:
	var center: Vector2 = size / 2.0
	match m_kind:
		"circle", "triangle", "square":
			Glyphs.shape(self, StringName(m_kind), center - Vector2(9.0, 0.0), 7.0, UnitView.PLAYER_COLOR)
			Glyphs.shape(self, StringName(m_kind), center + Vector2(9.0, 0.0), 7.0, UnitView.ENEMY_COLOR)
		"diamond":
			Glyphs.shape(self, &"diamond", center, 7.0, UnitView.ENEMY_COLOR)
		"hp":
			for index: int in 4:
				draw_rect(Rect2(center + Vector2(index * 9.0 - 17.5, -5.0), Vector2(8.0, 10.0)), UnitView.ENEMY_COLOR if index < 2 else BoardOverlay.LOSS)
		"pips":
			draw_circle(center - Vector2(5.0, 0.0), 3.5, BoardOverlay.LOSS, true, -1.0, true)
			draw_circle(center + Vector2(5.0, 0.0), 3.5, BoardOverlay.LOSS, true, -1.0, true)
		"stun":
			Glyphs.dashed_ring(self, center, 9.0, 3.0, BoardView.STUN)
		"bind":
			Glyphs.bind(self, center, 11.0)
		"danger":
			_draw_tile(BoardView.RED, 0.3)
			draw_rect(_tile(), BoardView.RED, false, 2.5)
		"blocked":
			_draw_tile(BoardView.PINK, 0.15)
			var area: Rect2 = _tile()
			for side: Array in [[area.position, Vector2(area.end.x, area.position.y)], [Vector2(area.end.x, area.position.y), area.end], [area.end, Vector2(area.position.x, area.end.y)], [Vector2(area.position.x, area.end.y), area.position]]:
				draw_dashed_line(side[0], side[1], BoardView.PINK, 2.0, 4.0)
		"charge":
			_draw_tile(BoardView.RED, 0.3)
			Glyphs.arrow(self, center - Vector2(8.0, 0.0), center + Vector2(9.0, 0.0), 3.0, BoardView.RED)
		"move":
			_draw_tile(BoardView.GREEN, 0.5)
		"target":
			_draw_tile(BoardView.ORANGE, 0.55)
		"effect":
			_draw_tile(BoardView.YELLOW, 0.6)
		"water":
			_draw_tile(BoardView.WET, 0.6)
		"crack_low":
			_draw_tile(Color.TRANSPARENT, 0.0)
			Glyphs.crack(self, _tile(), 2)
		"crack_high":
			_draw_tile(Color.BLACK, 0.2)
			Glyphs.crack(self, _tile(), 4)


func _tile() -> Rect2:
	return Rect2(size / 2.0, Vector2.ZERO).grow(12.0)


func _draw_tile(tint: Color, alpha: float) -> void:
	draw_rect(_tile(), RuleDiagram.STONE)
	draw_rect(_tile(), Color(tint, alpha))
