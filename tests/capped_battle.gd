extends Battle
## 정해진 턴까지 못 이기면 진 것으로 치는 전투. 게임에는 턴 제한이 없지만, 봇은 끝없이 버틸 수 있고 웹판 기록에는 제한이 있다.

var turn_cap: int = 0


func _init(index: int, cap: int, definition: Dictionary = {}) -> void:
	super(index, definition)
	turn_cap = cap


func _judge() -> void:
	super()
	if not state.is_over() and state.turn >= turn_cap:
		state.over_reason = "턴 초과"
		state.phase = BattleState.Phase.OVER
