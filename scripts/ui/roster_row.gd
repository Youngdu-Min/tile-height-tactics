class_name RosterRow
extends Button
## 아군 한 명: 초상화, 이름, 이번 턴에 남은 이동과 공격, 체력. 고르면 통째로 커지며 공격 아이콘이 체력 오른쪽의 무기 버튼이 된다.

signal action_chosen(action_id: StringName)
## 무기 버튼. 빈 이름이면 아무 버튼에도 올라가 있지 않다.
signal action_hovered(action_id: StringName)

const BUTTON_SCENE: PackedScene = preload("res://scenes/action_button.tscn")
const HEIGHT: float = 56.0
const OPEN_HEIGHT: float = 80.0
## 칸 가장자리와 내용 사이
const MARGIN: float = 4.0
## 초상화와 체력, 체력과 무기 버튼 사이, 펼친 칸의 오른쪽 여백
const GAP: float = 8.0
const ICON_SIZE: float = 18.0
## 접힌 칸에서 이동 아이콘과 공격 아이콘 사이
const ICON_GAP: float = 4.0
const BUTTON_SIZE: float = 48.0
const BUTTON_GAP: float = 6.0
const BUTTON_STYLES: Array[StringName] = [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]
const OPEN_TIME: float = 0.18
## 깜박임 한 번의 시간과 가장 밝을 때의 밝기
const BLINK_TIME: float = 1.4
const BLINK_LIGHT: float = 2.0
const USED: Color = Color(1.0, 1.0, 1.0, 0.2)
const DONE: Color = Color(0.5, 0.5, 0.55)
const DEAD: Color = Color(0.22, 0.2, 0.22)

var m_is_open: bool = false
## 펼친 정도(0~1)
var m_openness: float = 0.0
var m_tween: Tween
var m_blinking: Array[StringName] = []
var m_blink_time: float = 0.0
## 이 칸의 무기 버튼만 쓰는 스타일. 키는 테마의 원본이다.
var m_styles: Dictionary[StyleBoxFlat, StyleBoxFlat] = {}


func _process(delta: float) -> void:
	m_blink_time += delta
	_show_blink(0.5 - 0.5 * cos(m_blink_time / BLINK_TIME * TAU))


func setup(unit: BattleUnit) -> void:
	set_process(false)
	%Name.text = unit.display_name
	%Stage.add_child(UnitView.create_portrait(unit.type))
	%Portrait.texture = %Stage.get_texture()
	for weapon: StringName in WeaponRules.OF[unit.type]:
		_add_weapon(weapon)
	%Hp.set_counts(unit.hp, unit.max_hp)
	_resize(0.0)


func update_state(state: BattleState, unit: BattleUnit) -> void:
	var can_move: bool = Movement.can_move(state, unit)
	var can_attack: bool = WeaponRules.can_use(state, unit)
	disabled = unit.is_dead
	%Move.modulate = Color.WHITE if can_move else USED
	%Hp.set_counts(0 if unit.is_dead else unit.hp, unit.max_hp)
	%Portrait.modulate = DEAD if unit.is_dead else (Color.WHITE if can_move or can_attack else DONE)


## 펼침과 무기 버튼의 상태
func update_weapons(state: BattleState, unit: BattleUnit, selection: BoardMarks.Selection) -> void:
	var is_open: bool = unit.id == selection.unit_id and not unit.is_dead
	set_pressed_no_signal(is_open)
	for button: ActionButton in %Weapons.get_children():
		button.setup(button.action_id, WeaponRules.can_use(state, unit), is_open and selection.mode == button.action_id)
	if is_open != m_is_open:
		_animate(is_open)


## 같은 버튼이 이미 깜박이고 있으면 박자를 잇는다.
func blink_weapons(weapons: Array[StringName]) -> void:
	if weapons == m_blinking:
		return
	m_blinking = weapons
	m_blink_time = 0.0
	_show_blink(0.0)
	set_process(not weapons.is_empty())


func _show_blink(amount: float) -> void:
	var light: float = lerpf(1.0, BLINK_LIGHT, amount)
	for button: ActionButton in %Weapons.get_children():
		button.self_modulate = Color(light, light, light) if m_blinking.has(button.action_id) else Color.WHITE


## 펼친 칸의 몇 번째 무기 버튼을 누른다. 없거나 쓸 수 없는 버튼이면 아무 일도 하지 않는다.
func press_weapon(index: int) -> void:
	if not m_is_open or index >= %Weapons.get_child_count():
		return
	var button: ActionButton = %Weapons.get_child(index)
	if not button.disabled:
		action_chosen.emit(button.action_id)


