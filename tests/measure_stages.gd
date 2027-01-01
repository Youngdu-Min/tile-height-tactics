extends SceneTree
## 스테이지별 난이도 측정. 규칙만 실행하고 화면은 쓰지 않는다.
## 실행: godot --headless --path . -s res://tests/measure_stages.gd -- <스테이지 번호 1~9> <판 수>
## 봇의 종류는 battle_bot.gd 에 있다.

const BattleBot = preload("res://tests/battle_bot.gd")
const CappedBattle = preload("res://tests/capped_battle.gd")
const MODES: Array[String] = ["random", "weapons", "cards", "cards_only"]
const RANDOM_GAMES_PER_GAME: int = 20


func _init() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var stage_index: int = int(arguments[0]) - 1
	var game_count: int = int(arguments[1])
	var bot: BattleBot = BattleBot.new()
	for mode: String in MODES:
		var games: int = game_count * (RANDOM_GAMES_PER_GAME if mode == "random" else 1)
		var wins: int = 0
		var turns: int = 0
		var lost_hp: int = 0
		var kills: int = 0
		var environment_kills: int = 0
		for game: int in games:
			seed(1000 * stage_index + game)
			var battle: Battle = CappedBattle.new(stage_index, BattleBot.TURN_CAP)
			bot.play_out(battle, mode)
			var metrics: Dictionary = battle.metrics()
			kills += metrics.kills
			environment_kills += metrics.environment_kills
			if battle.state.is_won:
				wins += 1
				turns += battle.state.turn
				for unit: BattleUnit in battle.state.units:
					if unit.is_player:
						lost_hp += unit.max_hp - unit.hp
		print("%d %s games=%d wins=%d avg_turn=%.1f avg_lost_hp=%.1f kills=%d env=%d first_turn_choices=%d" % [
			stage_index + 1, mode, games, wins, float(turns) / maxi(wins, 1), float(lost_hp) / maxi(wins, 1),
			kills, environment_kills, bot.plans(Battle.new(stage_index).state, true, true, false).size()])
	quit()
