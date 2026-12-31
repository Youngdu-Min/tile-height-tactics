class_name CameraRig
extends Node3D
## 보드를 비추는 직교 카메라. 조명이 함께 돌아 어느 방향에서도 왼쪽 면이 오른쪽 면보다 밝다.

## 회전이 끝났다.
signal turned

const ISO_PITCH: float = deg_to_rad(-36.0)
const FLAT_PITCH: float = deg_to_rad(-90.0)
const CAMERA_DISTANCE: float = 30.0

## 화면에서 UI가 가리는 위·아래·왼쪽·오른쪽 폭(픽셀)
var margin_top: float = 0.0
var margin_bottom: float = 0.0
var margin_left: float = 0.0
var margin_right: float = 0.0
var is_flat: bool = false
var rotate_time: float = Balance.TIME_ROTATE

var m_turns: int = 0
var m_tween: Tween

@onready var camera: Camera3D = $Pivot/Camera
@onready var m_pivot: Node3D = $Pivot


func _ready() -> void:
	camera.position = Vector3(0.0, 0.0, CAMERA_DISTANCE)
	rotation.y = _target_yaw()
	m_pivot.rotation.x = ISO_PITCH
	fit()
	get_viewport().size_changed.connect(fit)


func rotate_view(direction: int) -> void:
	if is_flat:
		return
	m_turns += direction
	_animate()


## 처음 방향으로 되돌린다.
func face_front() -> void:
	if posmod(m_turns, 4) != 0:
		m_turns = roundi(m_turns / 4.0) * 4
		_animate()


func is_turning() -> bool:
	return m_tween and m_tween.is_running()


## 방향은 그대로 두고 그만큼 기울여 보인다. 도는 중에는 무시한다.
func sway(angle: float) -> void:
	if not is_flat and not is_turning():
		rotation.y = _target_yaw() + angle


func set_flat(value: bool) -> void:
	is_flat = value
	_animate()


## 보드 전체가 UI 사이의 빈 곳에 들어오도록 크기와 중심을 맞춘다.
func fit() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var free: Vector2 = screen - Vector2(margin_left + margin_right, margin_top + margin_bottom)
	var pitch: float = absf(m_pivot.rotation.x)
	var board_width: float = Balance.GRID_SIZE * (1.0 if is_flat else sqrt(2.0)) + 0.4
	# 보드 뒤쪽 끝에 선 유닛의 머리부터 앞쪽 모서리의 밑동까지
	var top: float = board_width / 2.0 * sin(pitch) + (BoardView.LEVEL_HEIGHT * 2.0 + 1.3) * cos(pitch)
	var bottom: float = board_width / 2.0 * sin(pitch) + BoardView.BASE_DEPTH * cos(pitch)
	var units_per_pixel: float = maxf(board_width / free.x, (top + bottom) / free.y)
	camera.size = units_per_pixel * screen.y
	camera.h_offset = (margin_right - margin_left) * 0.5 * units_per_pixel
	camera.v_offset = (margin_top - margin_bottom) * 0.5 * units_per_pixel + (top - bottom) * 0.5


func _target_yaw() -> float:
	return PI / 4.0 + m_turns * PI / 2.0


func _animate() -> void:
	if m_tween:
		m_tween.kill()
	# 납작 뷰는 북쪽을 위로 둔다. 가장 가까운 방향으로 돌아간다.
	var yaw: float = roundf(rotation.y / TAU) * TAU if is_flat else _target_yaw()
	m_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	m_tween.tween_property(self, "rotation:y", yaw, rotate_time)
	m_tween.tween_property(m_pivot, "rotation:x", FLAT_PITCH if is_flat else ISO_PITCH, rotate_time)
	m_tween.tween_method(func(_progress: float) -> void: fit(), 0.0, 1.0, rotate_time)
	m_tween.finished.connect(turned.emit)