func button_of(action_id: StringName) -> ActionButton:
	for button: ActionButton in %Weapons.get_children():
		if button.action_id == action_id:
			return button
	return null


## 도는 중에 다시 바뀌면 지금 크기에서 이어 간다. 접힌 칸은 버튼이 클릭을 받지 않아 누르면 유닛이 골라진다.
func _animate(is_open: bool) -> void:
	m_is_open = is_open
	if m_tween:
		m_tween.kill()
	for button: ActionButton in %Weapons.get_children():
		button.mouse_filter = Control.MOUSE_FILTER_STOP if is_open else Control.MOUSE_FILTER_IGNORE
	m_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	m_tween.tween_method(_resize, m_openness, 1.0 if is_open else 0.0, OPEN_TIME)


## 최소 크기가 바뀌면 목록(VBoxContainer)이 아래 칸들을 밀어 준다. scale 로 늘리면 흐려지므로 크기를 하나씩 바꾼다.
func _resize(openness: float) -> void:
	m_openness = openness
	var height: float = lerpf(HEIGHT, OPEN_HEIGHT, openness)
	%Portrait.custom_minimum_size = Vector2.ONE * (height - MARGIN * 2.0)
	%Name.add_theme_font_size_override(&"font_size", roundi(lerpf(13.0, 16.0, openness)))
	%Hp.resize_pips(Vector2(8.0, 9.0).lerp(Vector2(9.0, 12.0), openness))
	%Slot.custom_minimum_size.x = (ICON_SIZE + ICON_GAP) * (1.0 - openness)
	_resize_weapons(openness)
	_place_weapons(openness, height)
	custom_minimum_size = Vector2(%Weapons.position.x + %Weapons.size.x + lerpf(MARGIN, GAP, openness), height)


## 이름 줄 끝에서 체력 오른쪽으로 먼저 비켜난 뒤 칸의 세로 가운데로 내려온다. 곧장 가면 체력 칸을 덮는다.
func _place_weapons(openness: float, height: float) -> void:
	var title_height: float = %Title.get_combined_minimum_size().y
	var text_height: float = $Row/Column.get_combined_minimum_size().y
	var title_center: float = floorf((height - text_height) / 2.0) + title_height / 2.0
	var hp_end: float = MARGIN + %Portrait.custom_minimum_size.x + GAP + %Hp.custom_minimum_size.x
	var aside: float = clampf(openness * 2.0, 0.0, 1.0)
	var down: float = clampf(openness * 2.0 - 1.0, 0.0, 1.0)
	var center: float = lerpf(title_center, height / 2.0, down)
	%Weapons.size = %Weapons.get_combined_minimum_size()
	%Weapons.position = Vector2(lerpf(hp_end - ICON_SIZE, hp_end + GAP, aside), center - %Weapons.size.y / 2.0)


## 접힌 칸에서는 첫 버튼이 틀 없는 공격 아이콘이고, 나머지 버튼은 너비가 없다.
func _resize_weapons(openness: float) -> void:
	for source: StyleBoxFlat in m_styles:
		var style: StyleBoxFlat = m_styles[source]
		style.bg_color.a = source.bg_color.a * openness
		style.border_color.a = source.border_color.a * openness
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			style.set_content_margin(side, source.get_content_margin(side) * openness)
	%Weapons.add_theme_constant_override(&"separation", roundi(BUTTON_GAP * openness))
	var button_size: float = lerpf(ICON_SIZE, BUTTON_SIZE, openness)
	for button: ActionButton in %Weapons.get_children():
		var is_first: bool = button.get_index() == 0
		button.custom_minimum_size = Vector2(button_size if is_first else BUTTON_SIZE * openness, button_size)
		button.modulate.a = 1.0 if is_first else openness
		button.fade_key(openness)


func _add_weapon(action_id: StringName) -> void:
	var button: ActionButton = BUTTON_SCENE.instantiate()
	%Weapons.add_child(button)
	button.setup(action_id, false, false)
	button.show_key(str(%Weapons.get_child_count()))
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for style_name: StringName in BUTTON_STYLES:
		var source: StyleBoxFlat = button.get_theme_stylebox(style_name) as StyleBoxFlat
		if not m_styles.has(source):
			m_styles[source] = source.duplicate()
		button.add_theme_stylebox_override(style_name, m_styles[source])
	button.pressed.connect(action_chosen.emit.bind(action_id))
	button.mouse_entered.connect(func() -> void: action_hovered.emit(&"" if button.disabled else action_id))
	button.mouse_exited.connect(action_hovered.emit.bind(&""))
