class_name ActionBar
extends Control
## 화면 아래: 왼쪽 구석에 덱과 그 위의 결정, 가운데에 손패, 오른쪽 구석에 버림 더미와 그 위의 턴 종료

signal deck_requested
signal discard_requested
signal turn_ended

const RETURN_TIME: float = 0.45
const ENERGY_SPENT: Color = Color(0.35, 0.35, 0.4)

var is_turn_locked: bool = false:
	set(value):
		is_turn_locked = value
		%EndTurn.disabled = m_is_over or is_turn_locked

var m_is_over: bool = false
## 켜져 있으면 버림 더미의 숫자가 카드가 닿을 때 오르고, 결정을 쓰면 반짝인다.
var m_is_counting: bool = false
var m_shown_energy: int = 0
## 덱으로 되돌아가는 카드 그림
var m_returning: Array[Panel] = []

@onready var hand: HandView = %Hand


func _ready() -> void:
	%Deck.pressed.connect(deck_requested.emit)
	%Discard.pressed.connect(discard_requested.emit)
	%EndTurn.pressed.connect(turn_ended.emit)
	hand.card_landed.connect(_on_card_landed)


func update_state(state: BattleState, selection: BoardMarks.Selection) -> void:
	m_is_over = state.is_over()
	if m_is_counting and state.energy != m_shown_energy:
		Pulse.play(%Energy)
	m_shown_energy = state.energy
	%EnergyCount.text = "%d/%d" % [state.energy, Balance.ENERGY_PER_TURN]
	%Energy.tooltip_text = "결정 " + %EnergyCount.text
	%Energy.self_modulate = Color.WHITE if state.energy > 0 else ENERGY_SPENT
	hand.deck_point = %Deck.get_global_rect().get_center()
	hand.discard_point = %Discard.get_global_rect().get_center()
	hand.update_state(state, selection.mode)
	%DeckCount.text = str(state.deck.draw_pile.size())
	if not (m_is_counting and hand.is_discarding()):
		%DiscardCount.text = str(state.deck.discard_pile.size())
	%EndTurn.disabled = m_is_over or is_turn_locked


## 덱(또는 버림 더미) 아이콘을 한 번 까닥인다. 누르면 멈춘다.
func nudge_deck(delay: float) -> void:
	_nudge(%Deck, delay)


func nudge_discard(delay: float) -> void:
	_nudge(%Discard, delay)


# ---- 연습에서만 쓰는 연출

func set_counting(is_on: bool) -> void:
	m_is_counting = is_on
	if is_on:
		return
	for control: Control in [%Energy, %Deck, %Discard]:
		Pulse.stop(control)
	for back: Panel in m_returning:
		back.queue_free()
	m_returning.clear()


## 카드의 비용과 결정이 함께 반짝인다.
func pulse_cost(card_id: StringName, delay: float) -> void:
	var card: CardView = hand.card_of(card_id)
	if card:
		card.pulse_cost(delay)
	Pulse.play(%Energy, 1.35, 2, delay)


## "턴 종료" 글자의 밝기(0~1). 0이면 테마 색으로 돌아간다.
func glow_end_turn(amount: float) -> void:
	if amount <= 0.0:
		%EndTurn.remove_theme_color_override(&"font_color")
	else:
		%EndTurn.add_theme_color_override(&"font_color", Color(0.45, 0.45, 0.5).lerp(TutorialMarks.GOLD, amount))


## 버림 더미의 카드가 한 장씩 덱으로 날아가며 두 숫자가 따라 바뀐다. 돌려준 트윈이 끝나면 덱에 count 장이 있다.
func play_return(count: int) -> Tween:
	hand.clear()
	%DiscardCount.text = str(count)
	%DeckCount.text = "0"
	var tween: Tween = create_tween()
	tween.tween_interval(0.35)
	for index: int in count:
		var back: Panel = _create_card_back()
		tween.tween_callback(_on_card_departed.bind(back, count - index - 1))
		tween.tween_method(_move_card_back.bind(back), 0.0, 1.0, RETURN_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tween.tween_callback(_on_card_returned.bind(back, index + 1))
	tween.tween_interval(0.45)
	return tween


func _create_card_back() -> Panel:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = CardView.FILL
	style.border_color = CardView.GLOW
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	var back: Panel = Panel.new()
	back.add_theme_stylebox_override(&"panel", style)
	back.size = CardView.SIZE * 0.24
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.hide()
	add_child(back)
	m_returning.append(back)
	return back


func _on_card_departed(back: Panel, left: int) -> void:
	back.show()
	%DiscardCount.text = str(left)
	Pulse.play(%Discard, 1.2)


## 화면 아래에서 손패 위로 휘어 날아간다.
func _move_card_back(progress: float, back: Panel) -> void:
	var from: Vector2 = %Discard.get_global_rect().get_center()
	var to: Vector2 = %Deck.get_global_rect().get_center()
	back.position = from.lerp(to, progress) - Vector2(0.0, sin(progress * PI) * 150.0) - back.size / 2.0


func _on_card_returned(back: Panel, arrived: int) -> void:
	m_returning.erase(back)
	back.queue_free()
	%DeckCount.text = str(arrived)
	Pulse.play(%Deck)


func _on_card_landed() -> void:
	if m_is_counting:
		%DiscardCount.text = str(int(%DiscardCount.text) + 1)
		Pulse.play(%Discard)


func _nudge(pile: Button, delay: float) -> void:
	Pulse.nudge(pile, delay)
	if not pile.pressed.is_connected(Pulse.stop.bind(pile)):
		pile.pressed.connect(Pulse.stop.bind(pile), CONNECT_ONE_SHOT)
