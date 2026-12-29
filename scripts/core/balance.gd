class_name Balance
extends RefCounted
## 모든 수치는 여기서만 나온다. 고치고 다시 실행하면 규칙·프리뷰·도움말에 함께 반영된다.

const GRID_SIZE: int = 8
const MAX_HEIGHT: int = 3
const TILE_HP: int = 3
const ENERGY_PER_TURN: int = 3
## 이 높이차 이상 떨어지면 즉사
const FALL_KILL_HEIGHT: int = 2
## 붕괴 시 인접 4타일이 잃는 내구
const COLLAPSE_SPREAD: int = 1
const COLLAPSE_CHAIN_MAX: int = 3
const KNOCKBACK_CHAIN_MAX: int = 3
const COLLISION_DAMAGE: int = 1
## 쏘는 쪽보다 이만큼 이상 높은 타일이 사선을 막는다
const LOS_BLOCK_HEIGHT: int = 1

const WATER_COST_DOWN: int = 1
const WATER_COST_FLAT: int = 2
const FLOOD_INTERVAL: int = 2
const FLOOD_MAX: int = 1

const PLAYER_HP: int = 8
const PLAYER_MOVE: int = 3

const MARKSMAN_RANGE: int = 4
const MARKSMAN_DAMAGE: int = 2
const STRIKE_DAMAGE: int = 2
const BINDER_DAMAGE: int = 1
const BINDER_TURNS: int = 1
const SAPPER_DAMAGE: int = 1
const SAPPER_PUSH: int = 1
const SAPPER_HEIGHT: int = 1

const ENEMY_HP: Dictionary[StringName, int] = {&"melee": 3, &"direct": 2, &"arc": 2, &"charge": 4}
const ENEMY_MOVE: Dictionary[StringName, int] = {&"melee": 2, &"direct": 1, &"arc": 1, &"charge": 2}
const ENEMY_DAMAGE: Dictionary[StringName, int] = {&"melee": 2, &"direct": 2, &"arc": 2, &"charge": 3}
const DIRECT_RANGE: int = 4
const ARC_RANGE: int = 5
const CHARGE_DISTANCE: int = 5
const CHARGE_TILE_DAMAGE: int = 2
const CHARGE_KNOCKBACK: int = 1

const CARD_COST: Dictionary[StringName, int] = {
	&"raise": 0, &"lower": 0, &"shift": 0, &"bolt": 2, &"boltII": 3, &"chainBolt": 3,
	&"bucket": 2, &"tsunami": 3, &"quake1": 2, &"quake2": 3,
}
const HAND_SIZE: int = 5
const DECK_SEED: int = 20261120

const BOLT_DAMAGE: int = 4
const BOLT_JUMP_DAMAGE: int = 2
const BOLT_TILE_DAMAGE: int = 1
const CHAIN_BOLT_DAMAGE: int = 3
const CHAIN_BOLT_TARGETS: int = 3
const BUCKET_SIZE: int = 3
const TSUNAMI_VOLUME: int = 16
const QUAKE1_SIZE: int = 3
const QUAKE1_TILE_DAMAGE: int = 1
const QUAKE2_SIZE: int = 5
const QUAKE2_TILE_DAMAGE: int = 2
const QUAKE2_STUN: int = 1

## 남은 내구 비율이 이 이하이면 갈라짐 1/2/3단계. 내구 1은 언제나 4단계다.
const CRACK_STEPS: Array[float] = [0.75, 0.50, 0.25]

const GOAL_ENVIRONMENT_KILLS: float = 0.50
const GOAL_TERRAIN_TURNS: float = 0.30
const GOAL_KILLS_PER_TURN: float = 1.0

## 연출 시간(초). 판정과 무관하다.
const TIME_STEP: float = 0.17
const TIME_DASH: float = 0.09
const TIME_FALL: float = 0.34
const TIME_WATER: float = 0.045
## 버킷 물결 앞면이 칸 하나를 지나는 시간. 밀림이 시작되는 박자와 같다.
const TIME_RING: float = 0.12
const TIME_HIT: float = 0.18
const TIME_DIE: float = 0.42
const TIME_BOLT: float = 0.24
const TIME_TILE: float = 0.22
const TIME_ATTACK: float = 0.42
const TIME_ROTATE: float = 0.25


static func crack_stage(tile_hp: int) -> int:
	if tile_hp >= TILE_HP:
		return 0
	if tile_hp <= 1:
		return 4
	var ratio: float = float(tile_hp) / TILE_HP
	if ratio <= CRACK_STEPS[2]:
		return 3
	if ratio <= CRACK_STEPS[1]:
		return 2
	return 1 if ratio <= CRACK_STEPS[0] else 0


## 도움말 문장의 {이름} 자리에 들어가는 값
static func help_values() -> Dictionary:
	return {
		"player_move": PLAYER_MOVE, "marksman_range": MARKSMAN_RANGE, "marksman_damage": MARKSMAN_DAMAGE,
		"strike_damage": STRIKE_DAMAGE, "binder_damage": BINDER_DAMAGE, "binder_turns": BINDER_TURNS, "sapper_damage": SAPPER_DAMAGE,
		"sapper_push": SAPPER_PUSH, "sapper_height": SAPPER_HEIGHT, "fall": FALL_KILL_HEIGHT,
		"collision": COLLISION_DAMAGE, "los": LOS_BLOCK_HEIGHT, "max_height": MAX_HEIGHT, "tile_hp": TILE_HP,
		"bolt_damage": BOLT_DAMAGE, "bolt_tile": BOLT_TILE_DAMAGE, "bolt_jump": BOLT_JUMP_DAMAGE,
		"chain_targets": CHAIN_BOLT_TARGETS, "chain_damage": CHAIN_BOLT_DAMAGE, "bucket_size": BUCKET_SIZE,
		"tsunami_volume": TSUNAMI_VOLUME, "quake1_size": QUAKE1_SIZE, "quake1_tile": QUAKE1_TILE_DAMAGE,
		"quake2_size": QUAKE2_SIZE, "quake2_tile": QUAKE2_TILE_DAMAGE, "quake2_stun": QUAKE2_STUN,
		"spread": COLLAPSE_SPREAD, "collapse_chain": COLLAPSE_CHAIN_MAX, "knock_chain": KNOCKBACK_CHAIN_MAX,
		"water_down": WATER_COST_DOWN, "water_flat": WATER_COST_FLAT, "flood_interval": FLOOD_INTERVAL,
		"flood_max": FLOOD_MAX, "energy": ENERGY_PER_TURN, "hand": HAND_SIZE,
		"melee_hp": ENEMY_HP[&"melee"], "melee_move": ENEMY_MOVE[&"melee"], "melee_damage": ENEMY_DAMAGE[&"melee"],
		"direct_hp": ENEMY_HP[&"direct"], "direct_move": ENEMY_MOVE[&"direct"], "direct_damage": ENEMY_DAMAGE[&"direct"],
		"direct_range": DIRECT_RANGE, "arc_hp": ENEMY_HP[&"arc"], "arc_move": ENEMY_MOVE[&"arc"],
		"arc_damage": ENEMY_DAMAGE[&"arc"], "arc_range": ARC_RANGE, "charge_hp": ENEMY_HP[&"charge"],
		"charge_move": ENEMY_MOVE[&"charge"], "charge_damage": ENEMY_DAMAGE[&"charge"],
		"charge_distance": CHARGE_DISTANCE, "charge_push": CHARGE_KNOCKBACK, "charge_tile": CHARGE_TILE_DAMAGE,
	}
