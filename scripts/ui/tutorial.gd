class_name Tutorial
extends Control
## 연습 스테이지의 진행: 지금 단계, 허용된 행동, 연출. BattleScreen 이 입력마다 여기에 물어본다.

## 새 단계가 시작됐거나 상태를 되돌렸다. 받는 쪽이 선택을 풀고 화면을 새로 그린다.
signal step_started(keeps_selection: bool)
signal skipped
signal next_requested
signal stage_list_requested

enum Step { MOVE, ROTATE, INSPECT, WAIT, STRIKE, RAISE, BLOCK, DROP, DONE }

const TEXTS: Array[String] = [
	"언덕 위로 올라가자", "벽 뒤에 누가 있다", "적을 누르면 정보가 보인다", "턴을 넘기자",
	"빨간 칸은 곧 공격받는다. 먼저 베자", "발밑을 올려 피하자", "근접은 같은 높이만 때린다", "물로 밀어 보자",
]
## 4번에서 "턴을 넘기자"보다 먼저 띄우는 글과 그 시간. 그동안 적 정보의 화살표가 두 번 반짝인다.
const ARROW_TEXT: String = "밝은 화살표: 때릴 수 있는 높이"
const ARROW_TIME: float = 2.2
const RETRY_TEXT: String = "다시 해 보자"
const HILL: Vector2i = Vector2i(3, 2)
const ENEMY_SPOT: Vector2i = Vector2i(3, 3)
const ALLY_ID: int = 0
const ENEMY_ID: int = 1
## 몸이 이만큼 보이면 가려지지 않은 것으로 본다.
const SEEN_RATIO: float = 0.5
const ROTATE_TIME: float = 0.6
const TILT: float = deg_to_rad(12.0)
const TILT_TIME: float = 0.7
## 이동이 끝나고 실루엣이 밝아지기까지, 두 번 밝아지는 시간, 다음 기울임까지 쉬는 시간
const HINT_DELAY: float = 0.4
const GLOW_TIME: float = 0.9
const HINT_REST: float = 3.0
## 턴 종료를 누른 뒤 적이 돌아보고 움직이기까지
const NOTICE_TIME: float = 0.9
const SLOW_SPEED: float = 0.3

var is_active: bool = false

var m_board: BoardView
var m_action_bar: ActionBar
var m_turn_panel: TurnPanel
var m_roster: UnitRoster
var m_enemy_card: EnemyCard
var m_battle: Battle
var m_selection: BoardMarks.Selection
var m_step: Step = Step.MOVE
## 이 단계가 시작된 뒤 지난 시간. 재생 중에는 멈춘다.
var m_time: float = 0.0
## 되돌리기, 카드 되돌아가기, 마침 연출이 도는 동안. 이때는 아무 행동도 받지 않는다.
var m_pause: Tween
var m_checkpoint: BattleState
## 적 머리 위의 "!". 도는 동안에도 머리를 따라간다.
var m_notice: TutorialMarks.PoppedText

@onready var m_marks: TutorialMarks = %Marks


func _ready() -> void:
	%Skip.pressed.connect(skipped.emit)
	%Next.pressed.connect(next_requested.emit)
	%StageList.pressed.connect(stage_list_requested.emit)


func setup(board: BoardView, action_bar: ActionBar, turn_panel: TurnPanel, roster: UnitRoster, enemy_card: EnemyCard) -> void:
	m_board = board
	m_action_bar = action_bar
	m_turn_panel = turn_panel
	m_roster = roster
	m_enemy_card = enemy_card
	m_board.event_played.connect(_on_event_played)
	m_board.rig.turned.connect(_on_view_turned)


func _process(delta: float) -> void:
	if not is_active:
		return
	m_marks.clear_guides()
	if m_notice:
		m_notice.point = _notice_point()
	if m_board.timeline or m_pause or m_step == Step.DONE:
		return
	m_time += delta
	match m_step:
		Step.MOVE:
			if m_selection.unit_id == ALLY_ID:
				_point_down(_cell_point(HILL, 0.0))
				_outline_cell(HILL)
			else:
				_point_down(_unit_point(ALLY_ID))
		Step.ROTATE:
			_play_rotate_hint()
		Step.INSPECT:
			_point_down(_unit_point(ENEMY_ID))
		Step.WAIT:
			_guide_wait()
		Step.BLOCK:
			m_action_bar.glow_end_turn(0.5 - 0.5 * cos(m_time * 5.0))
		Step.STRIKE:
			_guide_strike()
		Step.RAISE:
			_outline_cell(HILL)


