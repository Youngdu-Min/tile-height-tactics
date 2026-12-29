class_name EnemyIntent
extends RefCounted
## 적이 다음 턴에 '지금 서 있는 자리에서' 할 공격

var is_charge: bool = false
## 공격할 칸 (돌진이 아닐 때)
var target: Vector2i
## 돌진 방향
var direction: Vector2i


static func attack(target_cell: Vector2i) -> EnemyIntent:
	var intent: EnemyIntent = EnemyIntent.new()
	intent.target = target_cell
	return intent


static func charge(charge_direction: Vector2i) -> EnemyIntent:
	var intent: EnemyIntent = EnemyIntent.new()
	intent.is_charge = true
	intent.direction = charge_direction
	return intent
