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
	_add_card(StageCatalog.TUTORIAL_INDEX, StageCatalog.tutorial(), true, false)
	for index: int in StageCatalog.all().size():
		_add_card(index, StageCatalog.all()[index], index < unlocked_count, index < unlocked_count - 1)
	show()


func _add_card(index: int, stage: Dictionary, is_unlocked: bool, is_cleared: bool) -> void:
	var card: StageCard = CARD_SCENE.instantiate()
	%Cards.add_child(card)
	card.setup(stage, is_unlocked, is_cleared)
	card.chosen.connect(stage_chosen.emit.bind(index))
