extends RefCounted








const RADIUS: = 0.8
const CHARGE: = 0.6
const CHARGE_PSYCHIC: = 0.3
const DISC_COOLDOWN: = 3.0
const ARRIVE_LOCK: = 1.5
const BLINK_INVULN: = 0.4



static func disc_at(discs: Array, p: Vector2, radius: = RADIUS) -> int:
	var best: = -1
	var best_d: = radius
	for i in discs.size():
		var d: float = (discs[i] as Vector2).distance_to(p)
		if d <= best_d:
			best = i
			best_d = d
	return best


static func charge_time(types: Array) -> float:
	return CHARGE_PSYCHIC if types.has("psychic") else CHARGE




static func destination(partners: Array, i: int, roll: float, count: int) -> int:
	if i < 0 or i >= partners.size():
		return -1
	var to: = int(partners[i])
	if to >= 0 and to < count and to != i:
		return to
	if count < 2:
		return -1
	var k: = clampi(int(floor(roll * float(count - 1))), 0, count - 2)
	return k if k < i else k + 1






static func tick(state: Dictionary, now: float, p: Vector2, grounded: bool, types: Array, discs: Array, 
		partners: Array, ready_at: Array, roll: float) -> Dictionary:
	if not grounded or now < float(state.get("lock_until", 0.0)):
		state["disc"] = -1
		return {}
	var i: = disc_at(discs, p)
	if i < 0 or now < float(ready_at[i]):
		state["disc"] = -1
		return {}
	if int(state.get("disc", -1)) != i:
		state["disc"] = i
		state["since"] = now
	var held: = now - float(state.get("since", now))
	var need: = charge_time(types)
	if held < need:
		return {"charge": clampf(held / need, 0.0, 1.0)}
	var to: = destination(partners, i, roll, discs.size())
	state["disc"] = -1
	if to < 0 or now < float(ready_at[to]):
		state["since"] = now
		return {"charge": 1.0}
	ready_at[i] = now + DISC_COOLDOWN
	ready_at[to] = now + DISC_COOLDOWN
	state["lock_until"] = now + ARRIVE_LOCK
	return {"from": i, "to": to, "charge": 1.0}
