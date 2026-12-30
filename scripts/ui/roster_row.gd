class_name RosterRow
extends Button
## 아군 한 명: 초상화, 이번 턴에 남은 이동·무기, 체력. 고르면 오른쪽으로 넓어지며 무기 버튼이 나온다.

signal action_chosen(action_id: StringName)
## 무기 버튼. 빈 이름이면 아무 버튼에도 올라가 있지 않다.
signal action_hovered(action_id: StringName)

const BUTTON_SCENE: PackedScene = preload("res://scenes/action_button.tscn")
const WIDTH: float = 152.0
const PADDING: float = 8.0
const USED: Color = Color(1.0, 1.0, 1.0, 0.2)
const DONE: Color = Color(0.5, 0.5, 0.55)
const DEAD: Color = Color(0.22, 0.2, 0.22)


func setup(unit: BattleUnit) -> void:
	tooltip_text = unit.display_name
	%Weapon.texture = Icons.TEXTURES[WeaponRules.OF[unit.type][0]]
	%Stage.add_child(UnitView.create_portrait(unit.type))
	%Portrait.texture = %Stage.get_texture()
	for weapon: StringName in WeaponRules.OF[unit.type]:
		_add_weapon(weapon)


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
		button.setup(button.action_id, WeaponRules.can_use(state, unit), selection.mode == button.action_id)
	%Weapons.visible = is_open
	%Weapon.visible = not is_open
	custom_minimum_size.x = maxf(WIDTH, $Row.get_combined_minimum_size().x + PADDING)


func _add_weapon(action_id: StringName) -> void:
	var button: ActionButton = BUTTON_SCENE.instantiate()
	%Weapons.add_child(button)
	button.setup(action_id, false, false)
	button.pressed.connect(action_chosen.emit.bind(action_id))
	button.mouse_entered.connect(func() -> void: action_hovered.emit(&"" if button.disabled else action_id))
	button.mouse_exited.connect(action_hovered.emit.bind(&""))
