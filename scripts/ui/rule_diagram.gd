class_name RuleDiagram
extends Control
## 높이 규칙 하나를 옆에서 본 그림. 첫 유닛에서 마지막 칸으로 화살표가 간다.

const LEVEL: float = 13.0
const FLOOR: float = 10.0
const COLUMN: float = 40.0
const GRASS: Color = Color(0.41, 0.58, 0.33)
const DIRT: Color = Color(0.72, 0.45, 0.34)
const OK: Color = Color("66ff66")

var m_heights: Array
var m_units: Array
var m_mark: String


func setup(rule: Dictionary) -> void:
	m_heights = rule.heights
	m_units = rule.units
	m_mark = rule.mark


func _draw() -> void:
	for column: int in m_heights.size():
		var top: float = _top(column)
		draw_rect(Rect2(_left() + column * COLUMN, top, COLUMN, size.y - top), DIRT.darkened(0.35))
		draw_rect(Rect2(_left() + column * COLUMN, top, COLUMN, 4.0), GRASS.lightened(0.15))
		for level: int in int(m_heights[column]):
			var line: float = size.y - FLOOR - level * LEVEL
			draw_line(Vector2(_left() + column * COLUMN, line), Vector2(_left() + (column + 1) * COLUMN, line), Color(0.0, 0.0, 0.0, 0.35), 1.0)
	for unit: Array in m_units:
		Glyphs.token(self, StringName(unit[0]), _stand(int(unit[1])), 10.0)
	_draw_mark()


func _draw_mark() -> void:
	var last: int = m_heights.size() - 1
	var from: Vector2 = _stand(0)
	var to: Vector2 = _stand(last)
	match m_mark:
		"ok":
			_draw_step(from, to, OK)
		"death":
			_draw_step(from, to, BoardOverlay.PUSH)
			Glyphs.cross(self, to, 9.0, Glyphs.DEATH)
		"hit":
			Glyphs.arrow(self, from + Vector2(-2.0, -17.0), to + Vector2(-2.0, -17.0), 2.5, BoardOverlay.PUSH)
			for index: int in 8:
				var ray: Vector2 = Vector2.from_angle(index * PI / 4.0 + PI / 8.0)
				draw_line((from + to) / 2.0 + ray * 4.0, (from + to) / 2.0 + ray * 10.0, BoardOverlay.LOSS, 2.0, true)
		"no":
			var stop: Vector2 = Vector2(_left() + last * COLUMN - (COLUMN if last == 2 and m_heights[1] > m_heights[0] else 0.0) - 4.0, from.y)
			draw_dashed_line(from + Vector2(12.0, 0.0), stop, BoardOverlay.BLOCKED, 2.5, 5.0)
			Glyphs.cross(self, stop, 7.0, Glyphs.DEATH)
		"arc":
			var points: PackedVector2Array = []
			for index: int in 13:
				var ratio: float = index / 12.0
				points.append((from + Vector2(6.0, -10.0)).lerp(to + Vector2(-2.0, -14.0), ratio) + Vector2.UP * 30.0 * 4.0 * ratio * (1.0 - ratio))
			draw_polyline(points, BoardView.RED, 2.5, true)
			Glyphs.arrow_head(self, points[-1] + Vector2(1.0, 3.0), (points[-1] - points[-2]).angle(), 10.0, BoardView.RED)
		"collapse":
			var hole: Rect2 = Rect2(_left() + COLUMN, _top(1) - LEVEL, COLUMN, LEVEL)
			for index: int in 4:
				var corners: Array[Vector2] = [hole.position, Vector2(hole.end.x, hole.position.y), hole.end, Vector2(hole.position.x, hole.end.y)]
				draw_dashed_line(corners[index], corners[(index + 1) % 4], BoardOverlay.NEW_HEIGHT, 1.5, 4.0)
			Glyphs.arrow(self, Vector2(hole.get_center().x, hole.position.y - 18.0), Vector2(hole.get_center().x, hole.end.y), 2.5, BoardOverlay.NEW_HEIGHT)
			for column: int in [0, 2]:
				Glyphs.crack(self, Rect2(_left() + column * COLUMN + 6.0, _top(column) + 5.0, 28.0, 28.0), 3)
		"drown":
			var surface: float = _top(1) - LEVEL
			draw_rect(Rect2(_left() + COLUMN, surface, COLUMN, LEVEL), Color(BoardView.WET, 0.6))
			draw_line(Vector2(_left() + COLUMN, surface), Vector2(_left() + COLUMN * 2.0, surface), Color("c7ebff"), 2.0)
			Glyphs.cross(self, _stand(1) + Vector2(10.0, -10.0), 7.0, Glyphs.DEATH)


## 옆으로 나간 뒤 위아래로 꺾인다.
func _draw_step(from: Vector2, to: Vector2, color: Color) -> void:
	var is_rising: bool = to.y < from.y
	var corner: Vector2 = Vector2(from.x, to.y) if is_rising else Vector2(to.x, from.y)
	var end: Vector2 = to - Vector2(12.0, 0.0) if is_rising else to - Vector2(0.0, 8.0)
	draw_line(from + (corner - from).normalized() * 11.0, corner, color, 2.5, true)
	Glyphs.arrow(self, corner, end if is_rising else to, 2.5, color)


func _left() -> float:
	return (size.x - m_heights.size() * COLUMN) / 2.0


func _top(column: int) -> float:
	return size.y - FLOOR - int(m_heights[column]) * LEVEL


## 칸 위에 선 유닛의 중심
func _stand(column: int) -> Vector2:
	return Vector2(_left() + (column + 0.5) * COLUMN, _top(column) - 11.0)
