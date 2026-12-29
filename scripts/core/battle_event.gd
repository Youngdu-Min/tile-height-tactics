class_name BattleEvent
extends RefCounted
## 규칙이 결과와 함께 남기는 '무슨 일이 어떤 순서로 일어났는지'. 연출은 이 목록만 재생한다.

enum Kind { MOVE, FALL, WATER, COLLIDE, DAMAGE, DIE, BOLT, HEIGHT, TILE_HP, COLLAPSE, FLOOD, ATTACK }

var kind: Kind
var unit_id: int = -1
var other_id: int = -1
var cell: Vector2i
var from_cell: Vector2i
## 피해량, 바뀐 높이·내구, 수위
var value: int = 0
## 버킷 물결의 둘레 번호. 해일은 -1
var ring: int = -1
## 해일이 흘러온 방향, 밀려난 방향
var direction: Vector2i
var cause: StringName
var is_slide: bool = false
var is_dash: bool = false


static func create(event_kind: Kind, event_cell: Vector2i, event_unit: int = -1, event_value: int = 0) -> BattleEvent:
	var event: BattleEvent = BattleEvent.new()
	event.kind = event_kind
	event.cell = event_cell
	event.unit_id = event_unit
	event.value = event_value
	return event


static func move(unit: int, from: Vector2i, to: Vector2i, fatal: bool = false, slide: bool = false) -> BattleEvent:
	var event: BattleEvent = create(Kind.FALL if fatal else Kind.MOVE, to, unit)
	event.from_cell = from
	event.is_slide = slide
	return event
