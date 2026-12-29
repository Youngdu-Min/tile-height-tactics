class_name BattleTimeline
extends RefCounted
## 이벤트 목록을 시간에 따라 재생한다. 판정은 이미 끝나 있고, 행동 직전의 복제본(display)에
## 이벤트를 하나씩 적용해 결과 상태로 수렴한다.

signal event_started(event: BattleEvent)

var display: BattleState
var clock: float = 0.0
var is_finished: bool = false
## 지금 재생 중인 이벤트들. 같은 물결 둘레와 잇따른 높이 변화는 한꺼번에 움직인다.
var batch: Array[BattleEvent] = []
var progress: float = 0.0

## 젖은 칸 → 젖기 시작한 시각, 해일이 흘러온 방향
var wet_times: Dictionary[Vector2i, float] = {}
var wet_directions: Dictionary[Vector2i, Vector2i] = {}
## 버킷을 부은 칸과 시각. 물결 앞면은 여기서부터 사각형으로 커진다.
var splash_cell: Vector2i
var splash_time: float = -1.0
var flash_times: Dictionary[Vector2i, float] = {}
var shake_times: Dictionary[int, float] = {}
var death_times: Dictionary[int, float] = {}

var m_events: Array[BattleEvent] = []
var m_next_index: int = 0
var m_batch_start: float = 0.0
var m_batch_duration: float = 0.0


func _init(before: BattleState, events: Array[BattleEvent]) -> void:
	display = before
	m_events = events


func start() -> void:
	_begin_batch()


func advance(delta: float) -> void:
	clock += delta
	progress = minf(1.0, (clock - m_batch_start) / m_batch_duration)
	if progress >= 1.0:
		_finish_batch()
		_begin_batch()


## 높이가 바뀌는 중인 칸은 사이값을 돌려준다.
func level_of(cell: Vector2i) -> float:
	for event: BattleEvent in batch:
		if event.kind == BattleEvent.Kind.HEIGHT and event.cell == cell:
			return lerpf(display.height(cell), event.value, smoothstep(0.0, 1.0, progress))
	return display.height(cell)


func flood_level() -> float:
	if not batch.is_empty() and batch[0].kind == BattleEvent.Kind.FLOOD:
		return lerpf(display.flood_level, batch[0].value, progress)
	return display.flood_level


## 그 유닛이 지금 움직이는 중이면 그 이벤트, 아니면 null
func move_event_of(unit_id: int) -> BattleEvent:
	if batch.is_empty() or batch[0].unit_id != unit_id:
		return null
	return batch[0] if batch[0].kind in [BattleEvent.Kind.MOVE, BattleEvent.Kind.FALL] else null


func _begin_batch() -> void:
	while m_next_index < m_events.size():
		batch = _collect_batch()
		m_batch_start = clock
		m_batch_duration = _duration_of(batch[0])
		progress = 0.0
		for event: BattleEvent in batch:
			_mark_times(event)
			event_started.emit(event)
		if m_batch_duration > 0.0:
			return
		_finish_batch()
	batch = []
	is_finished = true


func _collect_batch() -> Array[BattleEvent]:
	var first: BattleEvent = m_events[m_next_index]
	var events: Array[BattleEvent] = [first]
	for index: int in range(m_next_index + 1, m_events.size()):
		var event: BattleEvent = m_events[index]
		var is_same_ring: bool = first.kind == BattleEvent.Kind.WATER and first.ring >= 0 and event.ring == first.ring
		var is_other_tile: bool = first.kind == BattleEvent.Kind.HEIGHT \
			and events.all(func(other: BattleEvent) -> bool: return other.cell != event.cell)
		if event.kind != first.kind or not (is_same_ring or is_other_tile):
			break
		events.append(event)
	return events


func _finish_batch() -> void:
	for event: BattleEvent in batch:
		_apply(event)
	m_next_index += batch.size()


func _mark_times(event: BattleEvent) -> void:
	match event.kind:
		BattleEvent.Kind.ATTACK:
			display.units[event.unit_id].intent = null  # 실행한 예고는 보드에서 지운다
		BattleEvent.Kind.MOVE:
			if not event.is_slide:
				display.units[event.unit_id].intent = null
		BattleEvent.Kind.WATER:
			wet_times[event.cell] = clock
			wet_directions[event.cell] = event.direction
			if event.ring == 0:
				wet_times.clear()
				wet_times[event.cell] = clock
				splash_cell = event.cell
				splash_time = clock
		BattleEvent.Kind.COLLIDE:
			shake_times[event.unit_id] = clock
			shake_times[event.other_id] = clock
		BattleEvent.Kind.DAMAGE:
			shake_times[event.unit_id] = clock
		BattleEvent.Kind.DIE:
			death_times[event.unit_id] = clock
		BattleEvent.Kind.BOLT, BattleEvent.Kind.COLLAPSE:
			flash_times[event.cell] = clock


func _apply(event: BattleEvent) -> void:
	match event.kind:
		BattleEvent.Kind.MOVE, BattleEvent.Kind.FALL:
			display.units[event.unit_id].cell = event.cell
		BattleEvent.Kind.DAMAGE:
			display.units[event.unit_id].hp = event.value
		BattleEvent.Kind.DIE:
			display.units[event.unit_id].is_dead = true
		BattleEvent.Kind.HEIGHT:
			display.heights[BattleState.index_of(event.cell)] = event.value
		BattleEvent.Kind.TILE_HP, BattleEvent.Kind.COLLAPSE:
			display.tile_hps[BattleState.index_of(event.cell)] = event.value
		BattleEvent.Kind.FLOOD:
			display.flood_level = event.value


func _duration_of(event: BattleEvent) -> float:
	match event.kind:
		BattleEvent.Kind.MOVE:
			return Balance.TIME_DASH if event.is_dash else Balance.TIME_STEP
		BattleEvent.Kind.FALL:
			return Balance.TIME_FALL
		BattleEvent.Kind.WATER:
			return Balance.TIME_RING if event.ring >= 0 else Balance.TIME_WATER
		BattleEvent.Kind.COLLIDE:
			return Balance.TIME_HIT
		BattleEvent.Kind.DIE:
			return Balance.TIME_DIE
		BattleEvent.Kind.BOLT:
			return Balance.TIME_BOLT
		BattleEvent.Kind.HEIGHT, BattleEvent.Kind.COLLAPSE:
			return Balance.TIME_TILE
		BattleEvent.Kind.FLOOD:
			return Balance.TIME_TILE * 2.0
		BattleEvent.Kind.ATTACK:
			return Balance.TIME_ATTACK
	return 0.0
