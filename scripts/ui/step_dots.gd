class_name StepDots
extends Control
## 연습의 진행 점. 지난 단계는 채워지고 지금 단계는 노랗고 크다.

const GAP: float = 14.0

var m_count: int = 0
var m_current: int = 0


func set_step(current: int, count: int) -> void:
	m_current = current
	m_count = count
	custom_minimum_size = Vector2(GAP * count, GAP)
	queue_redraw()


func _draw() -> void:
	for index: int in m_count:
		var center: Vector2 = Vector2((index + 0.5) * GAP, size.y / 2.0)
		var radius: float = 5.0 if index == m_current else 3.5
		draw_circle(center, radius + 1.5, TutorialMarks.INK, true, -1.0, true)
		var color: Color = Color(0.45, 0.45, 0.5)
		if index == m_current:
			color = TutorialMarks.GOLD
		elif index < m_current:
			color = Color.WHITE
		draw_circle(center, radius, color, true, -1.0, true)
