class_name EnemyCard
extends PanelContainer
## 클릭한 적의 정보(오른쪽, 타일 정보 위): 초상화, 체력, 이동, 공격 버튼, 피해, 고른 공격의 범위·때릴 수 있는 높이

const ATTACK_ICONS: Dictionary[StringName, Texture2D] = {
	&"slash": preload("res://assets/icons/strike.svg"), &"shot": preload("res://assets/icons/marksman.svg"),
	&"lob": preload("res://assets/icons/attack_lob.svg"), &"rush": preload("res://assets/icons/attack_rush.svg"),
}

## 지금 초상화와 버튼을 만들어 둔 적의 종류와 피해
var m_type: StringName = &""
var m_damage: int = 0


## enemy_id 가 음수면 숨긴다.
func show_enemy(state: BattleState, enemy_id: int) -> void:
	visible = enemy_id >= 0
	if not visible:
		return
	var enemy: BattleUnit = state.units[enemy_id]
	if enemy.type != m_type or enemy.attack_damage() != m_damage:
		m_damage = enemy.attack_damage()
		_load_type(enemy.type)
	%Name.text = enemy.display_name
	%Name.modulate = Glyphs.ELITE if enemy.is_elite else Color.WHITE
	%Hp.set_counts(enemy.hp, enemy.max_hp)
	%Damage.text = str(m_damage)
	%Move.text = str(Balance.ENEMY_MOVE[enemy.type])
	%Status.visible = state.is_stunned(enemy) or state.is_bound(enemy)
	if state.is_stunned(enemy):
		%Status.text = "경직: 이동·공격 못 함"
		%Status.add_theme_color_override(&"font_color", BoardView.STUN)
	elif state.is_bound(enemy):
		%Status.text = "속박: 이동 못 함"
		%Status.add_theme_color_override(&"font_color", BoardView.BIND)
	reset_size()


## 높이 화살표를 눈에 띄게 한다(0~1). 연습에서 쓴다.
func glow_heights(amount: float) -> void:
	for arrow: HeightArrow in [%Up, %Level, %Down]:
		arrow.glow(amount)


func _load_type(type: StringName) -> void:
	m_type = type
	for child: Node in %Stage.get_children():
		if child is UnitView:
			%Stage.remove_child(child)
			child.queue_free()
	%Stage.add_child(UnitView.create_portrait(type))
	%Portrait.texture = %Stage.get_texture()
	for child: Node in %Attacks.get_children():
		%Attacks.remove_child(child)
		child.queue_free()
	var group: ButtonGroup = ButtonGroup.new()
	for attack: StringName in EnemyAttacks.OF[type]:
		_add_attack(attack, group)
	_show_attack(EnemyAttacks.OF[type][0])


func _add_attack(attack: StringName, group: ButtonGroup) -> void:
	var texts: Dictionary = HelpCatalog.section("enemies")[m_type]
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(48, 56)
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.button_group = group
	# 이미 고른 공격은 눌러도 반응하지 않는다. 꺼 두면(disabled) 노란 강조가 사라져서 클릭만 막는다.
	button.toggled.connect(func(is_on: bool) -> void: button.button_mask = 0 if is_on else MOUSE_BUTTON_MASK_LEFT)
	button.button_pressed = group.get_buttons().size() == 1
	button.text = EnemyAttacks.NAMES[attack]
	button.icon = ATTACK_ICONS[attack]
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_constant_override(&"icon_max_width", 24)
	button.add_theme_font_size_override(&"font_size", 12)
	button.tooltip_text = "%s: %s\n%s" % [EnemyAttacks.NAMES[attack], texts.note.format({"damage": m_damage}), texts.rule]
	button.pressed.connect(_show_attack.bind(attack))
	%Attacks.add_child(button)


func _show_attack(attack: StringName) -> void:
	%Diagram.setup_attack(m_type, attack)
	%Up.show_height("높은 칸", EnemyAttacks.can_hit_height(m_type, attack, 1))
	%Level.show_height("같은 높이", EnemyAttacks.can_hit_height(m_type, attack, 0))
	%Down.show_height("낮은 칸", EnemyAttacks.can_hit_height(m_type, attack, -1))
