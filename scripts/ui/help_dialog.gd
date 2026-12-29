class_name HelpDialog
extends ColorRect
## 도움말(?). 바깥을 누르거나 Esc 로 닫는다. 내용은 data/help.json 에 있다.

const ROW_SCENE: PackedScene = preload("res://scenes/action_info_row.tscn")


func _ready() -> void:
	%Close.pressed.connect(hide)
	%TurnNote.text = HelpCatalog.section("turn_note")
	_fill_turn(HelpCatalog.section("turn"))
	for rule: Dictionary in HelpCatalog.section("rules"):
		_add_rule(rule)
	for type: String in HelpCatalog.section("enemies"):
		var row: ActionInfoRow = ROW_SCENE.instantiate()
		%Enemies.add_child(row)
		row.setup_enemy(StringName(type))
	for entry: Array in HelpCatalog.section("keys"):
		_add_key(entry[0], entry[1])
	for entry: Array in HelpCatalog.section("legend"):
		var swatch: LegendSwatch = LegendSwatch.new()
		swatch.custom_minimum_size = Vector2(44, 28)
		swatch.setup(entry[0])
		%Legend.add_child(swatch)
		%Legend.add_child(_label(entry[1]))


func open(stage: Dictionary) -> void:
	for child: Node in %Actions.get_children():
		child.queue_free()
	var available: Array[StringName] = StageCatalog.actions_of(stage)
	for action_id: StringName in Icons.TEXTURES:
		if action_id == &"flood":
			continue
		var row: ActionInfoRow = ROW_SCENE.instantiate()
		%Actions.add_child(row)
		if available.has(action_id):
			row.setup(action_id)
		else:
			row.setup_locked(action_id)
	show()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		hide()


func _fill_turn(steps: Array) -> void:
	for step: String in steps:
		if %Turn.get_child_count() > 0:
			%Turn.add_child(_label("→"))
		var chip: PanelContainer = PanelContainer.new()
		chip.theme_type_variation = &"Chip"
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var text: RichTextLabel = RichTextLabel.new()
		text.bbcode_enabled = true
		text.fit_content = true
		text.scroll_active = false
		text.text = "[center]%s[/center]" % step
		text.add_theme_font_size_override(&"normal_font_size", 12)
		chip.add_child(text)
		%Turn.add_child(chip)


func _add_rule(rule: Dictionary) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var diagram: RuleDiagram = RuleDiagram.new()
	diagram.custom_minimum_size = Vector2(130, 84)
	diagram.setup(rule)
	var text: Label = _label(rule.text)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(diagram)
	column.add_child(text)
	%Rules.add_child(column)


func _add_key(keys: Array, text: String) -> void:
	var caps: HBoxContainer = HBoxContainer.new()
	caps.alignment = BoxContainer.ALIGNMENT_END
	for key: String in keys:
		var cap: PanelContainer = PanelContainer.new()
		cap.theme_type_variation = &"IconBox"
		var label: Label = _label(key)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = 24.0
		cap.add_child(label)
		caps.add_child(cap)
	%Keys.add_child(caps)
	%Keys.add_child(_label(text))


func _label(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", 13)
	return label
