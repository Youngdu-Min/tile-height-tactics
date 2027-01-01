extends SceneTree
## 판 파일을 넣으면 판마다 풀 수 있는지와 난이도 신호를 알려 준다. 규칙만 실행하고 화면은 쓰지 않는다.
## 실행: godot --headless --path . -s res://tests/check_boards.gd -- <판 파일> [패 순서 수, 기본 10]
## 판 파일은 data/stages.json 과 같은 형식의 판 하나({...}) 또는 목록([...])이다.
## 판마다 읽을 한 줄과 RESULT {json} 한 줄을 낸다.
## 결과는 판의 순서와 무관하므로, 오래 걸리면 파일을 나눠 동시에 돌려도 된다.

const BattleBot = preload("res://tests/battle_bot.gd")
const CappedBattle = preload("res://tests/capped_battle.gd")

const BROKEN: String = "판 오류"
const UNSOLVED: String = "풀이 못 찾음"
const REJECTED: String = "버림"
const USABLE: String = "쓸 만함"

const FIRST_SEED: int = 5000
const DEFAULT_SEED_COUNT: int = 10
const RANDOM_GAMES: int = 200
const RETRY_COUNT: int = 20
const RETRY_JITTER: float = 20.0
const NORMAL_JITTER: float = 2.0
## Battle 은 같은 종류의 적 이름에 A, B 만 붙인다.
const SAME_ENEMY_MAX: int = 2
## 전투에 쓰이는 항목. name, note 같은 화면용 항목은 없어도 된다.
const REQUIRED: Dictionary[String, int] = {
	"deck": TYPE_DICTIONARY, "flood": TYPE_BOOL, "heights": TYPE_ARRAY,
	"cracks": TYPE_ARRAY, "players": TYPE_DICTIONARY, "enemies": TYPE_ARRAY,
}

var m_bot: BattleBot = BattleBot.new()


func _init() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var seed_count: int = int(arguments[1]) if arguments.size() > 1 else DEFAULT_SEED_COUNT
	if arguments.is_empty() or seed_count < 1:
		print("사용법: -- <판 파일> [패 순서 수]")
		quit(1)
		return
	var json: JSON = JSON.new()
	if not FileAccess.file_exists(arguments[0]):
		print("파일 없음: ", arguments[0])
		quit(1)
		return
	if json.parse(FileAccess.get_file_as_string(arguments[0])) != OK:
		print("JSON 오류: %d번째 줄, %s" % [json.get_error_line() + 1, json.get_error_message()])
		quit(1)
		return
	var boards: Array = json.data if json.data is Array else [json.data]
	for index: int in boards.size():
		var board: Variant = boards[index]
		var result: Dictionary = {"index": index + 1, "name": "판 %d" % (index + 1)}
		if board is Dictionary and board.get("name") is String:
			result.name = board.name
		var errors: Array[String] = _find_errors(board)
		if errors.is_empty():
			_measure(board, seed_count, result)
		else:
			result.verdict = BROKEN
			result.reasons = errors
		_report(result)
	quit()


# ---- 판 오류

func _find_errors(board: Variant) -> Array[String]:
	if board is not Dictionary:
		return ["판이 {...} 형식이 아님"]
	var errors: Array[String] = []
	for key: String in REQUIRED:
		if not board.has(key):
			errors.append("%s 없음" % key)
		elif typeof(board[key]) != REQUIRED[key]:
			errors.append("%s 형식이 다름" % key)
	if not errors.is_empty():
		return errors
	_check_heights(board.heights, errors)
	for crack: Variant in board.cracks:
		if not _is_cell(crack, 0) or crack.size() != 3 or not _is_whole(crack[2], 1, Balance.TILE_HP):
			errors.append("균열 %s 이 [x, y, 내구 1~%d] 가 아님" % [crack, Balance.TILE_HP])
	for card_id: String in board.deck:
		if not CardRules.ALL.has(StringName(card_id)):
			errors.append("모르는 카드 %s" % card_id)
		elif not _is_whole(board.deck[card_id], 0, 99):
			errors.append("카드 %s 의 장수가 정수가 아님" % card_id)
	_check_units(board, errors)
	return errors


