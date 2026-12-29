class_name TopBar
extends PanelContainer
## 상단 바: 남은 턴 · 유닛 수 · 홍수 수위 · 시점 · 스테이지

signal rotate_requested(direction: int)
signal numbers_toggled
signal flat_toggled
signal stage_list_requested
signal retry_requested

@onready var m_turns: PipRow = %Turns
@onready var m_players: PipRow = %Players
@onready var m_enemies: PipRow = %Enemies
@onready var m_flood: PipRow = %Flood
@onready var m_rotate_left: Button = %RotateLeft
@onready var m_rotate_right: Button = %RotateRight
@onready var m_numbers: Button = %Numbers
@onready var m_flat: Button = %Flat


func _ready() -> void:
	m_rotate_left.pressed.connect(func() -> void: rotate_requested.emit(-1))
	m_rotate_right.pressed.connect(func() -> void: rotate_requested.emit(1))
	m_numbers.pressed.connect(numbers_toggled.emit)
	m_flat.pressed.connect(flat_toggled.emit)
	%StageList.pressed.connect(stage_list_requested.emit)
	%Retry.pressed.connect(retry_requested.emit)


func update_state(state: BattleState, stage_name: String) -> void:
	%StageName.text = stage_name
	var turns_left: int = maxi(0, state.turn_limit - state.turn + 1)
	m_turns.set_counts(turns_left, state.turn_limit)
	m_turns.get_parent().get_parent().tooltip_text = "남은 턴 %d/%d" % [turns_left, state.turn_limit]
	var player_count: int = state.alive_units(true).size()
	var enemy_count: int = state.alive_units(false).size()
	m_players.set_counts(player_count, player_count)
	m_enemies.set_counts(enemy_count, enemy_count)
	m_players.get_parent().tooltip_text = "아군 %d · 적 %d" % [player_count, enemy_count]
	m_flood.get_parent().get_parent().visible = state.has_flood
	m_flood.get_parent().get_parent().tooltip_text = "수위 %d/%d" % [state.flood_level, Balance.FLOOD_MAX]
	m_flood.set_counts(state.flood_level, Balance.FLOOD_MAX)


func update_view(is_flat: bool, are_numbers_on: bool) -> void:
	m_flat.set_pressed_no_signal(is_flat)
	m_numbers.set_pressed_no_signal(are_numbers_on)
	for button: Button in [m_rotate_left, m_rotate_right, m_numbers]:
		button.disabled = is_flat
