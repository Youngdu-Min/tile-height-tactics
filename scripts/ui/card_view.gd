class_name CardView
extends Panel
## 손패의 카드 한 장: 비용, 그림, 이름, 효과, 주의. 글자가 번지지 않도록 확대하지 않고 크기에 맞춰 다시 배치한다.

const SIZE: Vector2 = Vector2(140.0, 172.0)
const FONT_SIZE: float = 12.0
const TITLE_FONT_SIZE: float = 14.0
const FILL: Color = Color(0.16, 0.16, 0.19)
const FILL_IDLE: Color = Color(0.12, 0.12, 0.14)
const EDGE_IDLE: Color = Color(0.4, 0.4, 0.45)
const GLOW: Color = Color("6fc0ff")
const GLOW_HELD: Color = Color("ffd54a")
const LACKING: Color = Color("ff6b6b")
const COST_LACKING: Color = Color(0.35, 0.35, 0.42)

var card_id: StringName
var is_usable: bool = false
## 카드 아래쪽 가운데가 놓일 자리
var anchor: Vector2
## 덱에서 나오기까지 남은 시간
var delay: float = 0.0

var m_zoom: float = 0.0
var m_style: StyleBoxFlat = StyleBoxFlat.new()


func setup(id: StringName) -> void:
	card_id = id
	var texts: Dictionary = HelpCatalog.action(id)
	%Icon.texture = Icons.TEXTURES[id]
	%Title.text = Icons.name_of(id)
	%Diagram.setup(id, texts)
	var note: String = "\n[color=#ffd54a]%s[/color]" % _keep_words(texts.note) if texts.note else ""
	%Text.text = "[center]%s%s[/center]" % [_keep_words(texts.what), note]
	%Value.text = str(Balance.CARD_COST[id])
	m_style.set_corner_radius_all(8)
	m_style.set_border_width_all(2)
	add_theme_stylebox_override(&"panel", m_style)
	set_zoom(1.0)


func update_state(can_use: bool, is_lacking: bool, is_held: bool) -> void:
	is_usable = can_use
	%Value.add_theme_color_override(&"font_color", LACKING if is_lacking else Color.WHITE)
	%Cost.self_modulate = COST_LACKING if is_lacking else Color.WHITE
	var glow: Color = GLOW_HELD if is_held else GLOW
	m_style.bg_color = FILL if can_use else FILL_IDLE
	m_style.border_color = glow if can_use else EDGE_IDLE
	m_style.shadow_color = Color(glow, 0.45) if can_use else Color(0.0, 0.0, 0.0, 0.5)
	m_style.shadow_size = 7 if can_use else 3


func set_zoom(zoom: float) -> void:
	if zoom == m_zoom:
		return
	m_zoom = zoom
	size = SIZE * zoom
	pivot_offset = Vector2(size.x / 2.0, size.y)
	_place(%Cost, Rect2(-9.0, -8.0, 30.0, 30.0))
	_place(%Diagram, Rect2(8.0, 8.0, 124.0, 78.0))
	_place(%Title, Rect2(0.0, 87.0, SIZE.x, 21.0))
	# 이름은 카드 가운데, 아이콘은 이름 바로 왼쪽
	var title_width: float = %Title.get_theme_font(&"font").get_string_size(%Title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(TITLE_FONT_SIZE)).x
	_place(%Icon, Rect2((SIZE.x - title_width) / 2.0 - 21.0, 89.0, 17.0, 17.0))
	_place(%Text, Rect2(5.0, 110.0, 130.0, 58.0))
	%Title.add_theme_font_size_override(&"font_size", roundi(TITLE_FONT_SIZE * zoom))
	%Value.add_theme_font_size_override(&"font_size", roundi(16.0 * zoom))
	%Text.add_theme_font_size_override(&"normal_font_size", roundi(FONT_SIZE * zoom))


func pulse_cost(delay: float) -> void:
	Pulse.play(%Cost, 1.5, 2, delay)


## anchor 와 기울기를 목표로 weight 만큼 옮긴다. 1이면 바로 옮긴다.
func approach(target: Vector2, angle: float, size_scale: float, weight: float) -> void:
	anchor = anchor.lerp(target, weight)
	rotation = lerp_angle(rotation, angle, weight)
	scale = scale.lerp(Vector2.ONE * size_scale, weight)
	position = anchor - pivot_offset


## 한글 낱말 가운데에서 줄이 바뀌지 않도록 글자 사이를 붙임 문자로 잇는다.
func _keep_words(text: String) -> String:
	return RegEx.create_from_string("([가-힣])(?=[가-힣])").sub(text, "$1\u2060", true)


func _place(node: Control, area: Rect2) -> void:
	node.position = area.position * m_zoom
	node.size = area.size * m_zoom
