extends RefCounted





const STATUSES: = ["burn", "poison", "paralysis"]
const BASE: = 70
const BOOSTED: = 140
const TELL: = 0.6


static func boosted(status: String) -> bool:
	return status in STATUSES



const PLAIN_WINDUP: = 0.1


static func power(status: String) -> int:
	return BOOSTED if boosted(status) else BASE


static func windup(status: String) -> float:
	return TELL if boosted(status) else PLAIN_WINDUP
