class_name BattleScreen
extends Node
## 게임 전체의 흐름: 스테이지 진입, 선택과 입력, 행동 실행, 화면 갱신.

const TOP_MARGIN: float = 8.0
const BOTTOM_MARGIN: float = 196.0
## 왼쪽 아군 목록에서 커진 칸의 오른쪽 끝
const ROSTER_WIDTH: float = 200.0
const PILE_STAGE_INDEX: int = 2

var m_battle: Battle
var m_selection: BoardMarks.Selection = BoardMarks.Selection.new()
var m_unlocked_count: int = 1
var m_is_animated: bool = true
var m_is_showing_intents: bool = false
## 디버그 높이 편집. 0이면 꺼져 있다.
var m_debug_change: int = 0
## 처음으로 뽑을 카드가 남는 스테이지에서 더미를 까닥였는가. 게임을 켠 뒤 한 번씩만 한다.
var m_is_deck_nudged: bool = false
var m_is_discard_nudged: bool = false

@onready var m_board: BoardView = $Board
@onready var m_overlay: BoardOverlay = %Overlay
@onready var m_action_bar: ActionBar = %ActionBar
@onready var m_side_panel: SidePanel = %SidePanel
@onready var m_roster: UnitRoster = %Roster
@onready var m_unit_actions: UnitActions = %UnitActions
@onready var m_aims: AimsPanel = %AimsPanel
@onready var m_turn_panel: TurnPanel = %TurnPanel
@onready var m_enemy_card: EnemyCard = %EnemyCard
@onready var m_tile_info: TileInfo = %TileInfo
@onready var m_result: ResultPanel = %ResultPanel
@onready var m_intro: StageIntro = %StageIntro
@onready var m_stage_select: StageSelect = %StageSelect
@onready var m_help: HelpDialog = %HelpDialog
@onready var m_menu: BattleMenu = %BattleMenu
@onready var m_deck_dialog: DeckDialog = %DeckDialog
@onready var m_tutorial: Tutorial = %Tutorial


func _ready() -> void:
	m_overlay.board = m_board
	m_overlay.cell_hovered.connect(_on_cell_hovered)
	m_overlay.cell_clicked.connect(_on_cell_clicked)
	m_overlay.cancelled.connect(_cancel)
	m_board.playback_finished.connect(_refresh)
	m_menu.numbers_toggled.connect(_toggle_numbers)
	m_menu.flat_toggled.connect(_toggle_flat)
	m_menu.animation_toggled.connect(_toggle_animation)
	m_menu.panel_toggled.connect(_toggle_panel)
	m_menu.stage_list_requested.connect(_open_stage_select)
	m_menu.retry_requested.connect(_retry)
	m_roster.unit_chosen.connect(_on_roster_chosen)
	m_unit_actions.setup(m_board, m_action_bar.hand, [m_roster, m_aims, %TurnPanel/Buttons, %TurnPanel/Clock, m_tile_info, m_side_panel, %Tutorial/Guide])
	m_unit_actions.action_chosen.connect(_on_action_chosen)
	m_unit_actions.action_hovered.connect(_on_action_hovered)
	m_unit_actions.cancelled.connect(_cancel)
	m_action_bar.hand.card_grabbed.connect(_on_card_grabbed)
	m_action_bar.hand.card_hovered.connect(_on_action_hovered)
	m_action_bar.hand.card_dragged.connect(m_overlay.point_at)
	m_action_bar.hand.card_dropped.connect(_on_card_dropped)
	m_action_bar.hand.cancelled.connect(_cancel)
	m_action_bar.deck_requested.connect(_open_deck)
	m_action_bar.discard_requested.connect(_open_discards)
	m_action_bar.turn_ended.connect(_end_turn)
	m_turn_panel.rotate_requested.connect(m_board.rig.rotate_view)
	m_turn_panel.help_requested.connect(_open_help)
	m_turn_panel.menu_requested.connect(_open_menu)
	m_side_panel.intents_toggled.connect(_toggle_intents)
	m_side_panel.debug_height_changed.connect(_set_debug_change)
	m_side_panel.save_requested.connect(_save_heights)
	m_result.next_requested.connect(func() -> void: _start_stage(m_battle.stage_index + 1))
	m_result.retry_requested.connect(_retry)
	m_result.stage_list_requested.connect(_open_stage_select)
	m_intro.started.connect(_on_intro_started)
	m_intro.stage_list_requested.connect(_open_stage_select)
	m_stage_select.stage_chosen.connect(_start_stage)
	m_stage_select.unlock_all_requested.connect(_unlock_all)
	m_tutorial.setup(m_board, m_action_bar, m_turn_panel, m_unit_actions)
	m_tutorial.step_started.connect(_on_tutorial_step_started)
	m_tutorial.skipped.connect(_open_stage_select)
	m_tutorial.next_requested.connect(_start_stage.bind(0))
	m_tutorial.stage_list_requested.connect(_open_stage_select)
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
	for dialog: Control in [m_deck_dialog, m_menu]:
		if dialog.visible:
			if key.physical_keycode == KEY_ESCAPE:
				dialog.hide()
				get_viewport().set_input_as_handled()
			return
	if m_intro.visible or m_stage_select.visible:
		return
	if m_tutorial.is_active and key.physical_keycode in [KEY_TAB, KEY_A, KEY_I, KEY_P]:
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
			elif m_tutorial.is_active:
				m_tutorial.skip_effect()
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
			_open_menu()
		_:
			return
	get_viewport().set_input_as_handled()


