class_name StatusRoll
extends RefCounted





static var debug_value: = -1.0

static var _rng: = RandomNumberGenerator.new()
static var _ready: = false


static func _ensure() -> void :
	if not _ready:
		_rng.randomize()
		_ready = true



static func set_seed(n: int) -> void :
	_rng.seed = n
	_ready = true



static func value() -> float:
	if debug_value >= 0.0:
		return debug_value
	_ensure()
	return _rng.randf()


static func chance(p: float) -> bool:
	return value() < p


static func range(a: float, b: float) -> float:
	return a + (b - a) * value()
