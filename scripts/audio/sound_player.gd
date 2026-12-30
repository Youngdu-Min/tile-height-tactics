class_name SoundPlayer
extends AudioStreamPlayer
## 효과음. 어떤 소리를 얼마나 크게 낼지는 SOUNDS 표만 고치면 된다. 파일 출처는 assets/sounds/CREDITS.txt

## 이름 → [파일 목록(하나를 무작위로), 음량 dB, 다시 나기까지 최소 간격 초, 파일에서 시작할 위치 초]
const SOUNDS: Dictionary[StringName, Array] = {
	&"step": [[preload("res://assets/sounds/item_stone_02.ogg"), preload("res://assets/sounds/item_stone_04.ogg")], -9.0, 0.1, 0.0],
	&"slide": [[preload("res://assets/sounds/item_stone_01.ogg")], -8.0, 0.35, 0.14],
	&"dash": [[preload("res://assets/sounds/bfh1_wood_hit_01.ogg")], -6.0, 0.08, 0.0],
	&"swing": [[preload("res://assets/sounds/blade_01.ogg"), preload("res://assets/sounds/blade_02.ogg"), preload("res://assets/sounds/blade_03.ogg")], -8.0, 0.1, 0.0],
	&"shoot": [[preload("res://assets/sounds/bfh1_misc_04.ogg")], -7.0, 0.1, 0.0],
	&"hit": [[preload("res://assets/sounds/bfh1_hit_06.ogg"), preload("res://assets/sounds/bfh1_hit_07.ogg"), preload("res://assets/sounds/bfh1_hit_08.ogg")], -4.0, 0.08, 0.0],
	&"collide": [[preload("res://assets/sounds/bfh1_hit_02.ogg")], -3.0, 0.1, 0.0],
	&"fall": [[preload("res://assets/sounds/spell_fire_07.ogg")], 3.0, 0.1, 0.1],
	&"die": [[preload("res://assets/sounds/creature_die_01.ogg")], -11.0, 0.1, 0.08],
	&"die_ally": [[preload("res://assets/sounds/creature_hurt_01.ogg")], -8.0, 0.1, 0.0],
	&"crash": [[preload("res://assets/sounds/bfh1_falling_04.ogg")], 3.0, 0.1, 0.0],
	&"drown": [[preload("res://assets/sounds/splash_08.ogg")], 3.0, 0.1, 0.0],
	&"bolt": [[preload("res://assets/sounds/thunder_3113.ogg")], -2.0, 0.12, 3.95],
	&"pour": [[preload("res://assets/sounds/splash_04.ogg")], -8.0, 0.3, 0.0],
	&"tsunami": [[preload("res://assets/sounds/splash_07.ogg")], 1.0, 1.2, 0.0],
	&"flood": [[preload("res://assets/sounds/splash_01.ogg")], 1.0, 0.5, 0.0],
	&"rise": [[preload("res://assets/sounds/stones_02.ogg")], -3.0, 0.15, 0.12],
	&"sink": [[preload("res://assets/sounds/stones_01.ogg")], -3.0, 0.15, 0.0],
	&"crack": [[preload("res://assets/sounds/bfh1_rock_breaking_03.ogg")], -3.0, 0.15, 0.0],
	&"collapse": [[preload("res://assets/sounds/bfh1_rock_falling_01.ogg")], 1.0, 0.15, 0.0],
	&"select": [[preload("res://assets/sounds/item_wood_02.ogg")], -5.0, 0.05, 0.0],
	&"card": [[preload("res://assets/sounds/book_01.ogg")], -4.0, 0.05, 0.0],
	&"end_turn": [[preload("res://assets/sounds/item_wood_01.ogg")], -7.0, 0.1, 0.0],
	&"win": [[preload("res://assets/sounds/item_coins_04.ogg")], 0.0, 1.0, 0.0],
	&"lose": [[preload("res://assets/sounds/bfh1_metal_falling_01.ogg")], -3.0, 1.0, 0.1],
}
const VOICES: int = 24
const PITCH_SPREAD: float = 0.05
## 한 행동에서 지형으로 잇따라 처치할 때마다 올라가는 음높이
const CHAIN_PITCH: float = 0.12

## 이름 → 마지막으로 낸 시각(밀리초). 칸마다 나오는 이벤트가 한꺼번에 겹치지 않게 한다.
var m_played_at: Dictionary[StringName, int] = {}
var m_terrain_kills: int = 0


func _ready() -> void:
	var polyphonic: AudioStreamPolyphonic = AudioStreamPolyphonic.new()
	polyphonic.polyphony = VOICES
	stream = polyphonic
	play()


## 새 행동의 재생을 시작할 때 부른다.
func begin_action() -> void:
	m_terrain_kills = 0


func play_sound(sound: StringName, pitch: float = 1.0) -> void:
	var entry: Array = SOUNDS[sound]
	var now: int = Time.get_ticks_msec()
	if m_played_at.has(sound) and now - m_played_at[sound] < entry[2] * 1000.0:
		return
	m_played_at[sound] = now
	var voices: AudioStreamPlaybackPolyphonic = get_stream_playback()
	voices.play_stream(entry[0].pick_random(), entry[3], entry[1], pitch * randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD))


## state 는 이 이벤트를 적용하기 직전의 상태다.
func play_event(event: BattleEvent, state: BattleState) -> void:
	match event.kind:
		BattleEvent.Kind.MOVE:
			play_sound(&"slide" if event.is_slide else &"dash" if event.is_dash else &"step")
		BattleEvent.Kind.FALL:
			play_sound(&"fall")
		BattleEvent.Kind.ATTACK:
			play_sound(&"shoot" if BoardView.RANGED_TYPES.has(state.units[event.unit_id].type) else &"swing")
		BattleEvent.Kind.DAMAGE:
			play_sound(&"hit")
		BattleEvent.Kind.COLLIDE:
			play_sound(&"collide")
		BattleEvent.Kind.DIE:
			_play_death(event, state.units[event.unit_id].is_player)
		BattleEvent.Kind.BOLT:
			play_sound(&"bolt")
		BattleEvent.Kind.WATER:
			play_sound(&"pour" if event.ring >= 0 else &"tsunami")
		BattleEvent.Kind.FLOOD:
			play_sound(&"flood")
		BattleEvent.Kind.HEIGHT:
			play_sound(&"rise" if event.value > state.height(event.cell) else &"sink")
		BattleEvent.Kind.TILE_HP:
			play_sound(&"crack")
		BattleEvent.Kind.COLLAPSE:
			play_sound(&"collapse")


## 지형으로 죽으면 떨어지거나 빠지는 소리를 겹쳐 가장 크게 낸다.
func _play_death(event: BattleEvent, is_player: bool) -> void:
	var pitch: float = 1.0
	if BattleState.ENVIRONMENT_CAUSES.has(event.cause):
		if not is_player:
			pitch += CHAIN_PITCH * m_terrain_kills
			m_terrain_kills += 1
		play_sound(&"drown" if event.cause == &"drown" else &"crash", pitch)
	play_sound(&"die_ally" if is_player else &"die", pitch)
