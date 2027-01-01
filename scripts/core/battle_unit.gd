class_name BattleUnit
extends RefCounted
## 유닛 하나의 상태

const PLAYER_TYPES: Array[StringName] = [&"marksman", &"binder", &"sapper"]
const NAMES: Dictionary[StringName, String] = {
	&"marksman": "사수", &"binder": "포박병", &"sapper": "공병",
	&"melee": "근접", &"direct": "직사", &"arc": "곡사", &"charge": "돌진",
}

var id: int = 0
var type: StringName
var display_name: String
var is_player: bool = false
## 체력과 피해가 더 높은 적
var is_elite: bool = false
var cell: Vector2i
var hp: int = 0
var max_hp: int = 0
var has_moved: bool = false
var has_acted: bool = false
## 이 턴 번호까지 경직(이동·행동 불가)
var stunned_through: int = -1
## 이 턴 번호까지 속박(이동만 불가)
var bound_through: int = -1
var is_dead: bool = false
var death_cause: StringName
var intent: EnemyIntent


static func create(unit_id: int, unit_type: StringName, start: Vector2i, is_ally: bool, suffix: String = "", is_strong: bool = false) -> BattleUnit:
	var unit: BattleUnit = BattleUnit.new()
	unit.id = unit_id
	unit.type = unit_type
	unit.display_name = ("정예 " if is_strong else "") + NAMES[unit_type] + suffix
	unit.is_player = is_ally
	unit.is_elite = is_strong
	unit.cell = start
	unit.max_hp = Balance.PLAYER_HP if is_ally else Balance.ENEMY_HP[unit_type] + (Balance.ELITE_HP if is_strong else 0)
	unit.hp = unit.max_hp
	return unit


## 적이 한 번 때릴 때의 피해
func attack_damage() -> int:
	return Balance.ENEMY_DAMAGE[type] + (Balance.ELITE_DAMAGE if is_elite else 0)


func copy() -> BattleUnit:
	var unit: BattleUnit = BattleUnit.new()
	unit.id = id
	unit.type = type
	unit.display_name = display_name
	unit.is_player = is_player
	unit.is_elite = is_elite
	unit.cell = cell
	unit.hp = hp
	unit.max_hp = max_hp
	unit.has_moved = has_moved
	unit.has_acted = has_acted
	unit.stunned_through = stunned_through
	unit.bound_through = bound_through
	unit.is_dead = is_dead
	unit.death_cause = death_cause
	unit.intent = intent  # 만든 뒤 바뀌지 않으므로 함께 써도 된다
	return unit
