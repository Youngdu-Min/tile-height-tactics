class_name ActionBar
extends Control
## 화면 아래: 왼쪽에 무기·결정·덱, 가운데에 손패, 오른쪽에 버림 더미와 턴 종료

signal action_chosen(action_id: StringName)
## 무기 버튼. 빈 이름이면 아무 버튼에도 올라가 있지 않다.
signal action_hovered(action_id: StringName)
signal animation_toggled
signal help_requested
signal turn_ended
signal panel_toggled

const BUTTON_SCENE: PackedScene = preload("res://scenes/action_button.tscn")
const CRYSTAL_FULL: Texture2D = preload("res://assets/icons/crystal_full.svg")
const CRYSTAL_EMPTY: Texture2D = preload("res://assets/icons/crystal_empty.svg")
const ANIMATION_ON: Texture2D = preload("res://assets/icons/ui_anim_on.svg")
const ANIMATION_OFF: Texture2D = preload("res://assets/icons/ui_anim_off.svg")

@onready var m_crystals: HBoxContainer = %Crystals
@onready var m_unit_actions: HBoxContainer = %UnitActions
@onready var hand: HandView = %Hand


func _ready() -> void:
	%Animation.pressed.connect(animation_toggled.emit)
	%Help.pressed.connect(help_requested.emit)
	%EndTurn.pressed.connect(turn_ended.emit)
	%Panel.pressed.connect(panel_toggled.emit)


func update_state(state: BattleState, selection: BoardMarks.Selection) -> void:
	_clear(m_crystals)
	for index: int in Balance.ENERGY_PER_TURN:
		var crystal: TextureRect = TextureRect.new()
		crystal.texture = CRYSTAL_FULL if index < state.energy else CRYSTAL_EMPTY
		crystal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crystal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crystal.custom_minimum_size = Vector2(26, 31)
		crystal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m_crystals.add_child(crystal)
	m_crystals.tooltip_text = "결정 %d/%d" % [state.energy, Balance.ENERGY_PER_TURN]
	_clear(m_unit_actions)
	if selection.unit_id >= 0:
		var unit: BattleUnit = state.units[selection.unit_id]
		for weapon: StringName in WeaponRules.OF[unit.type]:
			_add_weapon(weapon, WeaponRules.can_use(state, unit), selection.mode)
	m_unit_actions.visible = m_unit_actions.get_child_count() > 0
	hand.deck_point = %Deck.get_global_rect().get_center()
	hand.discard_point = %Discard.get_global_rect().get_center()
	hand.update_state(state, selection.mode)
	%DeckCount.text = str(state.deck.draw_pile.size())
	%DiscardCount.text = str(state.deck.discard_pile.size())
	%EndTurn.disabled = state.is_over()


func update_view(is_animated: bool, is_panel_open: bool) -> void:
	hand.is_animated = is_animated
	%Animation.icon = ANIMATION_ON if is_animated else ANIMATION_OFF
	%Animation.tooltip_text = "연출 %s (A)" % ("켜짐" if is_animated else "꺼짐")
	%Panel.text = "▶" if is_panel_open else "◀"


func _add_weapon(action_id: StringName, is_usable: bool, mode: StringName) -> void:
	var button: ActionButton = BUTTON_SCENE.instantiate()
	m_unit_actions.add_child(button)
	button.setup(action_id, is_usable, mode == action_id)
	button.pressed.connect(func() -> void: action_chosen.emit(action_id))
	if is_usable:
		button.mouse_entered.connect(func() -> void: action_hovered.emit(action_id))
		button.mouse_exited.connect(func() -> void: action_hovered.emit(&""))


func _clear(container: Container) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()
