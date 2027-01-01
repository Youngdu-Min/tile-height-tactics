class_name HeightArrow
extends Control
## 때릴 수 있는 높이를 나타내는 화살표 하나. 못 때리는 높이는 흐리다.

const LIT: Color = Color("ffd54a")
const UNLIT: Color = Color(1.0, 1.0, 1.0, 0.16)

## 화면에서 가리키는 방향(도)
@export var angle: float = 0.0

var m_is_lit: bool = false


func show_height(place: String, is_lit: bool) -> void:
	m_is_lit = is_lit
	tooltip_text = "%s: %s" % [place, "때림" if is_lit else "못 때림"]
	queue_redraw()


## 눈에 띄게 커졌다 작아지는 정도(0~1)
func glow(amount: float) -> void:
	pivot_offset = size / 2.0
	scale = Vector2.ONE * (1.0 + amount * 0.45)
	self_modulate = Color.WHITE * (1.0 + amount * 0.6)


func _draw() -> void:
	var reach: Vector2 = Vector2.from_angle(deg_to_rad(angle)) * size.x * 0.46
	var color: Color = LIT if m_is_lit else UNLIT
	var tip: Vector2 = size / 2.0 + reach
	draw_line(size / 2.0 - reach, tip - reach.normalized() * 9.0, color, 3.5, true)
	Glyphs.arrow_head(self, tip, reach.angle(), 11.0, color)
