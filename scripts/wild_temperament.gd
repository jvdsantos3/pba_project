extends RefCounted






const PASSIVE: = 0
const FLEE: = 1
const AGGRESSIVE: = 2


const NONE: = 0
const FACE: = 1
const STEP: = 2


const AGGRESSIVE_RANGE: = 6.0
const FLEE_RANGE: = 5.0
const FLEE_STEP: = 2.5
const FLEE_COOLDOWN: = 4.0
const CRY_MIN: = 4.5
const CRY_MAX: = 7.0
const CRY_RETRY: = 0.5
const CRY_SLOTS: = 2
const CRY_GAP_MS: = 2000
const CRY_DB: = -6.0


static func temper(behaviour: int, d: float) -> int:
	if behaviour == AGGRESSIVE and d < AGGRESSIVE_RANGE:
		return FACE
	if behaviour == FLEE and d < FLEE_RANGE:
		return STEP
	return NONE




static func flee_target(pos: Vector3, player: Vector3, home: Vector3, leash: float, step: float) -> Vector3:
	var away: = Vector3(pos.x - player.x, 0.0, pos.z - player.z)
	if away.length() < 0.01:
		away = Vector3.RIGHT
	var p: = pos + away.normalized() * step
	var from_home: = Vector3(p.x - home.x, 0.0, p.z - home.z)
	if from_home.length() > leash:
		p = home + from_home.normalized() * leash
	p.y = pos.y
	return p




static func may_cry(my_d: float, others: Array, now: int, last: int) -> bool:
	if my_d >= AGGRESSIVE_RANGE or now - last < CRY_GAP_MS:
		return false
	var nearer: = 0
	for o in others:
		if float(o) < my_d:
			nearer += 1
	return nearer < CRY_SLOTS
