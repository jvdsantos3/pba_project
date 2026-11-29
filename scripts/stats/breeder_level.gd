class_name BreederLevel
extends RefCounted







const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const PATH: = "res://data/breeder_level.json"


const BANDS: = ["common", "good", "great", "excellent", "perfect"]
const BAND_NAMES: = {"common": "Common", "good": "Good", "great": "Great", "excellent": "Excellent", "perfect": "Perfect"}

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


static func xp(kind: String) -> int:
	return int(table().get("xp", {}).get(kind, 0))


static func picnic_cooldown_s() -> float:
	return float(table().get("picnic_cooldown_s", 600))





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


static func sex_visible(level: int) -> bool:
	return level >= int(table().get("sex_level", 2))


static func nature_visible(level: int) -> bool:
	return level >= int(table().get("nature_level", 4))



static func inspect_visible(level: int) -> bool:
	return level >= int(table().get("inspect_level", 4))



static func icon_visible(level: int) -> bool:
	return level >= int(table().get("icon_level", 2))



static func icon_tiers(level: int) -> int:
	if not icon_visible(level):
		return 0
	var n: = 2
	var lv: Dictionary = table().get("icon_levels", {})
	for band in ["great", "excellent", "perfect"]:
		if level >= int(lv.get(band, 99)):
			n += 1
	return n



static func stat_band(iv: int) -> String:
	var b: Dictionary = table().get("stat_bands", {})
	if iv >= int(b.get("perfect_min", 31)):
		return "perfect"
	if iv >= int(b.get("excellent_min", 29)):
		return "excellent"
	if iv >= int(b.get("great_min", 25)):
		return "great"
	if iv >= int(b.get("good_min", 16)):
		return "good"
	return "common"



static func overall_band(total_ivs: int) -> String:
	var b: Dictionary = table().get("overall_bands", {})
	if total_ivs >= int(b.get("perfect_min", 156)):
		return "perfect"
	if total_ivs >= int(b.get("excellent_min", 132)):
		return "excellent"
	if total_ivs >= int(b.get("great_min", 112)):
		return "great"
	if total_ivs >= int(b.get("good_min", 90)):
		return "good"
	return "common"




static func icon_band(total_ivs: int, level: int) -> String:
	var tiers: = icon_tiers(level)
	if tiers <= 0:
		return ""
	var i: = BANDS.find(overall_band(total_ivs))
	return BANDS[mini(i, tiers - 1)]



static func total_ivs(ivs: Dictionary) -> int:
	var n: = 0
	for s in StatCalc.STATS:
		n += int(ivs.get(s, 0))
	return n





static func unlock_lines(level: int, order: Array) -> Array:
	var out: Array = []
	var i: = -1
	for k in table().get("read_levels", []).size():
		if learn_level(k) == level:
			i = k
	if i >= 0 and i < order.size():
		out.append("Read %s IVs" % StatCalc.STAT_NAMES[order[i]])
	if sex_visible(level) and level == int(table().get("sex_level", 2)):
		out.append("Wild gender visible")
	if nature_visible(level) and level == int(table().get("nature_level", 4)):
		out.append("Wild nature visible")
	var plan: = egg_iv_plan(level)
	var egg_line: = _egg_line(plan)
	if egg_line != "" and level == _egg_level_for(plan):
		out.append(egg_line)
	var lv: Dictionary = table().get("icon_levels", {})
	for band in ["great", "excellent", "perfect"]:
		if level == int(lv.get(band, 99)):
			out.append("Potential icon shows %s" % BAND_NAMES[band])
	return out



static func next_unlock(level: int, order: Array) -> Dictionary:
	for l in range(level + 1, max_level() + 1):
		var lines: = unlock_lines(l, order)
		if not lines.is_empty():
			return {"level": l, "text": lines[0]}
	return {}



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





