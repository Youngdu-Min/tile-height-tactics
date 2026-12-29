class_name SeededRandom
extends RefCounted
## 웹판과 같은 순서의 난수(mulberry32). 같은 시드면 같은 손패가 나온다.

const MASK: int = 0xFFFFFFFF

var m_state: int = 0


func _init(random_seed: int) -> void:
	m_state = random_seed & MASK


func next() -> float:
	m_state = (m_state + 0x6D2B79F5) & MASK
	var mixed: int = _multiply(m_state ^ (m_state >> 15), 1 | m_state)
	mixed = ((mixed + _multiply(mixed ^ (mixed >> 7), 61 | mixed)) & MASK) ^ mixed
	return float((mixed ^ (mixed >> 14)) & MASK) / 4294967296.0


func copy() -> SeededRandom:
	return SeededRandom.new(m_state)


func _multiply(left: int, right: int) -> int:
	return ((left & MASK) * (right & MASK)) & MASK
