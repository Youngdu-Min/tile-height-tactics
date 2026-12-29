class_name Deck
extends RefCounted
## 덱·손패·버림 더미. 덱이 비면 버림 더미를 섞어 다시 덱으로 쓴다.

var draw_pile: Array[StringName] = []
var hand: Array[StringName] = []
var discard_pile: Array[StringName] = []

var m_random: SeededRandom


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
	return deck


func draw_hand() -> void:
	while hand.size() < Balance.HAND_SIZE:
		if draw_pile.is_empty():
			draw_pile = discard_pile
			discard_pile = []
			_shuffle(draw_pile)
		if draw_pile.is_empty():
			return
		hand.append(draw_pile.pop_front())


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