# ---- 스테이지

func _start_stage(index: int) -> void:
	m_tutorial.stop()
	var is_tutorial: bool = index == StageCatalog.TUTORIAL_INDEX
	m_battle = Battle.new(index, StageCatalog.tutorial() if is_tutorial else {})
	m_selection = BoardMarks.Selection.new()
	m_debug_change = 0
	m_board.load_battle(m_battle.state)
	m_action_bar.hand.clear()
	m_roster.load_units(m_battle.state)
	m_stage_select.hide()
	m_result.hide()
	m_menu.hide()
	m_aims.visible = not is_tutorial
	if is_tutorial:
		m_intro.hide()
		if m_side_panel.visible:
			_toggle_panel()
		if m_board.rig.is_flat:
			_toggle_flat()
		m_tutorial.start(m_battle)
		return
	m_intro.open(m_battle.stage)
	_refresh()


func _retry() -> void:
	_start_stage(m_battle.stage_index)


func _open_stage_select() -> void:
	m_tutorial.stop()
	if m_board.timeline:  # 연습은 재생 중에도 건너뛸 수 있다
		m_board.skip()
	m_intro.hide()
	m_menu.hide()
	m_stage_select.open(m_unlocked_count)


func _on_intro_started() -> void:
	m_intro.hide()
	_nudge_piles()


## 연습은 단계마다 선택을 풀고 시작한다.
func _on_tutorial_step_started(keeps_selection: bool) -> void:
	if not keeps_selection:
		_select_unit(-1)
		m_selection.hovered_action = &""
	_refresh()


func _unlock_all() -> void:
	m_unlocked_count = StageCatalog.all().size()
	m_stage_select.open(m_unlocked_count)


func _open_help() -> void:
	m_help.open(m_battle.stage)


func _open_menu() -> void:
	if not m_board.timeline and not m_result.visible:
		m_menu.open(m_battle.stage.name)


func _open_deck() -> void:
	if not m_board.timeline and not m_tutorial.is_active:
		m_deck_dialog.open(m_battle.state.deck)


func _open_discards() -> void:
	if not m_board.timeline and not m_tutorial.is_active:
		m_deck_dialog.open_discards(m_battle.state.deck)


# ---- 화면 갱신

func _refresh() -> void:
	if m_board.timeline:  # 재생이 끝나면 다시 불린다
		return
	var state: BattleState = m_battle.state
	if m_selection.enemy_id >= 0 and state.units[m_selection.enemy_id].is_dead:
		m_selection.enemy_id = -1
	m_roster.update_state(state, m_selection)
	_update_unit_actions()
	m_aims.update_state(m_battle)
	m_turn_panel.update_state(state)
	m_enemy_card.show_enemy(state, m_selection.enemy_id)
	if not m_tutorial.is_holding_hand():
		m_action_bar.update_state(state, m_selection)
	_update_view_buttons()
	m_side_panel.update_state(m_battle, m_selection.unit_id, m_is_showing_intents, m_debug_change)
	_refresh_board()
	if m_battle.is_tutorial():
		m_tutorial.update_state(m_battle, m_selection)
	elif state.is_over() and not m_result.visible:
		if state.is_won:
			m_unlocked_count = maxi(m_unlocked_count, mini(m_battle.stage_index + 2, StageCatalog.all().size()))
		m_result.open(m_battle)
		m_board.sounds.play_sound(&"win" if state.is_won else &"lose")
	_nudge_piles()