static func egg_iv_plan(level: int) -> Dictionary:
	var rows: Array = table().get("egg_ivs", [])
	if rows.is_empty():
		return {}
	var row = rows[clampi(level, 1, rows.size()) - 1]
	if not (row is Dictionary):
		return {}
	return {"perfect": int(row.get("perfect", 0)), "above": int(row.get("above", 0))}



static func above_average_min() -> int:
	return int(table().get("above_avg_min", 25))



static func _egg_level_for(plan: Dictionary) -> int:
	var rows: Array = table().get("egg_ivs", [])
	var first: = -1
	for i in rows.size():
		var r = rows[i]
		if not (r is Dictionary):
			continue
		var p: = {"perfect": int(r.get("perfect", 0)), "above": int(r.get("above", 0))}
		if p == plan:
			if first < 0:
				first = i + 1
		elif first >= 0:
			return first
	return first


static func _egg_line(plan: Dictionary) -> String:
	var perfect: = int(plan.get("perfect", 0))
	var above: = int(plan.get("above", 0))
	if perfect <= 0:
		return ""
	var line: = "Eggs: %d perfect IV%s" % [perfect, "" if perfect == 1 else "s"]
	if above > 0:
		line += " + %d above average" % above
	return line




static func apply_egg_ivs(ivs: Dictionary, level: int, rng: RandomNumberGenerator = null) -> Dictionary:
	var out: = ivs.duplicate()
	var plan: = egg_iv_plan(level)
	var perfect: = int(plan.get("perfect", 0))
	var above: = int(plan.get("above", 0))
	if perfect <= 0 and above <= 0:
		return out
	var taken: Array = []
	for i in perfect:
		var s: = _pick_stat(out, taken, rng)
		if s == "":
			break
		taken.append(s)
		out[s] = 31
	var floor_iv: = above_average_min()
	for i in above:
		var s: = _pick_stat(out, taken, rng)
		if s == "":
			break
		taken.append(s)
		out[s] = maxi(int(out.get(s, 0)), floor_iv)
	return out



static func _pick_stat(ivs: Dictionary, taken: Array, rng: RandomNumberGenerator = null) -> String:
	var keyed: Array = []
	for s in StatCalc.STATS:
		if taken.has(s):
			continue
		var jitter: = (rng.randf() if rng != null else randf()) * 0.9
		keyed.append([float(ivs.get(s, 0)) + jitter, s])
	if keyed.is_empty():
		return ""
	keyed.sort_custom( func(a, b): return a[0] > b[0])
	return String(keyed[0][1])






static func egg_ivs(parent_ivs: Dictionary, level: int, rng: RandomNumberGenerator = null) -> Dictionary:
	var out: = {}
	var plan: = egg_iv_plan(level)
	var taken: Array = []
	for i in int(plan.get("perfect", 0)):
		var s: = _pick_stat(parent_ivs, taken, rng)
		if s == "":
			break
		taken.append(s)
		out[s] = 31
	for i in int(plan.get("above", 0)):
		var s: = _pick_stat(parent_ivs, taken, rng)
		if s == "":
			break
		taken.append(s)

		out[s] = maxi(inherit_iv(int(parent_ivs.get(s, 0)), rng), above_average_min())
	for s in StatCalc.STATS:
		if not taken.has(s):
			out[s] = inherit_iv(int(parent_ivs.get(s, 0)), rng)
	return out



static func inherit_iv(parent: int, rng: RandomNumberGenerator = null) -> int:
	var bands: Array = table().get("egg_inherit", [])
	var total: = 0
	for b in bands:
		total += int(b.get("chance", 0))
	var roll: int = (rng.randi_range(1, maxi(total, 1)) if rng != null else randi_range(1, maxi(total, 1)))
	for b in bands:
		roll -= int(b.get("chance", 0))
		if roll <= 0:
			var d: Array = b.get("delta", [0, 0])
			var delta: int = (rng.randi_range(int(d[0]), int(d[1])) if rng != null else randi_range(int(d[0]), int(d[1])))
			return clampi(parent + delta, 0, StatCalc.IV_MAX)
	return parent
