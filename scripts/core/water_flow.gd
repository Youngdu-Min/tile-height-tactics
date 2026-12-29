class_name WaterFlow
extends RefCounted
## 물은 피해를 주지 않고 유닛을 민다. 버킷은 퍼지고 해일은 직진한다.

## 부은 칸을 중심으로 퍼진다. 중심의 유닛은 그대로고, 덮인 유닛은 중심 반대로 물 밖까지 밀린다.
static func splash(state: BattleState, center: Vector2i) -> void:
	var radius: int = floori(Balance.BUCKET_SIZE / 2.0)
	var covered: Array[Vector2i] = []
	for row: int in range(center.y - radius, center.y + radius + 1):
		for column: int in range(center.x - radius, center.x + radius + 1):
			var cell: Vector2i = Vector2i(column, row)
			if BattleState.is_inside(cell) and state.height(cell) <= state.height(center):  # 물은 위로 못 올라간다
				covered.append(cell)
	state.wet_cells = covered
	for ring: int in radius + 1:
		for cell: Vector2i in covered:
			if _ring_of(cell, center) == ring:
				var event: BattleEvent = BattleEvent.create(BattleEvent.Kind.WATER, cell)
				event.ring = ring
				state.events.append(event)
	var pushed: Array[BattleUnit] = []
	for ring: int in range(radius, 0, -1):  # 바깥 둘레부터 줄지어 밀린다
		for cell: Vector2i in covered:
			var unit: BattleUnit = state.unit_at(cell)
			if unit and _ring_of(cell, center) == ring:
				pushed.append(unit)
	for unit: BattleUnit in pushed:
		var push: Vector2i = (unit.cell - center).sign()
		for step: int in Balance.BUCKET_SIZE:
			var next: Vector2i = unit.cell + push
			if unit.is_dead or not covered.has(unit.cell):
				break
			if not BattleState.is_inside(next) or state.height(next) > state.height(unit.cell):
				break
			var blocker: BattleUnit = state.unit_at(next)
			if blocker:
				state.collide(unit, blocker)
				break
			state.slide(unit, next, push)


## 가장자리 한 칸에서 반대편으로 흐르는 물줄기. 위의 유닛은 물이 멈추는 곳까지 떠내려간다.
static func stream(state: BattleState, start: Vector2i, direction: Vector2i) -> void:
	var path: Array[Vector2i] = _stream_path(state, start, direction)
	for cell: Vector2i in path:
		state.touch(cell)
		var event: BattleEvent = BattleEvent.create(BattleEvent.Kind.WATER, cell)
		event.direction = direction
		state.events.append(event)
	var riders: Array[BattleUnit] = []
	for index: int in range(path.size() - 1, -1, -1):  # 앞선 유닛부터. 막히면 뒤가 와서 부딪힌다
		var rider: BattleUnit = state.unit_at(path[index])
		if rider:
			riders.append(rider)
	for rider: BattleUnit in riders:
		for index: int in range(path.find(rider.cell), path.size() - 1):
			if rider.is_dead:
				break
			var blocker: BattleUnit = state.unit_at(path[index + 1])
			if blocker:
				state.collide(rider, blocker)
				break
			state.slide(rider, path[index + 1], direction)


## 가장자리 칸 → 해일이 나아가는 방향. 가장자리가 아니면 ZERO
static func edge_direction(cell: Vector2i) -> Vector2i:
	var last: int = Balance.GRID_SIZE - 1
	if cell.y == 0:
		return Vector2i.DOWN
	if cell.y == last:
		return Vector2i.UP
	if cell.x == 0:
		return Vector2i.RIGHT
	return Vector2i.LEFT if cell.x == last else Vector2i.ZERO


## 거리는 지형이 정한다. 내리막은 물을 적게, 평지는 많이 쓰고 오르막에서 멈춘다.
static func _stream_path(state: BattleState, start: Vector2i, direction: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = [start]
	var volume: int = Balance.TSUNAMI_VOLUME
	var current: Vector2i = start
	while true:
		var next: Vector2i = current + direction
		if not BattleState.is_inside(next) or state.height(next) > state.height(current):
			break
		var cost: int = Balance.WATER_COST_DOWN if state.height(next) < state.height(current) else Balance.WATER_COST_FLAT
		if volume < cost:
			break
		volume -= cost
		current = next
		path.append(current)
	return path


static func _ring_of(cell: Vector2i, center: Vector2i) -> int:
	return maxi(absi(cell.x - center.x), absi(cell.y - center.y))
