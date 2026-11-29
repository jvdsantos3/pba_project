extends RefCounted





















const BASE: = 0.001 / 6.0
const PER_SPAWN: = 1.1e-05 / 36.0
const CERTAIN: = 3600
const MAX_SECONDS: = 7200.0

static var _count: = 0
static var _last_at: = -1.0




static func chance(n: int) -> float:
	if n >= CERTAIN:
		return 1.0
	return BASE + PER_SPAWN * float(maxi(n, 1))



static func count() -> int:
	return _count



static func since(now: float) -> float:
	return -1.0 if _last_at < 0.0 else now - _last_at





static func roll(now: float, rng: RandomNumberGenerator = null) -> bool:
	_count += 1
	if _last_at < 0.0:
		_last_at = now
	var hit: = _count >= CERTAIN or (now - _last_at) >= MAX_SECONDS\
	or (rng.randf() if rng != null else randf()) < chance(_count)
	if hit:
		_count = 0
		_last_at = now
	return hit



static func reset() -> void :
	_count = 0
	_last_at = -1.0