func start(battle: Battle) -> void:
	is_active = true
	m_battle = battle
	m_marks.clear()
	%Guide.show()
	%End.hide()
	show()
	m_board.rig.face_front()
	m_board.turn_unit(ENEMY_ID, battle.state.units[ENEMY_ID].cell - battle.state.units[ALLY_ID].cell, true)
	_begin(Step.MOVE)


## 막아 둔 입력과 느린 재생을 모두 되돌린다.
func stop() -> void:
	if not is_active:
		return
	is_active = false
	hide()
	if m_pause:
		m_pause.kill()
		m_pause = null
	m_checkpoint = null
	m_notice = null
	m_marks.clear()
	_reset_effects()
	m_board.playback_speed = 1.0
	m_board.rig.rotate_time = Balance.TIME_ROTATE
	m_action_bar.is_turn_locked = false
	m_action_bar.set_counting(false)
	m_action_bar.hand.limit_cards(false)


## 재생이 아닌 연출(카드 되돌아가기, 되돌리기, 마침)을 끝까지 넘긴다.
func skip_effect() -> void:
	if m_pause:
		m_pause.custom_step(60.0)


## 전투 화면이 새로 그려질 때마다 불린다. 넘어갈 조건을 채웠는지 본다.
func update_state(battle: Battle, selection: BoardMarks.Selection) -> void:
	if not is_active:
		return
	m_battle = battle
	m_selection = selection
	if m_pause:
		return
	var state: BattleState = battle.state
	var enemy: BattleUnit = state.units[ENEMY_ID]
	match m_step:
		Step.MOVE:
			if state.units[ALLY_ID].cell == HILL:
				_begin(Step.ROTATE)
		Step.INSPECT:
			if selection.enemy_id == ENEMY_ID:
				_begin(Step.WAIT)
		Step.WAIT:
			if state.turn == 2:
				_begin(Step.STRIKE)
		Step.STRIKE:
			if enemy.hp < enemy.max_hp:
				_begin(Step.RAISE)
		Step.RAISE:
			if not state.deck.hand.has(&"raise"):
				_begin(Step.BLOCK)
		Step.BLOCK:
			if state.turn == 3:
				_return_cards()
		Step.DROP:
			if enemy.is_dead:
				_finish()
			elif not state.deck.hand.has(&"bucket"):
				_pause_for(0.7, _restore)


# ---- 지금 허용된 행동인가

func allows_cell(cell: Vector2i) -> bool:
	if not is_active:
		return true
	if m_pause:
		return false
	match m_step:
		Step.MOVE:
			return cell == m_battle.state.units[ALLY_ID].cell or (cell == HILL and m_selection.unit_id == ALLY_ID)
		Step.INSPECT:
			return cell == m_battle.state.units[ENEMY_ID].cell
		Step.STRIKE:
			return cell == HILL or (cell == ENEMY_SPOT and m_selection.mode == &"strike")
		Step.RAISE:
			return cell == HILL and m_selection.mode == &"raise"
		Step.DROP:
			return m_selection.mode == &"bucket"
	return false


func allows_unit() -> bool:
	return not is_active or (not m_pause and m_step in [Step.MOVE, Step.STRIKE])


func allows_weapon(action_id: StringName) -> bool:
	return not is_active or (not m_pause and m_step == Step.STRIKE and action_id == &"strike")


func allows_end_turn() -> bool:
	return not is_active or (not m_pause and m_step in [Step.WAIT, Step.BLOCK])


## 7번에서는 카드가 덱으로 돌아가는 것을 다 보여 준 뒤에 새 손패를 그린다.
func is_holding_hand() -> bool:
	return is_active and m_step == Step.BLOCK and m_battle.state.turn == 3


## 규칙은 막힌 공격을 이벤트로 남기지 않는다. 7번에서는 헛휘두르는 모습을 보여 주려고 재생 목록에 넣는다.
func add_blocked_attack(events: Array[BattleEvent]) -> void:
	if is_active and m_step == Step.BLOCK:
		events.push_front(BattleEvent.create(BattleEvent.Kind.ATTACK, HILL, ENEMY_ID))


