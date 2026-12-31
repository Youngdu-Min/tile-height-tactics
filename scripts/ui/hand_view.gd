class_name HandView
extends Control
## 화면 아래에 부채꼴로 펼친 손패. 카드를 잡는 것까지만 맡고, 쓸지 말지는 받는 쪽이 정한다.
## 마우스가 어느 카드 위인지는 움직이는 카드가 아니라 고정된 자리로 판정해, 카드가 떨리거나 번갈아 잡히지 않는다.

signal card_grabbed(card_id: StringName)
## 빈 이름이면 아무 카드에도 올라가 있지 않다.
signal card_hovered(card_id: StringName)
## 끌고 있는 동안의 마우스 위치
signal card_dragged(point: Vector2)
## 끌던 카드를 손패 밖에 놓은 위치
signal card_dropped(point: Vector2)
signal cancelled
## 버린 카드가 버림 더미에 닿았다.
signal card_landed

const CARD_SCENE: PackedScene = preload("res://scenes/card_view.tscn")
const STEP: float = 138.0
const ANGLE: float = deg_to_rad(2.2)
## 가운데에서 멀어질수록 내려가는 정도
const ARC: float = 2.0
const REST_MARGIN: float = 13.0
const HOVER_MARGIN: float = 5.0
const HOVER_ZOOM: float = 1.55
## 마우스를 올린 카드에서 1, 2, 3, 4칸 떨어진 카드가 비켜나는 거리
const NUDGES: Array[float] = [42.0, 24.0, 12.0, 6.0]
const HELD_LIFT: float = 26.0
const DRAG_DISTANCE: float = 8.0
const ALLOWED_LIFT: float = 16.0
const FOLLOW_SPEED: float = 18.0
const FLY_SPEED: float = 11.0
const PILE_SCALE: float = 0.12
const DRAW_INTERVAL: float = 0.07
const TERMS: Array[String] = ["내구", "경직", "속박"]

var is_animated: bool = true
## 지금 놓으면 발동하는 칸을 가리키고 있다.
var is_on_target: bool = false
## 덱과 버림 더미의 화면 위치
var deck_point: Vector2
var discard_point: Vector2

var m_cards: Array[CardView] = []
var m_leaving: Array[CardView] = []
var m_hover: int = -1
var m_held: CardView
## 잡은 카드가 칸을 골라야 하면 화살표를, 아니면 카드가 마우스를 따라간다.
var m_needs_target: bool = false
var m_pressed: CardView
var m_was_held: bool = false
var m_is_dragging: bool = false
var m_press_point: Vector2
## 켜져 있으면 m_allowed 의 카드만 쓸 수 있고, 그 카드는 살짝 올라온다.
var m_is_limited: bool = false
var m_allowed: Array[StringName] = []

@onready var m_terms: VBoxContainer = $Terms


func _ready() -> void:
	mouse_exited.connect(func() -> void: _set_hover(-1))


func _process(delta: float) -> void:
	var weight: float = 1.0 - exp(-FOLLOW_SPEED * delta) if is_animated else 1.0
	for index: int in m_cards.size():
		var card: CardView = m_cards[index]
		if card.delay > 0.0 and is_animated:
			card.delay -= delta
			continue
		card.show()
		_place_card(index, card, weight)
	var fly_weight: float = 1.0 - exp(-FLY_SPEED * delta) if is_animated else 1.0
	for card: CardView in m_leaving.duplicate():
		card.approach(discard_point, 0.0, PILE_SCALE, fly_weight)
		if card.anchor.distance_to(discard_point) < 12.0:
			m_leaving.erase(card)
			card.queue_free()
			card_landed.emit()
	queue_redraw()


