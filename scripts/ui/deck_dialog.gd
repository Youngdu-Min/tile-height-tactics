class_name DeckDialog
extends ColorRect
## 뽑을 카드 또는 버림 더미. 바깥을 누르거나 우클릭, Esc 로 닫는다.

const CARD_SCENE: PackedScene = preload("res://scenes/card_view.tscn")


func _ready() -> void:
	%Close.pressed.connect(hide)


func _input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if visible and click and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		hide()
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hide()


## 아직 뽑지 않은 카드. 종류 순서로 놓아 뽑을 순서는 드러내지 않는다.
func open(deck: Deck) -> void:
	_clear()
	for card_id: StringName in CardRules.ALL:
		for index: int in deck.draw_pile.count(card_id):
			_add_card(card_id)
	_show_title("뽑을 카드 %d장" % deck.draw_pile.size())


## 버림 더미. 다시 나올 순서로 놓는다.
func open_discards(deck: Deck) -> void:
	_clear()
	for card_id: StringName in deck.discards_in_order():
		_add_card(card_id)
	_show_title("버림 더미 %d장" % deck.discard_pile.size())


func _clear() -> void:
	for child: Node in %Cards.get_children():
		%Cards.remove_child(child)
		child.queue_free()


func _show_title(title: String) -> void:
	%Title.text = title
	%Empty.visible = %Cards.get_child_count() == 0
	%Scroll.visible = not %Empty.visible
	show()


func _add_card(card_id: StringName) -> void:
	var card: CardView = CARD_SCENE.instantiate()
	%Cards.add_child(card)
	card.setup(card_id)
	card.update_state(false, false, false)
	card.custom_minimum_size = CardView.SIZE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
