class_name DurabilityBar
extends Control
## 타일 내구. 테두리 안을 세로선으로 나눈 막대이고, 남은 만큼 칸이 찬다.

const CELL: Vector2 = Vector2(26.0, 18.0)
const FILL: Color = Color("ffd54a")
const EMPTY: Color = Color(1.0, 1.0, 1.0, 0.08)
const BORDER: Color = Color(0.85, 0.87, 0.92)

var m_filled: int = 0
var m_total: int = 0


func set_counts(filled: int, total: int) -> void:
	m_filled = filled
	m_total = total
	custom_minimum_size = Vector2(total * CELL.x, CELL.y) + Vector2(2.0, 2.0)
	queue_redraw()


func _draw() -> void:
	var area: Rect2 = Rect2(Vector2(1.0, (size.y - CELL.y) / 2.0), Vector2(m_total * CELL.x, CELL.y))
	for index: int in m_total:
		var origin: Vector2 = area.position + Vector2(index * CELL.x, 0.0)
		draw_rect(Rect2(origin, CELL), FILL if index < m_filled else EMPTY)
	for index: int in range(1, m_total):
		var line_x: float = area.position.x + index * CELL.x
		draw_line(Vector2(line_x, area.position.y), Vector2(line_x, area.end.y), Color(0.05, 0.05, 0.07) if index < m_filled else BORDER, 2.0)
	draw_rect(area, BORDER, false, 2.0)