## 손패가 놓인 자리만 마우스를 받고 나머지는 보드로 보낸다.
func _has_point(point: Vector2) -> bool:
	return index_at(point) >= 0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_on_motion(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			m_pressed = null
			cancelled.emit()
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_on_pressed(event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_on_released(event.position)


func _draw() -> void:
	if not m_held or not m_needs_target:
		return
	var from: Vector2 = m_held.anchor - Vector2(0.0, CardView.SIZE.y + 4.0)
	var to: Vector2 = get_local_mouse_position()
	if to.y > rest_top():
		return
	var color: Color = CardView.GLOW_HELD if is_on_target else Color(0.93, 0.93, 0.95, 0.85)
	var bend: Vector2 = Vector2(from.x, lerpf(from.y, to.y, 0.8))
	var points: PackedVector2Array = []
	for index: int in 25:
		var ratio: float = index / 24.0
		points.append(from.lerp(bend, ratio).lerp(bend.lerp(to, ratio), ratio))
	var tip: Vector2 = (to - points[22]).normalized()
	points[24] = to - tip * 14.0
	draw_polyline(points, Color(0.0, 0.0, 0.0, 0.6), 9.0, true)
	draw_polyline(points, color, 5.0, true)
	Glyphs.arrow_head(self, to, tip.angle(), 22.0, color)


## 마우스를 올리지 않았을 때 손패의 위쪽 끝
func rest_top() -> float:
	return size.y - REST_MARGIN - CardView.SIZE.y - 8.0


func index_at(point: Vector2) -> int:
	if m_cards.is_empty() or point.y < rest_top() or point.y > size.y:
		return -1
	var left: float = _slot(0).x - CardView.SIZE.x / 2.0
	if point.x < left or point.x > _slot(m_cards.size() - 1).x + CardView.SIZE.x / 2.0:
		return -1
	return clampi(floori((point.x - _slot(0).x) / STEP + 0.5), 0, m_cards.size() - 1)


func limit_cards(is_limited: bool, allowed: Array[StringName] = []) -> void:
	m_is_limited = is_limited
	m_allowed = allowed


func is_discarding() -> bool:
	return not m_leaving.is_empty()


func card_of(card_id: StringName) -> CardView:
	for card: CardView in m_cards:
		if card.card_id == card_id:
			return card
	return null


func update_state(state: BattleState, mode: StringName) -> void:
	_sync_cards(state.deck.hand)
	if m_held and m_held.card_id != mode:
		m_held = null
	m_needs_target = m_held and CardRules.pick_count(state, m_held.card_id) > 0
	for card: CardView in m_cards:
		card.update_state(CardRules.can_use(state, card.card_id) and _is_allowed(card), state.energy < Balance.CARD_COST[card.card_id], card == m_held)
	_order_cards()


## 손패를 모두 버림 더미로 보낸다.
func discard_all() -> void:
	for card: CardView in m_cards.duplicate():
		_discard(card)


## 새 전투를 시작할 때 남은 카드를 바로 치운다.
func clear() -> void:
	discard_all()
	for card: CardView in m_leaving:
		card.queue_free()
	m_leaving.clear()


func _is_allowed(card: CardView) -> bool:
	return not m_is_limited or m_allowed.has(card.card_id)


## 쓴 카드는 잡고 있던 것부터 빼고, 새 카드는 오른쪽에 붙인다.
func _sync_cards(hand: Array[StringName]) -> void:
	var missing: Array[StringName] = hand.duplicate()
	var extra: Array[CardView] = []
	var ordered: Array[CardView] = m_cards.duplicate()
	if m_held:  # 같은 카드가 두 장이면 잡지 않은 쪽을 남긴다
		ordered.erase(m_held)
		ordered.append(m_held)
	for card: CardView in ordered:
		if missing.has(card.card_id):
			missing.erase(card.card_id)
		else:
			extra.append(card)
	for card: CardView in extra:
		_discard(card)
	for index: int in missing.size():
		var card: CardView = CARD_SCENE.instantiate()
		add_child(card)
		card.setup(missing[index])
		card.anchor = deck_point
		card.scale = Vector2.ONE * PILE_SCALE
		card.delay = index * DRAW_INTERVAL
		card.hide()
		m_cards.append(card)


func _discard(card: CardView) -> void:
	if card == m_held:
		m_held = null
	if card == m_pressed:
		m_pressed = null
	m_cards.erase(card)
	m_leaving.append(card)
	card.show()
	card.set_zoom(1.0)
	card.modulate.a = 1.0
	_set_hover(-1)


func _slot(index: int) -> Vector2:
	var offset: float = index - (m_cards.size() - 1) / 2.0
	return Vector2(size.x / 2.0 + offset * STEP, size.y - REST_MARGIN + offset * offset * ARC)


func _place_card(index: int, card: CardView, weight: float) -> void:
	var target: Vector2 = _slot(index)
	var angle: float = (index - (m_cards.size() - 1) / 2.0) * ANGLE
	var alpha: float = 1.0
	var is_raised: bool = index == m_hover and card != m_held
	card.set_zoom(HOVER_ZOOM if is_raised else 1.0)
	if card == m_held:
		angle = 0.0
		target.y -= HELD_LIFT
		var mouse: Vector2 = get_local_mouse_position()
		if not m_needs_target and mouse.y < rest_top():
			target = mouse + Vector2(0.0, CardView.SIZE.y + 16.0)
			alpha = 0.6
	elif is_raised:
		angle = 0.0
		target.y = size.y - HOVER_MARGIN
	elif m_hover >= 0 and m_cards[m_hover] != m_held:
		target.x += signf(index - m_hover) * NUDGES[mini(absi(index - m_hover), NUDGES.size()) - 1]
	if m_is_limited and _is_allowed(card) and card != m_held and not is_raised:
		target.y -= ALLOWED_LIFT
	card.modulate.a = alpha
	card.approach(target, angle, 1.0, weight)
	if is_raised:
		_place_terms(card)


func _on_motion(point: Vector2) -> void:
	if not m_pressed:
		_set_hover(index_at(point))
		return
	if point.distance_to(m_press_point) > DRAG_DISTANCE:
		m_is_dragging = true
	if m_is_dragging:
		_set_hover(-1)
		card_dragged.emit(point)


func _on_pressed(point: Vector2) -> void:
	var index: int = index_at(point)
	if index < 0 or not m_cards[index].is_usable:
		return
	m_pressed = m_cards[index]
	m_press_point = point
	m_is_dragging = false
	m_was_held = m_held == m_pressed
	if not m_was_held:
		m_held = m_pressed
		card_grabbed.emit(m_held.card_id)


## 제자리에서 떼면 잡은 채로 두고, 잡고 있던 카드를 다시 눌렀거나 손패에 도로 놓으면 내려놓는다.
func _on_released(point: Vector2) -> void:
	var card: CardView = m_pressed
	m_pressed = null
	if not card or card != m_held:
		return
	if point.y >= rest_top():
		if m_is_dragging or m_was_held:
			cancelled.emit()
	else:
		card_dropped.emit(point)


func _set_hover(index: int) -> void:
	if index == m_hover:
		return
	m_hover = index
	_order_cards()
	_show_terms()
	card_hovered.emit(m_cards[index].card_id if index >= 0 and m_cards[index].is_usable else &"")


## 왼쪽부터 차례로 겹치고, 마우스를 올렸거나 잡은 카드가 맨 위에 온다.
func _order_cards() -> void:
	for card: CardView in m_cards:
		move_child(card, -1)
	if m_held:
		move_child(m_held, -1)
	if m_hover >= 0 and m_hover < m_cards.size():
		move_child(m_cards[m_hover], -1)
	move_child(m_terms, -1)


## 카드 글에 나온 용어의 설명. 도움말의 문구를 그대로 쓴다.
func _show_terms() -> void:
	for child: Node in m_terms.get_children():
		m_terms.remove_child(child)
		child.queue_free()
	m_terms.visible = m_hover >= 0
	if m_hover < 0:
		return
	var texts: Dictionary = HelpCatalog.action(m_cards[m_hover].card_id)
	for term: String in TERMS:
		if term in texts.what or term in texts.note:
			var panel: PanelContainer = PanelContainer.new()
			panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var label: Label = Label.new()
			label.text = _explain(term)
			panel.add_child(label)
			m_terms.add_child(panel)
	m_terms.reset_size()


func _place_terms(card: CardView) -> void:
	var corner: Vector2 = card.anchor + Vector2(card.size.x / 2.0 + 8.0, -card.size.y)
	if corner.x + m_terms.size.x > size.x:
		corner.x = card.anchor.x - card.size.x / 2.0 - 8.0 - m_terms.size.x
	m_terms.position = corner


func _explain(term: String) -> String:
	for entry: Array in HelpCatalog.section("legend"):
		if entry[1].begins_with(term + ":"):
			return entry[1]
	for rule: Dictionary in HelpCatalog.section("rules"):
		if term in rule.text:
			return rule.text
	return term