## 4번에서 턴을 넘기면 적이 돌아보고 "!"가 뜬 뒤에 on_end 로 턴을 처리한다. 보여 줄 것이 없으면 false.
func play_notice(on_end: Callable) -> bool:
	if not is_active or m_step != Step.WAIT:
		return false
	_reset_effects()
	m_action_bar.is_turn_locked = true
	m_board.turn_unit(ENEMY_ID, HILL - m_battle.state.units[ENEMY_ID].cell)
	m_notice = m_marks.pop_up("!", _notice_point(), 46, Glyphs.DEATH, NOTICE_TIME)
	_pause_for(NOTICE_TIME, func() -> void:
		m_notice = null
		m_marks.clear()
		on_end.call())
	return true


# ---- 단계

func _begin(step: Step) -> void:
	m_step = step
	m_time = 0.0
	_reset_effects()
	%Text.text = ARROW_TEXT if step == Step.WAIT else TEXTS[step]
	%Dots.set_step(step, TEXTS.size())
	m_board.rig.rotate_time = ROTATE_TIME if step == Step.ROTATE else Balance.TIME_ROTATE
	m_action_bar.is_turn_locked = not allows_end_turn()
	m_action_bar.set_counting(step >= Step.RAISE)
	var usable: Array[StringName] = []
	if step == Step.RAISE:
		usable.append(&"raise")
	elif step == Step.DROP:
		usable.append(&"bucket")
	m_action_bar.hand.limit_cards(true, usable)
	step_started.emit(step == Step.WAIT)
	match step:
		Step.ROTATE:
			m_board.rig.face_front()
		Step.STRIKE:
			m_turn_panel.play_turn_change(m_battle.state)
		Step.RAISE:
			m_action_bar.pulse_cost(&"raise", 0.2)
		Step.DROP:
			m_checkpoint = m_battle.state.copy()
			m_turn_panel.play_turn_change(m_battle.state)
			m_action_bar.pulse_cost(&"bucket", 0.7)


func _reset_effects() -> void:
	m_marks.clear_guides()
	m_action_bar.glow_end_turn(0.0)
	m_turn_panel.glow_rotate(Vector2.ZERO)
	m_board.rig.sway(0.0)
	m_board.glow_unit(ENEMY_ID, 0.0)
	m_enemy_card.glow_heights(0.0)


func _pause_for(time: float, on_end: Callable) -> void:
	m_pause = create_tween()
	m_pause.tween_interval(time)
	m_pause.tween_callback(_end_pause.bind(on_end))


func _end_pause(on_end: Callable) -> void:
	m_pause = null
	on_end.call()


## 버림 더미의 카드가 덱으로 날아간 뒤, 덱에서 손패로 다시 나온다.
func _return_cards() -> void:
	m_action_bar.is_turn_locked = true
	m_pause = m_action_bar.play_return(m_battle.state.deck.hand.size())
	m_pause.tween_callback(_end_pause.bind(_begin.bind(Step.DROP)))


## 버킷이 빗나갔다. 쓰기 직전으로 되돌린다.
func _restore() -> void:
	m_battle.state = m_checkpoint.copy()
	m_action_bar.hand.clear()
	%Text.text = RETRY_TEXT
	step_started.emit(false)


func _finish() -> void:
	%Guide.hide()
	m_marks.pop_up("2층 추락 = 즉사", Vector2(size.x / 2.0, size.y * 0.42), 58, TutorialMarks.GOLD, 1.7)
	m_board.sounds.play_sound(&"win")
	_pause_for(1.7, func() -> void:
		m_step = Step.DONE
		m_marks.clear()
		%End.show())


func _on_view_turned() -> void:
	if is_active and m_step == Step.ROTATE and m_board.visible_ratio(ENEMY_ID) >= SEEN_RATIO:
		_begin(Step.INSPECT)


func _on_event_played(event: BattleEvent) -> void:
	if not is_active:
		return
	if m_step == Step.BLOCK and event.kind == BattleEvent.Kind.ATTACK:
		var hit: Vector3 = (m_board.unit_position(event.unit_id) + m_board.top_center(event.cell)) / 2.0
		m_marks.pop_up("막힘", m_board.to_screen(hit + Vector3.UP * 1.9), 38, BoardOverlay.BLOCKED, 1.3)
	elif m_step == Step.DROP and event.kind == BattleEvent.Kind.FALL:
		m_board.playback_speed = SLOW_SPEED
	elif m_step == Step.DROP:
		m_board.playback_speed = 1.0