func _check_heights(rows: Array, errors: Array[String]) -> void:
	if rows.size() != Balance.GRID_SIZE:
		errors.append("높이가 %d줄 (%d줄이어야 함)" % [rows.size(), Balance.GRID_SIZE])
	for y: int in rows.size():
		if rows[y] is not Array or rows[y].size() != Balance.GRID_SIZE:
			errors.append("높이 %d번째 줄이 %d칸이 아님" % [y + 1, Balance.GRID_SIZE])
			continue
		for x: int in Balance.GRID_SIZE:
			if not _is_whole(rows[y][x], 0, Balance.MAX_HEIGHT):
				errors.append("(%d, %d) 높이 %s 가 0~%d 밖" % [x, y, rows[y][x], Balance.MAX_HEIGHT])


func _check_units(board: Dictionary, errors: Array[String]) -> void:
	if board.players.is_empty():
		errors.append("아군이 없음")
	if board.enemies.is_empty():
		errors.append("적이 없음")
	var owners: Dictionary[Vector2i, String] = {}
	for type: String in board.players:
		if not BattleUnit.PLAYER_TYPES.has(StringName(type)):
			errors.append("모르는 아군 %s" % type)
		_check_unit_cell(type, board.players[type], 0, owners, errors)
	var counts: Dictionary[String, int] = {}
	for enemy: Variant in board.enemies:
		if enemy is not Array or enemy.is_empty() or enemy[0] is not String:
			errors.append("적 %s 이 [종류, x, y] 또는 [종류, x, y, \"elite\"] 가 아님" % [enemy])
			continue
		var type: String = enemy[0]
		counts[type] = counts.get(type, 0) + 1
		if not Balance.ENEMY_HP.has(StringName(type)):
			errors.append("모르는 적 %s" % type)
		if enemy.size() == 4 and enemy[3] is String and enemy[3] == StageCatalog.ELITE:
			enemy = enemy.slice(0, 3)
		_check_unit_cell(type, enemy, 1, owners, errors)
	for type: String in counts:
		if counts[type] > SAME_ENEMY_MAX:
			errors.append("같은 적 %s 가 %d기 (%d기까지)" % [type, counts[type], SAME_ENEMY_MAX])


func _check_unit_cell(type: String, values: Variant, offset: int, owners: Dictionary[Vector2i, String], errors: Array[String]) -> void:
	if not _is_cell(values, offset) or values.size() != offset + 2:
		errors.append("%s 의 자리 %s 가 보드 밖이거나 [x, y] 가 아님" % [type, values])
		return
	var cell: Vector2i = Vector2i(int(values[offset]), int(values[offset + 1]))
	if owners.has(cell):
		errors.append("%s 와 %s 가 (%d, %d)에 겹침" % [owners[cell], type, cell.x, cell.y])
	owners[cell] = type


## values 의 offset 번째부터 두 값이 보드 안의 칸인가
func _is_cell(values: Variant, offset: int) -> bool:
	return values is Array and values.size() >= offset + 2 \
		and _is_whole(values[offset], 0, Balance.GRID_SIZE - 1) and _is_whole(values[offset + 1], 0, Balance.GRID_SIZE - 1)


## JSON 의 수는 모두 float 로 읽힌다.
func _is_whole(value: Variant, low: int, high: int) -> bool:
	return value is float and value == floorf(value) and value >= low and value <= high


# ---- 측정

