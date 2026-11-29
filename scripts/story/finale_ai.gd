extends RefCounted





const Dex: = preload("res://scripts/dex.gd")


const SWAP_MARGIN: = 0.9

const RETREAT_HP: = 0.28
const RESERVE_MIN_HP: = 0.5

const SWAP_GAP: = 12.0





static func score(types: Array, move_types: Array, hp_frac: float, foe_types: Array, foe_move_types: Array) -> float:
	var offence: = 0.0
	for t in move_types:
		var e: = Dex.effectiveness(String(t), foe_types)
		if String(t) in types:
			e *= 1.5
		offence = maxf(offence, e)
	var defence: = 0.0
	for t in foe_move_types:
		defence = maxf(defence, Dex.effectiveness(String(t), types))
	return offence - 0.8 * defence + hp_frac




static func pick(entries: Array, foe_types: Array, foe_move_types: Array) -> int:
	if entries.is_empty():
		return 0
	var scores: Array = []
	for e in entries:
		var frac: = float(e.hp) / maxf(float(e.max_hp), 1.0)
		scores.append(score(e.types, e.move_types, frac, foe_types, foe_move_types) if e.hp > 0 else -99.0)
	var active_frac: = float(entries[0].hp) / maxf(float(entries[0].max_hp), 1.0)
	var best: = 0
	for i in range(1, entries.size()):
		var frac: = float(entries[i].hp) / maxf(float(entries[i].max_hp), 1.0)
		if entries[i].hp > 0 and frac >= RESERVE_MIN_HP and scores[i] > scores[best]:
			best = i
	if best == 0:
		return 0
	if active_frac <= RETREAT_HP:
		return best
	return best if scores[best] - scores[0] >= SWAP_MARGIN else 0




static func target_score(types: Array, hp_frac: float, foe_move_types: Array, was_last: bool, jitter: float) -> float:
	var weak: = 0.0
	for t in foe_move_types:
		weak = maxf(weak, Dex.effectiveness(String(t), types))
	return weak + (1.0 - hp_frac) * 1.5 + jitter - (0.8 if was_last else 0.0)




static func avoid(pos: Vector3, dangers: Array, margin: = 1.0) -> Vector3:
	var out: = Vector3.ZERO
	for d in dangers:
		var flat: Vector3 = pos - d.center
		flat.y = 0.0
		var reach: float = float(d.radius) + margin
		if flat.length() >= reach:
			continue
		var away: Vector3 = flat.normalized() if flat.length() > 0.05 else Vector3.LEFT
		out += away * (1.0 + (reach - flat.length()) / reach)
	out.y = 0.0
	return out.normalized() if out.length() > 0.001 else Vector3.ZERO
