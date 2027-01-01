class_name UndoButton
extends Button
## 방금 이동한 아군의 칸 바깥 오른쪽에 붙는 이동 취소 버튼. 칸이 펼쳐지거나 밀려나면 따라간다.

const GAP: float = 6.0

var m_row: Control


## row 가 없으면 숨는다.
func show_beside(row: Control) -> void:
	visible = row != null
	if row == m_row:
		return
	if is_instance_valid(m_row):
		m_row.item_rect_changed.disconnect(_follow)
	m_row = row
	if m_row:
		m_row.item_rect_changed.connect(_follow)
		_follow()


func _follow() -> void:
	var rect: Rect2 = m_row.get_global_rect()
	global_position = Vector2(rect.end.x + GAP, rect.get_center().y - size.y / 2.0)
