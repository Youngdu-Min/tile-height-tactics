class_name BattleScreen
extends Node
## 게임 전체의 흐름: 스테이지 진입, 선택과 입력, 행동 실행, 화면 갱신.

const TOP_MARGIN: float = 48.0
const BOTTOM_MARGIN: float = 92.0

var m_battle: Battle
var m_selection: BoardMarks.Selection = BoardMarks.Selection.new()
var m_unlocked_count: int = 1
var m_is_animated: bool = true
var m_is_showing_intents: bool = false
## 디버그 높이 편집. 0이면 꺼져 있다.
var m_debug_change: int = 0

@onready var m_board: BoardView = $Board
@onready var m_overlay: BoardOverlay = %Overlay
@onready var m_top_bar: TopBar = %TopBar
@onready var m_action_bar: ActionBar = %ActionBar
@onready var m_side_panel: SidePanel = %SidePanel
@onready var m_roster: UnitRoster = %Roster
@onready var m_enemy_card: EnemyCard = %EnemyCard
@onready var m_tile_info: TileInfo = %TileInfo
@onready var m_result: ResultPanel = %ResultPanel
@onready var m_intro: StageIntro = %StageIntro
@onready var m_stage_select: StageSelect = %StageSelect
@onready var m_help: HelpDialog = %HelpDialog


func _ready() -> void:
	m_overlay.board = m_board
	m_overlay.cell_hovered.connect(_on_cell_hovered)
	m_overlay.cell_clicked.connect(_on_cell_clicked)
	m_overlay.cancelled.connect(_cancel)
	m_board.playback_finished.connect(_refresh)
	m_top_bar.rotate_requested.connect(m_board.rig.rotate_view)
	m_top_bar.numbers_toggled.connect(_toggle_numbers)
	m_top_bar.flat_toggled.connect(_toggle_flat)
	m_top_bar.stage_list_requested.connect(_open_stage_select)
	m_top_bar.retry_requested.connect(_retry)
	m_roster.unit_chosen.connect(_on_roster_chosen)
	m_action_bar.action_chosen.connect(_on_action_chosen)
	m_action_bar.action_hovered.connect(_on_action_hovered)
	m_action_bar.animation_toggled.connect(_toggle_animation)
	m_action_bar.help_requested.connect(_open_help)
	m_action_bar.turn_ended.connect(_end_turn)
	m_action_bar.panel_toggled.connect(_toggle_panel)
	m_side_panel.intents_toggled.connect(_toggle_intents)
	m_side_panel.debug_height_changed.connect(_set_debug_change)
	m_result.next_requested.connect(func() -> void: _start_stage(m_battle.stage_index + 1))
	m_result.retry_requested.connect(_retry)
	m_result.stage_list_requested.connect(_open_stage_select)
	m_intro.started.connect(m_intro.hide)
	m_intro.stage_list_requested.connect(_open_stage_select)
	m_stage_select.stage_chosen.connect(_start_stage)
	m_stage_select.unlock_all_requested.connect(_unlock_all)
	m_board.rig.margin_top = TOP_MARGIN
	m_board.rig.margin_bottom = BOTTOM_MARGIN
	m_board.rig.fit()
	_start_stage(0)
	_open_stage_select()


func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not key or not key.pressed or key.echo:
		return
	if m_help.visible:
		if key.physical_keycode in [KEY_ESCAPE, KEY_SLASH]:
			m_help.hide()
			get_viewport().set_input_as_handled()
		return
	if m_intro.visible or m_stage_select.visible:
		return
	# 한글 입력 상태에서도 듣도록 자판의 위치로 읽는다.
	match key.physical_keycode:
		KEY_Q:
			m_board.rig.rotate_view(-1)
		KEY_E:
			m_board.rig.rotate_view(1)
		KEY_TAB:
			_toggle_numbers()
		KEY_SPACE:
			if m_board.timeline:
				m_board.skip()
			else:
				_toggle_flat()
		KEY_A:
			_toggle_animation()
		KEY_I:
			_toggle_intents()
		KEY_P:
			_toggle_panel()
		KEY_SLASH:
			_open_help()
		KEY_BACKSPACE:
			_end_turn()
		KEY_ESCAPE:
			_cancel()
		_:
			return
	get_viewport().set_input_as_handled()


# ---- 스테이지

