class_name Movement
extends RefCounted
## 이동 범위. 높이차 1 이하만 걷고, 아군만 2 이상을 기어오른다(오르면 그 턴 이동 끝).

class Step:
	extends RefCounted
	var cell: Vector2i
	var cost: int = 0
	var is_climb: bool = false
	var previous: Step


static func can_move(state: BattleState, unit: BattleUnit) -> bool:
	return state.phase == BattleState.Phase.PLAYER and not unit.is_dead and not unit.has_moved \
		and not unit.has_acted and not state.is_stunned(unit) and not state.is_bound(unit)


## 닿는 칸 → Step. 제자리(cost 0)도 들어 있다.
static func reach(state: BattleState, unit: BattleUnit, move: int) -> Dictionary[Vector2i, Step]:
	var steps: Dictionary[Vector2i, Step] = {}
	var start: Step = Step.new()
	start.cell = unit.cell
	steps[unit.cell] = start
	var queue: Array[Step] = [start]
	while not queue.is_empty():
		var current: Step = queue.pop_front()
		if current.is_climb or current.cost >= move:
			continue
		for direction: Vector2i in BattleState.DIRECTIONS:
			var next: Vector2i = current.cell + direction
			if not BattleState.is_inside(next) or state.unit_at(next) or state.is_flooded(next):
				continue
			var rise: int = state.height(next) - state.height(current.cell)
			var is_climb: bool = rise > 1
			if absi(rise) > 1 and not (is_climb and unit.is_player):
				continue
			if steps.has(next) and not (steps[next].is_climb and not is_climb):
				continue
			var step: Step = Step.new()
			step.cell = next
			step.cost = current.cost + 1
			step.is_climb = is_climb
			step.previous = current
			steps[next] = step
			queue.append(step)
	return steps


## 출발 칸부터 도착 칸까지
static func path_to(goal: Step) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var step: Step = goal
	while step:
		path.push_front(step.cell)
		step = step.previous
	return path


static func walk(state: BattleState, unit: BattleUnit, goal: Step) -> void:
	var path: Array[Vector2i] = path_to(goal)
	for index: int in range(1, path.size()):
		state.events.append(BattleEvent.move(unit.id, path[index - 1], path[index]))
	unit.cell = goal.cell
