class_name BattleMenu
extends ColorRect
## 전투 메뉴(Esc). 바깥을 누르거나 Esc 로 닫는다.

signal retry_requested
signal stage_list_requested
signal numbers_toggled
signal flat_toggled
signal animation_toggled
signal panel_toggled


func _ready() -> void:
	%Resume.pressed.connect(hide)
	%Retry.pressed.connect(retry_requested.emit)
	%StageList.pressed.connect(stage_list_requested.emit)
	%Numbers.pressed.connect(numbers_toggled.emit)
	%Flat.pressed.connect(flat_toggled.emit)
	%Animation.pressed.connect(animation_toggled.emit)
	%Panel.pressed.connect(panel_toggled.emit)


func open(stage_name: String) -> void:
	%Title.text = stage_name
	show()


func update_view(is_flat: bool, are_numbers_on: bool, is_animated: bool, is_panel_open: bool, is_locked: bool) -> void:
	%Flat.set_pressed_no_signal(is_flat)
	%Numbers.set_pressed_no_signal(are_numbers_on)
	%Numbers.disabled = is_flat or is_locked
	for button: Button in [%Flat, %Animation, %Panel]:
		button.disabled = is_locked
	%Animation.set_pressed_no_signal(is_animated)
	%Panel.set_pressed_no_signal(is_panel_open)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		hide()
