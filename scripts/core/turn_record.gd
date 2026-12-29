class_name TurnRecord
extends RefCounted
## 한 턴의 계측 기록

var turn: int = 0
var actions: Array[String] = []
var has_terrain: bool = false
var kill_names: Array[String] = []
var kill_causes: Array[StringName] = []
var chain: int = 0


func copy() -> TurnRecord:
	var record: TurnRecord = TurnRecord.new()
	record.turn = turn
	record.actions = actions.duplicate()
	record.has_terrain = has_terrain
	record.kill_names = kill_names.duplicate()
	record.kill_causes = kill_causes.duplicate()
	record.chain = chain
	return record
