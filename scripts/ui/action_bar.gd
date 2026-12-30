class_name ActionBar
extends Control
## 화면 아래: 왼쪽 구석에 덱과 그 위의 결정, 가운데에 손패, 오른쪽 구석에 버림 더미와 그 위의 턴 종료

signal deck_requested
signal discard_requested
signal turn_ended

const ENERGY_SPENT: Color = Color(0.35, 0.35, 0.4)

@onready var hand: HandView = %Hand


func _ready() -> void:
	%Deck.pressed.connect(deck_requested.emit)
	%Discard.pressed.connect(discard_requested.emit)
	%EndTurn.pressed.connect(turn_ended.emit)


func update_state(state: BattleState, selection: BoardMarks.Selection) -> void:
	%EnergyCount.text = "%d/%d" % [state.energy, Balance.ENERGY_PER_TURN]
	%Energy.tooltip_text = "결정 " + %EnergyCount.text
	%Energy.self_modulate = Color.WHITE if state.energy > 0 else ENERGY_SPENT
	hand.deck_point = %Deck.get_global_rect().get_center()
	hand.discard_point = %Discard.get_global_rect().get_center()
	hand.update_state(state, selection.mode)
	%DeckCount.text = str(state.deck.draw_pile.size())
	%DiscardCount.text = str(state.deck.discard_pile.size())
	%EndTurn.disabled = state.is_over()
