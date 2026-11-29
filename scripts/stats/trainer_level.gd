class_name TrainerLevel
extends RefCounted



const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const PATH: = "res://data/trainer_level.json"

static var _t: Dictionary = {}


static func table() -> Dictionary:
	if _t.is_empty():
		var raw = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_t = raw if raw is Dictionary else {}
	return _t


static func max_level() -> int:
	return table().get("exp_to", [0]).size()


static func exp_for_level(level: int) -> int:
	var arr: Array = table().get("exp_to", [0])
	return int(arr[clampi(level, 1, arr.size()) - 1])


static func level_for_exp(exp: int) -> int:
	var arr: Array = table().get("exp_to", [0])
	var lv: = 1
	for i in arr.size():
		if exp >= int(arr[i]):
			lv = i + 1
	return lv



static func progress(exp: int) -> Dictionary:
	var lv: = level_for_exp(exp)
	if lv >= max_level():
		return {"level": lv, "into": 0, "need": 0}
	var lo: = exp_for_level(lv)
	return {"level": lv, "into": exp - lo, "need": exp_for_level(lv + 1) - lo}



static func ev_multiplier(level: int) -> int:
	return 2 if level >= int(table().get("ev_double_level", 10)) else 1



static func loadout2_level() -> int:
	return int(table().get("loadout2_level", 10))


static func second_loadout_unlocked(level: int) -> bool:
	return level >= loadout2_level()


static func respec_unlocked(level: int) -> bool:
	return level >= int(table().get("respec_level", 15))



static func read_count(level: int) -> int:
	var n: = 0
	for l in table().get("read_levels", []):
		if level >= int(l):
			n += 1
	return n



static func known_stats(level: int, order: Array) -> Array:
	return order.slice(0, mini(read_count(level), order.size()))



static func learn_level(i: int) -> int:
	var arr: Array = table().get("read_levels", [])
	return int(arr[i]) if i >= 0 and i < arr.size() else -1



static func unlock_lines(level: int, order: Array) -> Array:
	var out: Array = []
	var i: = -1
	for k in table().get("read_levels", []).size():
		if learn_level(k) == level:
			i = k
	if i >= 0 and i < order.size():
		out.append("You can now read %s EVs!" % StatCalc.STAT_NAMES[order[i]])
	if level == int(table().get("ev_double_level", 10)):
		out.append("EVs gained are now doubled!")
	if level == loadout2_level():
		out.append("Your Pokémon can now keep a second set of moves!")
	if level == int(table().get("respec_level", 15)):
		out.append("Each Pokémon can now redistribute its EVs once!")
	return out



static func next_unlock(level: int, order: Array) -> Dictionary:
	for l in range(level + 1, max_level() + 1):
		var lines: = unlock_lines(l, order)
		if not lines.is_empty():
			return {"level": l, "text": lines[0]}
	return {}




static func _obey() -> Dictionary:
	return table().get("obey", {})



static func obey_cap(level: int) -> int:
	var arr: Array = table().get("obey_cap", [100])
	return int(arr[clampi(level, 1, arr.size()) - 1])



static func friend_bonus(friend: int) -> int:
	var o: = _obey()
	var base: int = int(o.get("friend_base", 70))
	if friend >= base:
		return roundi(float(o.get("friend_max_bonus", 20)) * float(friend - base) / float(255 - base))
	return roundi(float(o.get("friend_min_bonus", -10)) * float(base - friend) / float(base))



static func effective_cap(trainer_level: int, friend: int) -> int:
	var o: = _obey()
	var mx: int = int(o.get("max_cap", 100))
	if trainer_level >= max_level():
		return mx
	return clampi(obey_cap(trainer_level) + friend_bonus(friend), int(o.get("min_cap", 10)), mx)



static func rebel_gap(mon_level: int, trainer_level: int, friend: int) -> int:
	return maxi(mon_level - effective_cap(trainer_level, friend), 0)



static func defy_chance(gap: int) -> float:
	if gap <= 0:
		return 0.0
	var o: = _obey()
	return minf(float(o.get("chance_base", 0.15)) + float(o.get("chance_per_gap", 0.03)) * gap, 
		float(o.get("chance_max", 0.6)))


static func check_seconds() -> float:
	return float(_obey().get("check_s", 2.0))


static func defy_seconds() -> float:
	return float(_obey().get("defy_s", 5.0))



static func new_order() -> Array:
	var o: Array = StatCalc.STATS.duplicate()
	o.shuffle()
	return o



static func valid_order(o: Variant) -> bool:
	if not (o is Array) or o.size() != StatCalc.STATS.size():
		return false
	for s in StatCalc.STATS:
		if not o.has(s):
			return false
	return true




static func reward(foe_levels: Array, team_level: float, kind: String) -> int:
	if foe_levels.is_empty():
		return 0
	var total: = 0.0
	for l in foe_levels:
		total += float(l)
	var ratio: float = (total / foe_levels.size()) / maxf(team_level, 1.0)
	var f: = pow(minf(ratio, 1.25), 2.0)
	var w: float = float(table().get("weights", {}).get(kind, 1.0))
	return maxi(roundi(total * w * f), 1)
