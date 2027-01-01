class_name RosterRow
extends Button
## 아군 한 명: 초상화, 이름, 이번 턴에 남은 이동과 공격, 체력. 고르면 통째로 커진다.

const HEIGHT: float = 56.0
const OPEN_HEIGHT: float = 80.0
## 칸 가장자리와 내용 사이. 커진 칸의 오른쪽은 GAP 만큼 띄운다.
const MARGIN: float = 4.0
## 초상화와 체력 사이
const GAP: float = 8.0
const OPEN_TIME: float = 0.18
const USED: Color = Color(1.0, 1.0, 1.0, 0.2)
const DONE: Color = Color(0.5, 0.5, 0.55)
const DEAD: Color = Color(0.22, 0.2, 0.22)

var m_is_open: bool = false
## 커진 정도(0~1)
var m_openness: float = 0.0
var m_tween: Tween


func setup(unit: BattleUnit) -> void:
	%Name.text = unit.display_name
	%Stage.add_child(UnitView.create_portrait(unit.type))
	%Portrait.texture = %Stage.get_texture()
	%Attack.texture = Icons.TEXTURES[WeaponRules.OF[unit.type][0]]
	%Hp.set_counts(unit.hp, unit.max_hp)
	_resize(0.0)


func update_state(state: BattleState, unit: BattleUnit) -> void:
	var can_move: bool = Movement.can_move(state, unit)
	var can_attack: bool = WeaponRules.can_use(state, unit)
	disabled = unit.is_dead
	%Move.modulate = Color.WHITE if can_move else USED
	%Attack.modulate = Color.WHITE if can_attack else USED
	%Hp.set_counts(0 if unit.is_dead else unit.hp, unit.max_hp)
	%Portrait.modulate = DEAD if unit.is_dead else (Color.WHITE if can_move or can_attack else DONE)


## 도는 중에 다시 바뀌면 지금 크기에서 이어 간다.
func set_open(is_open: bool) -> void:
	set_pressed_no_signal(is_open)
	if is_open == m_is_open:
		return
	m_is_open = is_open
	if m_tween:
		m_tween.kill()
	m_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	m_tween.tween_method(_resize, m_openness, 1.0 if is_open else 0.0, OPEN_TIME)


## 최소 크기가 바뀌면 목록(VBoxContainer)이 아래 칸들을 밀어 준다. scale 로 늘리면 흐려지므로 크기를 하나씩 바꾼다.
func _resize(openness: float) -> void:
	m_openness = openness
	var height: float = lerpf(HEIGHT, OPEN_HEIGHT, openness)
	%Portrait.custom_minimum_size = Vector2.ONE * (height - MARGIN * 2.0)
	%Name.add_theme_font_size_override(&"font_size", roundi(lerpf(13.0, 16.0, openness)))
	%Hp.resize_pips(Vector2(8.0, 9.0).lerp(Vector2(9.0, 12.0), openness))
	var hp_end: float = MARGIN + %Portrait.custom_minimum_size.x + GAP + %Hp.custom_minimum_size.x
	custom_minimum_size = Vector2(hp_end + lerpf(MARGIN, GAP, openness), height)