## 덱이 손패보다 커지는 첫 스테이지에서 눌러 볼 수 있는 더미를 알려 준다.
func _nudge_piles() -> void:
	if m_battle.stage_index != PILE_STAGE_INDEX or m_intro.visible or m_battle.state.is_over():
		return
	if not m_is_deck_nudged and m_battle.state.turn == 1:
		m_is_deck_nudged = true
		m_action_bar.nudge_deck(0.8)
	elif not m_is_discard_nudged and m_battle.state.turn == 2:
		m_is_discard_nudged = true
		m_action_bar.nudge_discard(0.8)


## 카드를 잡았거나 더 공격할 수 없으면 숨긴다. 재생 중에는 _show_result 가 숨긴다.
func _update_unit_actions() -> void:
	var unit: BattleUnit = m_battle.state.units[m_selection.unit_id] if m_selection.unit_id >= 0 else null
	var usable: Array[StringName] = []
	if unit and WeaponRules.can_use(m_battle.state, unit) and not CardRules.ALL.has(m_selection.mode):
		for weapon: StringName in WeaponRules.OF[unit.type]:
			if m_tutorial.allows_weapon(weapon):
				usable.append(weapon)
	m_unit_actions.show_unit(unit, m_selection.mode, usable)


func _refresh_board() -> void:
	if not m_board.timeline:
		m_board.refresh(m_battle.state, BoardMarks.build(m_battle.state, m_selection))
	var preview: ActionPreview = m_board.marks.preview if m_board.marks else null
	m_action_bar.hand.is_on_target = preview and preview.result
	m_tile_info.show_cell(m_board.state, m_selection.hover)


## 규칙은 이미 실행됐다. before 는 실행 직전의 복제본이다.
func _show_result(before: BattleState, is_turn_end: bool = false) -> void:
	if _is_playing_events() and not m_battle.state.events.is_empty():
		m_roster.update_selection(m_battle.state, m_selection)
		m_unit_actions.hide()
		if not is_turn_end:  # 새 손패는 적의 차례가 끝난 뒤에 뽑아 보인다
			m_action_bar.update_state(m_battle.state, m_selection)
		m_board.play(before, m_battle.state.events)
	else:
		_refresh()


## 연습은 연출로 가르치므로 연출을 꺼 두었어도 보여 준다.
func _is_playing_events() -> bool:
	return m_is_animated or m_tutorial.is_active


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
	elif not m_tutorial.allows_cell(cell):
		m_tutorial.skip_effect()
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
		if CardRules.pick_count(state, action) == 0:  # 고를 칸이 없으면 보드 어디를 눌러도 쓴다
			_perform(-1, action, [])
			return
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
		_click_unit(here)
	else:
		_cancel()


## 아군 선택, 적 정보, 이동
func _click_board(cell: Vector2i) -> void:
	var state: BattleState = m_battle.state
	var here: BattleUnit = state.unit_at(cell)
	if here:
		_click_unit(here)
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


## 고른 아군을 다시 누르면 다음 행동을 잡는다.
func _click_unit(unit: BattleUnit) -> void:
	var next: StringName = _next_mode()
	if unit.id != m_selection.unit_id or CardRules.ALL.has(m_selection.mode):
		_select_unit(unit.id)
	elif next != &"":
		m_selection.mode = next
	m_board.sounds.play_sound(&"select")
	_refresh()


func _on_roster_chosen(unit_id: int) -> void:
	if m_board.timeline:
		m_board.skip()
	elif not m_battle.state.is_over() and m_tutorial.allows_unit():
		_select_unit(unit_id)
		m_board.sounds.play_sound(&"select")
	_refresh()


func _on_action_chosen(action_id: StringName) -> void:
	if m_board.timeline:
		m_board.skip()
		return
	if not m_tutorial.allows_weapon(action_id):
		_refresh()
		return
	m_selection.hovered_action = &""
	if m_selection.mode == action_id:
		_cancel()
		return
	m_selection.picks = []
	m_selection.mode = action_id
	m_board.sounds.play_sound(&"select")
	_refresh()


## 카드는 잡기만 해서는 쓰이지 않는다. 보드에 놓거나 보드를 눌러야 쓴다.
func _on_card_grabbed(card_id: StringName) -> void:
	if m_board.timeline:
		m_board.skip()
		return
	m_selection.hovered_action = &""
	m_selection.picks = []
	m_selection.mode = card_id
	m_board.sounds.play_sound(&"card")
	_refresh()