# ---- 연출

## 실루엣이 두 번 밝아진 뒤, 보드가 좌우로 기울 때마다 그쪽 자판과 회전 버튼이 눌린다.
func _play_rotate_hint() -> void:
	if m_board.rig.is_turning():
		m_time = HINT_DELAY + GLOW_TIME - 0.4  # 돌렸는데도 가려져 있으면 곧 다시 보여 준다
		m_board.glow_unit(ENEMY_ID, 0.0)
		m_turn_panel.glow_rotate(Vector2.ZERO)
		return
	var elapsed: float = m_time - HINT_DELAY
	var glow: float = sin(clampf(elapsed / GLOW_TIME, 0.0, 1.0) * TAU)
	m_board.glow_unit(ENEMY_ID, absf(glow))
	elapsed -= GLOW_TIME
	if elapsed < 0.0:
		return
	elapsed = fmod(elapsed, TILT_TIME * 2.0 + HINT_REST)
	var left: float = sin(clampf(elapsed / TILT_TIME, 0.0, 1.0) * PI)
	var right: float = sin(clampf(elapsed / TILT_TIME - 1.0, 0.0, 1.0) * PI)
	m_board.rig.sway((right - left) * TILT)
	m_turn_panel.glow_rotate(Vector2(left, right))
	m_marks.has_keys = true
	m_marks.key_presses = Vector2(left, right)
	m_marks.key_points = [Vector2(size.x * 0.21, size.y * 0.42), Vector2(size.x * 0.79, size.y * 0.42)]


## 적 정보의 화살표 뜻을 먼저 알려 준 뒤 턴 종료를 가리킨다.
func _guide_wait() -> void:
	if m_time < ARROW_TIME:
		m_enemy_card.glow_heights(0.5 - 0.5 * cos(m_time / ARROW_TIME * TAU * 2.0))
		return
	m_enemy_card.glow_heights(0.0)
	%Text.text = TEXTS[Step.WAIT]
	m_action_bar.glow_end_turn(0.5 - 0.5 * cos((m_time - ARROW_TIME) * 5.0))


## 공격받는 발밑이 크게 두 번 번쩍인 뒤, 다음에 누를 것을 가리킨다.
func _guide_strike() -> void:
	const FLASH_TIME: float = 0.55
	if m_time < FLASH_TIME * 2.0:
		var ratio: float = fmod(m_time, FLASH_TIME) / FLASH_TIME
		_outline_cell(HILL, lerpf(2.4, 1.0, ease(ratio, 0.4)), BoardView.RED)
	elif m_selection.unit_id != ALLY_ID:
		_point_down(_unit_point(ALLY_ID))
	elif m_selection.mode != &"strike":
		var button: Rect2 = m_roster.button_of(ALLY_ID, &"strike").get_global_rect()
		_point_down(Vector2(button.get_center().x, button.position.y))
	else:
		_point_down(_unit_point(ENEMY_ID))


func _point_down(point: Vector2) -> void:
	m_marks.has_arrow = true
	m_marks.arrow_angle = PI / 2.0
	m_marks.arrow_tip = point


func _outline_cell(cell: Vector2i, zoom: float = 1.0, color: Color = TutorialMarks.GOLD) -> void:
	var points: PackedVector2Array = []
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		points.append(m_board.to_screen(m_board.top_center(cell) + Vector3(corner.x, 0.0, corner.y) * zoom))
	m_marks.outline = points
	m_marks.outline_color = color


## 머리 위 체력 칸보다 조금 위
func _unit_point(unit_id: int) -> Vector2:
	return m_board.to_screen(m_board.unit_position(unit_id) + Vector3.UP * 1.08) - Vector2(0.0, 18.0)


func _notice_point() -> Vector2:
	return _unit_point(ENEMY_ID) - Vector2(0.0, 24.0)


func _cell_point(cell: Vector2i, rise: float) -> Vector2:
	return m_board.to_screen(m_board.top_center(cell) + Vector3.UP * rise) - Vector2(0.0, 4.0)
