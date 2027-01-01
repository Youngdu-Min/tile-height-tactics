class_name UnitActions
extends HBoxContainer
## 고른 아군 바로 옆에 뜨는 무기 버튼. 캐릭터를 따라다니고, 다른 UI나 화면 끝에 걸리면 빈 쪽으로 옮긴다.

signal action_chosen(action_id: StringName)
## 빈 이름이면 아무 버튼에도 올라가 있지 않다.
signal action_hovered(action_id: StringName)
signal cancelled

const BUTTON_SCENE: PackedScene = preload("res://scenes/action_button.tscn")
const BUTTON_SIZE: Vector2 = Vector2(40.0, 40.0)
## 캐릭터 가운데에서 버튼까지. 체력 칸을 덮지 않을 만큼 띄운다.
const DISTANCE: float = 40.0
const BODY_HEIGHT: float = 0.5
const SCREEN_MARGIN: float = 8.0
## 양옆이 모두 막혔을 때 위아래로 비켜나는 거리
const SHIFTS: Array[float] = [0.0, -48.0, 48.0]

var m_board: BoardView
## 겹치면 안 되는 UI. 타일 정보는 마우스를 따라 나타났다 사라지므로, 버튼이 오락가락하지 않게 늘 자리를 비워 둔다.
var m_obstacles: Array[Control] = []
var m_hand: HandView
var m_unit_id: int = -1


func setup(board: BoardView, hand: HandView, obstacles: Array[Control]) -> void:
	m_board = board
	m_hand = hand
	m_obstacles = obstacles


func _process(_delta: float) -> void:
	if visible:
		_place()


func _gui_input(event: InputEvent) -> void:
	_on_gui_input(event)


## usable 은 지금 누를 수 있는 무기. 하나도 없으면 숨긴다.
func show_unit(unit: BattleUnit, mode: StringName, usable: Array[StringName]) -> void:
	visible = unit != null and not usable.is_empty()
	if not visible:
		return
	if unit.id != m_unit_id or get_child_count() == 0 or button_of(WeaponRules.OF[unit.type][0]) == null:
		_create_buttons(unit)
	for button: ActionButton in get_children():
		button.setup(button.action_id, usable.has(button.action_id), mode == button.action_id)
	_place()


func button_of(action_id: StringName) -> ActionButton:
	for button: ActionButton in get_children():
		if button.action_id == action_id:
			return button
	return null


func _create_buttons(unit: BattleUnit) -> void:
	m_unit_id = unit.id
	for button: ActionButton in get_children():
		remove_child(button)
		button.queue_free()
	for action_id: StringName in WeaponRules.OF[unit.type]:
		var button: ActionButton = BUTTON_SCENE.instantiate()
		button.custom_minimum_size = BUTTON_SIZE
		add_child(button)
		button.action_id = action_id
		button.pressed.connect(action_chosen.emit.bind(action_id))
		button.gui_input.connect(_on_gui_input)
		button.mouse_entered.connect(func() -> void: action_hovered.emit(&"" if button.disabled else action_id))
		button.mouse_exited.connect(action_hovered.emit.bind(&""))


func _on_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		cancelled.emit()


## 오른쪽, 왼쪽 순서로 보고 가리는 것이 없는 첫 자리에 놓는다. 모두 걸리면 가장 적게 걸리는 자리를 쓴다.
func _place() -> void:
	size = get_combined_minimum_size()
	var rise: float = 0.0 if m_board.rig.is_flat else BODY_HEIGHT
	var center: Vector2 = m_board.to_screen(m_board.unit_position(m_unit_id) + Vector3.UP * rise)
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(get_viewport_rect().size.x, m_hand.rest_top())).grow(-SCREEN_MARGIN)
	var best_overlap: float = INF
	for shift: float in SHIFTS:
		for left: float in [center.x + DISTANCE, center.x - DISTANCE - size.x]:
			var spot: Rect2 = Rect2(Vector2(left, center.y + shift - size.y / 2.0), size)
			spot.position = spot.position.clamp(screen.position, screen.end - size) if shift != 0.0 else spot.position
			var overlap: float = _overlap(spot, screen)
			if overlap < best_overlap:
				best_overlap = overlap
				position = spot.position.round()
			if is_zero_approx(best_overlap):
				return


func _overlap(spot: Rect2, screen: Rect2) -> float:
	var area: float = spot.get_area() - spot.intersection(screen).get_area()
	for obstacle: Control in m_obstacles:
		if obstacle.is_visible_in_tree() or obstacle is TileInfo:
			area += spot.intersection(obstacle.get_global_rect()).get_area()
	return area
