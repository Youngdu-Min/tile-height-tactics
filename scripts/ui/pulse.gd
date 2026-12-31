class_name Pulse
extends RefCounted
## UI 하나를 키우며 밝혔다가 되돌린다. 값이 바뀐 곳으로 눈을 끌 때 쓴다.

const TIME_UP: float = 0.16
const TIME_DOWN: float = 0.26
const BRIGHT: Color = Color(1.6, 1.6, 1.6)


## 이미 뛰는 중이면 처음부터 다시 한다. on_peak 는 처음 가장 커진 순간에 불린다.
static func play(control: Control, zoom: float = 1.35, count: int = 1, delay: float = 0.0, on_peak: Callable = Callable()) -> void:
	stop(control)
	control.pivot_offset = control.size / 2.0
	var tween: Tween = control.create_tween().set_trans(Tween.TRANS_QUAD)
	control.set_meta(&"pulse", tween)
	tween.tween_interval(delay)
	for index: int in count:
		tween.tween_property(control, "scale", Vector2.ONE * zoom, TIME_UP).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(control, "modulate", BRIGHT, TIME_UP)
		if index == 0 and on_peak.is_valid():
			tween.tween_callback(on_peak)
		tween.tween_property(control, "scale", Vector2.ONE, TIME_DOWN).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(control, "modulate", Color.WHITE, TIME_DOWN)


static func stop(control: Control) -> void:
	if control.has_meta(&"pulse"):
		var tween: Tween = control.get_meta(&"pulse") as Tween
		if tween:
			tween.kill()
		control.remove_meta(&"pulse")
	control.scale = Vector2.ONE
	control.rotation = 0.0
	control.modulate = Color.WHITE


## 좌우로 까닥인다.
static func nudge(control: Control, delay: float = 0.0) -> void:
	stop(control)
	control.pivot_offset = control.size / 2.0
	var tween: Tween = control.create_tween().set_trans(Tween.TRANS_SINE)
	control.set_meta(&"pulse", tween)
	tween.tween_interval(delay)
	tween.tween_property(control, "scale", Vector2.ONE * 1.25, 0.15)
	for angle: float in [0.22, -0.22, 0.22, -0.22, 0.0]:
		tween.tween_property(control, "rotation", angle, 0.13)
	tween.tween_property(control, "scale", Vector2.ONE, 0.2)
