class_name PipRow
extends Control
## 숫자 대신 칸 수로 세는 표시 (체력, 수위)

@export var pip_size: Vector2 = Vector2(7, 14)
@export var color: Color = Color("ffd54a")

var m_filled: int = 0
var m_total: int = 0


func set_counts(filled: int, total: int) -> void:
	m_filled = filled
	m_total = total
	custom_minimum_size = Vector2(total * (pip_size.x + 3.0) - 3.0, pip_size.y)
	queue_redraw()


func resize_pips(value: Vector2) -> void:
	pip_size = value
	set_counts(m_filled, m_total)


func _draw() -> void:
	for index: int in m_total:
		var origin: Vector2 = Vector2(index * (pip_size.x + 3.0), (size.y - pip_size.y) / 2.0)
		draw_rect(Rect2(origin, pip_size), color if index < m_filled else Color(1.0, 1.0, 1.0, 0.14))