func _measure(board: Dictionary, seed_count: int, result: Dictionary) -> void:
	var random_wins: int = 0
	for game: int in RANDOM_GAMES:
		random_wins += int(_play(board, "random", FIRST_SEED + game % seed_count, game).state.is_won)
	var weapon_wins: int = 0
	var card_wins: int = 0
	var both_wins: int = 0
	var retried_wins: int = 0
	var unsolved_seeds: Array[int] = []
	var turns: int = 0
	var lost_hp: int = 0
	var kills: int = 0
	var environment_kills: int = 0
	var choices: int = 0
	for deck_seed: int in range(FIRST_SEED, FIRST_SEED + seed_count):
		choices += m_bot.plans(_new_battle(board, deck_seed).state, true, true, false).size()
		weapon_wins += int(_play(board, "weapons", deck_seed, deck_seed).state.is_won)
		card_wins += int(_play(board, "cards_only", deck_seed, deck_seed).state.is_won)
		var battle: Battle = _play(board, "cards", deck_seed, deck_seed)
		if battle.state.is_won:
			both_wins += 1
		else:
			battle = _retry(board, deck_seed)
			if battle == null:
				unsolved_seeds.append(deck_seed)
				continue
			retried_wins += 1
		var metrics: Dictionary = battle.metrics()
		turns += battle.state.turn
		kills += metrics.kills
		environment_kills += metrics.environment_kills
		for unit: BattleUnit in battle.state.units:
			if unit.is_player:
				lost_hp += unit.max_hp - unit.hp
	var solved: int = both_wins + retried_wins
	result.seeds = seed_count
	result.random_win_rate = snappedf(float(random_wins) / RANDOM_GAMES, 0.001)
	result.weapons_wins = weapon_wins
	result.cards_only_wins = card_wins
	result.both_wins = both_wins
	result.retried_wins = retried_wins
	result.unsolved_seeds = unsolved_seeds
	result.turn_cap = BattleBot.TURN_CAP
	# 아래 셋은 이긴 판(다시 시도 포함)의 평균이다. 이긴 판이 없으면 null.
	result.avg_turn = snappedf(float(turns) / solved, 0.01) if solved > 0 else null
	result.avg_lost_hp = snappedf(float(lost_hp) / solved, 0.01) if solved > 0 else null
	result.environment_rate = snappedf(float(environment_kills) / kills, 0.001) if kills > 0 else null
	result.first_turn_choices = roundi(float(choices) / seed_count)
	_judge(result)


func _judge(result: Dictionary) -> void:
	var reasons: Array[String] = []
	if not result.unsolved_seeds.is_empty():
		result.verdict = UNSOLVED
		reasons.append("못 이긴 패 시드 %s" % ", ".join(result.unsolved_seeds))
	elif result.weapons_wins > 0 or result.cards_only_wins > 0:
		result.verdict = REJECTED
		if result.weapons_wins > 0:
			reasons.append("유닛만으로 %d/%d승" % [result.weapons_wins, result.seeds])
		if result.cards_only_wins > 0:
			reasons.append("권능만으로 %d/%d승" % [result.cards_only_wins, result.seeds])
	else:
		result.verdict = USABLE
	result.reasons = reasons


## 봇이 약해서 진 것인지 본다. 이긴 전투를 돌려주고, 끝내 못 이기면 null.
func _retry(board: Dictionary, deck_seed: int) -> Battle:
	m_bot.jitter = RETRY_JITTER
	var winner: Battle = null
	for attempt: int in RETRY_COUNT:
		var battle: Battle = _play(board, "cards", deck_seed, deck_seed * 100 + attempt)
		if battle.state.is_won:
			winner = battle
			break
	m_bot.jitter = NORMAL_JITTER
	return winner


func _play(board: Dictionary, mode: String, deck_seed: int, bot_seed: int) -> Battle:
	seed(bot_seed)
	var battle: Battle = _new_battle(board, deck_seed)
	m_bot.play_out(battle, mode)
	return battle


func _new_battle(board: Dictionary, deck_seed: int) -> Battle:
	var battle: Battle = CappedBattle.new(-1, BattleBot.TURN_CAP, board)
	battle.state.deck = Deck.from_counts(board.deck, deck_seed)
	return battle


# ---- 출력

func _report(result: Dictionary) -> void:
	var line: String = "%s: %s" % [result.name, result.verdict]
	if not result.reasons.is_empty():
		line += " (%s)" % ", ".join(result.reasons)
	if result.verdict != BROKEN:
		line += " | 무작위 %.1f%% | 유닛만 %d, 권능만 %d, 둘 다 %d /%d | 다시 해서 이긴 패 %d" % [
			result.random_win_rate * 100.0, result.weapons_wins, result.cards_only_wins, result.both_wins, result.seeds, result.retried_wins]
		if result.avg_turn != null:
			line += " | %.1f턴 | 잃은 체력 %.1f" % [result.avg_turn, result.avg_lost_hp]
		if result.environment_rate != null:
			line += " | 환경 처치 %d%%" % roundi(result.environment_rate * 100.0)
		line += " | 첫 턴 선택지 %d" % result.first_turn_choices
	print(line)
	print("RESULT ", JSON.stringify(result, "", false))
