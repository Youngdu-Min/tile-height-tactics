class_name StageSelect
extends ColorRect
## 스테이지 선택 화면. 진행은 메모리에만 있다.

signal stage_chosen(index: int)
signal unlock_all_requested

const CARD_SCENE: PackedScene = preload("res://scenes/stage_card.tscn")


func _ready() -> void:
	%UnlockAll.pressed.connect(unlock_all_requested.emit)


func open(unlocked_count: int) -> void:
	for child: Node in %Cards.get_children():
		child.queue_free()
	for index: int in StageCatalog.all().size():
		var card: StageCard = CARD_SCENE.instantiate()
		%Cards.add_child(card)
		card.setup(StageCatalog.all()[index], index < unlocked_count, index < unlocked_count - 1)
		card.chosen.connect(func() -> void: stage_chosen.emit(index))
	show()