func _start_stage(index: int) -> void:
	m_battle = Battle.new(index)
	m_selection = BoardMarks.Selection.new()
	m_debug_change = 0
	m_board.load_battle(m_battle.state)
	m_roster.load_units(m_battle.state)
	m_stage_select.hide()
	m_result.hide()
	_refresh()
	m_intro.open(m_battle.stage)


func _retry() -> void:
	_start_stage(m_battle.stage_index)


func _open_stage_select() -> void:
	m_intro.hide()
	m_stage_select.open(m_unlocked_count)


func _unlock_all() -> void:
	m_unlocked_count = StageCatalog.all().size()
	m_stage_select.open(m_unlocked_count)


func _open_help() -> void:
	m_help.open(m_battle.stage)


# ---- 화면 갱신

func _refresh() -> void:
	if m_board.timeline:  # 재생이 끝나면 다시 불린다
		return
	var state: BattleState = m_battle.state
	if m_selection.enemy_id >= 0 and state.units[m_selection.enemy_id].is_dead:
		m_selection.enemy_id = -1
	m_roster.update_state(state, m_selection.unit_id)
	m_enemy_card.show_enemy(state, m_selection.enemy_id)
	m_top_bar.update_state(state, m_battle.stage.name)
	m_top_bar.update_view(m_board.rig.is_flat, m_board.is_showing_numbers)
	m_action_bar.update_state(state, m_selection)
	m_action_bar.update_view(m_is_animated, m_side_panel.visible)
	m_side_panel.update_state(m_battle, m_selection.unit_id, m_is_showing_intents, m_debug_change)
	_refresh_board()
	if state.is_over() and not m_result.visible:
		if state.is_won:
			m_unlocked_count = maxi(m_unlocked_count, mini(m_battle.stage_index + 2, StageCatalog.all().size()))
		m_result.open(m_battle)


func _refresh_board() -> void:
	if not m_board.timeline:
		m_board.refresh(m_battle.state, BoardMarks.build(m_battle.state, m_selection))
	m_tile_info.show_cell(m_board.state, m_selection.hover)


## 규칙은 이미 실행됐다. before 는 실행 직전의 복제본이다.
func _show_result(before: BattleState) -> void:
	if m_is_animated and not m_battle.state.events.is_empty():
		m_action_bar.update_state(before, m_selection)
		m_board.play(before, m_battle.state.events)
	else:
		_refresh()


# ---- 입력

func _on_cell_hovered(cell: Vector2i) -> void:
	m_selection.hover = cell
	_refresh_board()


func _on_action_hovered(action_id: StringName) -> void:
	m_selection.hovered_action = action_id
	_refresh_board()


func _on_cell_clicked(cell: Vector2i) -> void:
	var state: BattleState = m_battle.state
	if m_board.timeline:  # 재생 중 클릭 = 건너뛰기
		m_board.skip()
	elif state.is_over():
		return
	elif m_debug_change != 0:
		_edit_height(cell)
	elif m_selection.mode != &"" and m_selection.mode != &"move":
		_pick_target(cell)
	else:
		_click_board(cell)


## 무기·카드의 대상을 고른다. 대상이 아닌 칸을 누르면 취소하고, 유닛이 있으면 그 유닛을 고른다.
func _pick_target(cell: Vector2i) -> void:
	var state: BattleState = m_battle.state
	var action: StringName = m_selection.mode
	if CardRules.ALL.has(action):
		if CardRules.can_use(state, action) and CardRules.targets(state, action, m_selection.picks).has(cell):
			m_selection.picks.append(cell)
			if m_selection.picks.size() >= CardRules.pick_count(state, action):
				_perform(-1, action, m_selection.picks)
			else:
				_refresh()
			return
	else:
		var unit: BattleUnit = state.units[m_selection.unit_id]
		if WeaponRules.can_use(state, unit) and WeaponRules.targets(state, unit, action).has(cell):
			_perform(unit.id, action, [cell])
			return
	var here: BattleUnit = state.unit_at(cell)
	if here:
		_select_unit(here.id)
		_refresh()
	else:
		_cancel()


