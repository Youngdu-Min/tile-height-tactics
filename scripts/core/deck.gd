class_name Deck
extends RefCounted
## 덱·손패·버림 더미. 덱이 비면 버림 더미를 처음 뽑은 순서 그대로 다시 덱으로 쓴다.

## 웹판처럼 다시 채울 때 섞는다. 규칙 점검(tests/replay_web_trace.gd)에서만 켠다.
static var is_reshuffling: bool = false

var draw_pile: Array[StringName] = []
var hand: Array[StringName] = []
var discard_pile: Array[StringName] = []

var m_random: SeededRandom
## 버림 더미와 손패에 있는 카드를 뽑은 순서대로
var m_drawn: Array[StringName] = []


static func from_counts(counts: Dictionary, random_seed: int) -> Deck:
	var deck: Deck = Deck.new()
	deck.m_random = SeededRandom.new(random_seed)
	for card_id: String in counts:
		for copy_index: int in int(counts[card_id]):
			deck.draw_pile.append(StringName(card_id))
	deck._shuffle(deck.draw_pile)
	deck.draw_hand()
	return deck


func copy() -> Deck:
	var deck: Deck = Deck.new()
	deck.draw_pile = draw_pile.duplicate()
	deck.hand = hand.duplicate()
	deck.discard_pile = discard_pile.duplicate()
	deck.m_random = m_random.copy()
	deck.m_drawn = m_drawn.duplicate()
	return deck


func draw_hand() -> void:
	while hand.size() < Balance.HAND_SIZE:
		if draw_pile.is_empty():
			if is_reshuffling:
				draw_pile = discard_pile
				_shuffle(draw_pile)
			else:
				draw_pile = discards_in_order()
			discard_pile = []
			m_drawn = hand.duplicate()
		if draw_pile.is_empty():
			return
		hand.append(draw_pile.pop_front())
		m_drawn.append(hand.back())


## 버린 카드를 다시 나올 순서로
func discards_in_order() -> Array[StringName]:
	var cards: Array[StringName] = m_drawn.duplicate()
	for card_id: StringName in hand:
		cards.remove_at(cards.rfind(card_id))
	return cards


func discard_hand() -> void:
	while not hand.is_empty():
		discard_pile.append(hand.pop_back())


func discard(card_id: StringName) -> void:
	var index: int = hand.find(card_id)
	if index >= 0:
		hand.remove_at(index)
		discard_pile.append(card_id)


func _shuffle(cards: Array[StringName]) -> void:
	for index: int in range(cards.size() - 1, 0, -1):
		var other: int = int(floorf(m_random.next() * (index + 1)))
		var card: StringName = cards[index]
		cards[index] = cards[other]
		cards[other] = card
