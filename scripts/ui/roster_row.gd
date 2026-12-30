class_name RosterRow
extends Button
## 아군 한 명: 초상화, 이름, 이번 턴에 남은 이동, 체력, 무기. 고르면 통째로 커지며 무기 버튼이 나온다.

signal action_chosen(action_id: StringName)
## 무기 버튼. 빈 이름이면 아무 버튼에도 올라가 있지 않다.
signal action_hovered(action_id: StringName)

const BUTTON_SCENE: PackedScene = preload("res://scenes/action_button.tscn")
const HEIGHT: float = 56.0
const OPEN_HEIGHT: float = 80.0
const WIDTH: float = 171.0
const PADDING: float = 8.0
const OPEN_TIME: float = 0.18
const USED: Color = Color(1.0, 1.0, 1.0, 0.2)
const DONE: Color = Color(0.5, 0.5, 0.55)
const DEAD: Color = Color(0.22, 0.2, 0.22)

var m_is_open: bool = false
## 펼친 정도(0~1)
var m_openness: float = 0.0
var m_tween: Tween


func setup(unit: BattleUnit) -> void:
	%Name.text = unit.display_name
	%Weapon.texture = Icons.TEXTURES[WeaponRules.OF[unit.type][0]]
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
	%Weapon.modulate = Color.WHITE if can_attack else USED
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


## 도는 중에 다시 바뀌면 지금 크기에서 이어 간다. 접힐 때 무기 버튼은 다 접힌 뒤에 아이콘으로 바뀐다.
func _animate(is_open: bool) -> void:
	m_is_open = is_open
	if m_tween:
		m_tween.kill()
	if is_open:
		_show_buttons(true)
	for button: ActionButton in %Weapons.get_children():
		button.mouse_filter = Control.MOUSE_FILTER_STOP if is_open else Control.MOUSE_FILTER_IGNORE
	m_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	m_tween.tween_method(_resize, m_openness, 1.0 if is_open else 0.0, OPEN_TIME)
	if not is_open:
		m_tween.tween_callback(_show_buttons.bind(false))


func _show_buttons(is_shown: bool) -> void:
	%Weapons.visible = is_shown
	%Weapon.visible = not is_shown


## 최소 크기가 바뀌면 목록(VBoxContainer)이 아래 칸들을 밀어 준다. scale 로 늘리면 흐려지므로 크기를 하나씩 바꾼다.
func _resize(openness: float) -> void:
	m_openness = openness
	var height: float = lerpf(HEIGHT, OPEN_HEIGHT, openness)
	%Portrait.custom_minimum_size = Vector2.ONE * (height - PADDING)
	%Name.add_theme_font_size_override(&"font_size", roundi(lerpf(13.0, 16.0, openness)))
	%Hp.resize_pips(Vector2(7.0, 9.0).lerp(Vector2(9.0, 12.0), openness))
	custom_minimum_size = Vector2(lerpf(WIDTH, $Row.get_combined_minimum_size().x + PADDING, openness), height)


func _add_weapon(action_id: StringName) -> void:
	var button: ActionButton = BUTTON_SCENE.instantiate()
	%Weapons.add_child(button)
	button.setup(action_id, false, false)
	button.pressed.connect(action_chosen.emit.bind(action_id))
	button.mouse_entered.connect(func() -> void: action_hovered.emit(&"" if button.disabled else action_id))
	button.mouse_exited.connect(action_hovered.emit.bind(&""))