## 아군 선택, 적 정보, 이동
func _click_board(cell: Vector2i) -> void:
	var state: BattleState = m_battle.state
	var here: BattleUnit = state.unit_at(cell)
	if here:
		_select_unit(here.id)
		_refresh()
		return
	if m_selection.unit_id >= 0:
		var unit: BattleUnit = state.units[m_selection.unit_id]
		if m_selection.mode == &"move" and Movement.can_move(state, unit):
			var steps: Dictionary[Vector2i, Movement.Step] = Movement.reach(state, unit, Balance.PLAYER_MOVE)
			if steps.has(cell) and steps[cell].cost > 0:
				var before: BattleState = state.copy()
				m_battle.move_unit(unit, steps[cell])
				_select_unit(unit.id)
				_show_result(before)
				return
	_select_unit(-1)
	_refresh()


func _on_roster_chosen(unit_id: int) -> void:
	if m_board.timeline:
		m_board.skip()
	elif not m_battle.state.is_over():
		_select_unit(unit_id)
	_refresh()


func _on_action_chosen(action_id: StringName) -> void:
	if m_board.timeline:
		m_board.skip()
		return
	m_selection.hovered_action = &""
	if m_selection.mode == action_id:
		_cancel()
		return
	m_selection.picks = []
	m_selection.mode = action_id
	if CardRules.ALL.has(action_id) and CardRules.pick_count(m_battle.state, action_id) == 0:
		_perform(-1, action_id, [])  # 고를 게 없으면 바로 실행한다
		return
	_refresh()


func _perform(unit_id: int, action_id: StringName, picks: Array[Vector2i]) -> void:
	var before: BattleState = m_battle.state.copy()
	Battle.perform(m_battle.state, unit_id, action_id, picks)
	_reset_mode()
	_show_result(before)


func _end_turn() -> void:
	if m_board.timeline:
		m_board.skip()
		return
	if m_battle.state.is_over():
		return
	_select_unit(-1)
	m_selection.hovered_action = &""
	var before: BattleState = m_battle.state.copy()
	m_battle.end_turn()
	_show_result(before)


## 적은 정보만 띄운다. -1이면 선택을 푼다.
func _select_unit(unit_id: int) -> void:
	var is_player: bool = unit_id >= 0 and m_battle.state.units[unit_id].is_player
	m_selection.unit_id = unit_id if is_player else -1
	m_selection.enemy_id = -1 if is_player else unit_id
	_reset_mode()


func _reset_mode() -> void:
	m_selection.mode = _default_mode()
	m_selection.picks = []


## 고른 아군은 이동, 이동을 마쳤으면 무기를 바로 잡는다.
func _default_mode() -> StringName:
	if m_selection.unit_id < 0:
		return &""
	var unit: BattleUnit = m_battle.state.units[m_selection.unit_id]
	if Movement.can_move(m_battle.state, unit):
		return &"move"
	return WeaponRules.OF[unit.type][0] if WeaponRules.can_use(m_battle.state, unit) else &""


## 잡은 무기·카드를 내려놓는다. 내려놓을 게 없으면 선택을 푼다.
func _cancel() -> void:
	if m_selection.mode == _default_mode():
		_select_unit(-1)
	else:
		_reset_mode()
	_refresh()


func _edit_height(cell: Vector2i) -> void:
	var state: BattleState = m_battle.state
	m_battle.is_debug_used = true
	state.is_debug_editing = true
	state.set_height(cell, state.height(cell) + m_debug_change)
	state.is_debug_editing = false
	state.drown_units()
	_refresh()


# ---- 보기 설정

func _toggle_numbers() -> void:
	if not m_board.rig.is_flat:
		m_board.is_showing_numbers = not m_board.is_showing_numbers
	m_top_bar.update_view(m_board.rig.is_flat, m_board.is_showing_numbers)


func _toggle_flat() -> void:
	m_board.rig.set_flat(not m_board.rig.is_flat)
	m_top_bar.update_view(m_board.rig.is_flat, m_board.is_showing_numbers)
	_refresh_board()


func _toggle_animation() -> void:
	m_is_animated = not m_is_animated
	if m_board.timeline:
		m_board.skip()
	else:
		_refresh()


func _toggle_intents() -> void:
	m_is_showing_intents = not m_is_showing_intents
	_refresh()


func _toggle_panel() -> void:
	m_side_panel.visible = not m_side_panel.visible
	m_board.rig.margin_right = m_side_panel.size.x if m_side_panel.visible else 0.0
	m_board.rig.fit()
	_refresh()


func _set_debug_change(change: int) -> void:
	m_debug_change = change
	_select_unit(-1)
	_refresh()