func _on_card_dropped(point: Vector2) -> void:
	var state: BattleState = m_battle.state
	var card_id: StringName = m_selection.mode
	var cell: Vector2i = m_board.cell_at(point)
	var is_free: bool = CardRules.pick_count(state, card_id) == 0 and cell != BoardMarks.NO_CELL
	var is_target: bool = is_free or CardRules.targets(state, card_id, m_selection.picks).has(cell)
	if is_target and m_tutorial.allows_cell(cell):
		_pick_target(cell)
	else:
		_cancel()


func _perform(unit_id: int, action_id: StringName, picks: Array[Vector2i]) -> void:
	var before: BattleState = m_battle.state.copy()
	Battle.perform(m_battle.state, unit_id, action_id, picks)
	m_battle.finish_if_cleared()
	if m_battle.state.is_over():
		_select_unit(-1)
	else:
		_reset_mode()
	_show_result(before)


func _end_turn() -> void:
	if m_board.timeline:
		m_board.skip()
		return
	if m_battle.state.is_over() or not m_tutorial.allows_end_turn():
		return
	m_board.sounds.play_sound(&"end_turn")
	_select_unit(-1)
	m_selection.hovered_action = &""
	if m_tutorial.play_notice(_resolve_turn):
		_refresh()
	else:
		_resolve_turn()


func _resolve_turn() -> void:
	var before: BattleState = m_battle.state.copy()
	m_battle.end_turn()
	m_tutorial.add_blocked_attack(m_battle.state.events)
	m_action_bar.hand.discard_all()
	_show_result(before, true)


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


## 고른 아군을 다시 누르면 잡힐 행동. 이동 → 무기들 → 이동으로 돈다. 바뀔 것이 없거나 카드를 잡았으면 빈 이름
func _next_mode() -> StringName:
	if m_selection.unit_id < 0:
		return &""
	var unit: BattleUnit = m_battle.state.units[m_selection.unit_id]
	var modes: Array[StringName] = []
	if Movement.can_move(m_battle.state, unit):
		modes.append(&"move")
	if WeaponRules.can_use(m_battle.state, unit):
		modes.append_array(WeaponRules.OF[unit.type])
	var index: int = modes.find(m_selection.mode)
	if index < 0 or modes.size() < 2:
		return &""
	var next: StringName = modes[(index + 1) % modes.size()]
	return next if next == &"move" or m_tutorial.allows_weapon(next) else &""


## 잡은 무기·카드를 내려놓는다. 내려놓을 게 없으면 선택을 푼다.
func _cancel() -> void:
	if m_selection.mode == _default_mode():
		_select_unit(-1)
	else:
		_reset_mode()
	_refresh()


## 시작 높이에도 같은 변화를 남겨 재시작해도 이어진다. 카드와 붕괴로 바뀐 높이는 시작 높이에 섞이지 않는다.
func _edit_height(cell: Vector2i) -> void:
	var state: BattleState = m_battle.state
	var old_height: int = state.height(cell)
	m_battle.is_debug_used = true
	state.is_debug_editing = true
	state.set_height(cell, old_height + m_debug_change)
	var row: Array = m_battle.stage.heights[cell.y]
	row[cell.x] = clampi(int(row[cell.x]) + state.height(cell) - old_height, 0, Balance.MAX_HEIGHT)
	state.is_debug_editing = false
	state.drown_units()
	m_battle.finish_if_cleared()
	_refresh()


func _save_heights() -> void:
	var is_saved: bool = StageCatalog.save_heights(m_battle.stage_index)
	m_battle.state.add_log("높이 저장" if is_saved else "저장 실패")
	_refresh()


# ---- 보기 설정

func _update_view_buttons() -> void:
	m_menu.update_view(m_board.rig.is_flat, m_board.is_showing_numbers, m_is_animated, m_side_panel.visible, m_tutorial.is_active)
	m_turn_panel.update_view(m_board.rig.is_flat)
	m_action_bar.hand.is_animated = _is_playing_events()


func _toggle_numbers() -> void:
	if not m_board.rig.is_flat:
		m_board.is_showing_numbers = not m_board.is_showing_numbers
	_update_view_buttons()


func _toggle_flat() -> void:
	m_board.rig.set_flat(not m_board.rig.is_flat)
	_update_view_buttons()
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
	# 패널을 열면 아군 목록과 패널 사이에 보드를 맞춘다.
	m_board.rig.margin_left = ROSTER_WIDTH if m_side_panel.visible else 0.0
	m_board.rig.margin_right = m_side_panel.size.x if m_side_panel.visible else 0.0
	m_board.rig.fit()
	_refresh()


func _set_debug_change(change: int) -> void:
	m_debug_change = change
	_select_unit(-1)
	_refresh()
