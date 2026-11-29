extends RefCounted


const STATS: = ["atk", "def", "spa", "spd", "spe"]
const STAT_NAMES: = {"atk": "ATK", "def": "DEF", "spa": "SP. ATK", "spd": "SP. DEF", "spe": "SPEED"}
const FLAVOR_NAMES: = {"spicy": "spicy", "sour": "sour", "sweet": "sweet", "dry": "dry", "bitter": "bitter", "wild": "wild"}
const STATUS_NAMES: = {"paralysis": "paralysis", "confusion": "confusion", "poison": "poison", "sleep": "sleep", "burn": "burn"}
static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/recipes.json"))
	return _data

static func recipes() -> Array:
	return data().recipes

static func recipe(id: String) -> Dictionary:
	for r in recipes():
		if r.id == id:
			return r
	return {}

static func berry(id: String) -> Dictionary:
	return data().berries.get(id, {})

static func slots(r: Dictionary) -> int:
	return int(r.get("flavor_slots", 0)) + int(r.get("status_slots", 0))

static func day(minutes: float) -> int:
	return floori(minutes / 1440.0)

static func remaining(saved_day: int, used: int, minutes: float) -> int:
	return maxi(0, int(data().meals_per_day) - used) if saved_day == day(minutes) else int(data().meals_per_day)

static func active(buff: Dictionary, minutes: float) -> bool:
	return not buff.is_empty() and float(buff.get("expires_minute", 0)) > minutes

static func time_left(buff: Dictionary, minutes: float) -> String:
	var n: = maxi(0, ceili(float(buff.get("expires_minute", 0)) - minutes))
	return "%d h %02d" % [n / 60, n % 60]


static func dominant(ids: Array, key: String) -> String:
	var counts: = {}
	for id in ids:
		var value: = String(berry(String(id)).get(key, ""))
		counts[value] = int(counts.get(value, 0)) + 1
	var best: = ""
	var count: = 0
	for id in ids:
		var value: = String(berry(String(id)).get(key, ""))
		if int(counts[value]) > count:
			best = value
			count = int(counts[value])
	return best

static func cost(r: Dictionary, ids: Array) -> Dictionary:
	var out: Dictionary = r.get("ingredients", {}).duplicate()
	for id in ids:
		out[id] = int(out.get(id, 0)) + 1
	return out

static func can_prepare(r: Dictionary, bag: Dictionary, level: int) -> bool:
	if level < int(r.level):
		return false
	for id in r.ingredients:
		if int(bag.get(id, 0)) < int(r.ingredients[id]):
			return false
	if r.id == "porridge":
		for id in data().berries:
			if int(bag.get(id, 0)) >= 2:
				return true
		return false
	var count: = 0
	var status_count: = 0
	var flavors: = {}
	for id in data().berries:
		var n: = maxi(0, int(bag.get(id, 0)))
		count += n
		if String(berry(id).status) != "":
			status_count += n
		var flavor: String = berry(id).flavor
		flavors[flavor] = int(flavors.get(flavor, 0)) + n
	if r.mode == "gratin":
		var pairs: = 0
		for n in flavors.values():
			if int(n) >= 2:
				pairs += 1
		return pairs >= 3
	return count >= slots(r) and status_count >= int(r.status_slots)


static func problem(id: String, ids: Array, bag: Dictionary, level: int) -> String:
	var r: = recipe(id)
	if r.is_empty():
		return "Unknown recipe."
	if level < int(r.level):
		return "Requires Breeder Lv. %d." % int(r.level)
	if ids.size() != slots(r):
		return "Choose %d berries (%d / %d)." % [slots(r), ids.size(), slots(r)]
	if id == "porridge" and ids[0] != ids[1]:
		return "Porridge requires two berries of the same type."
	for i in ids.size():
		var b: = berry(String(ids[i]))
		if b.is_empty():
			return "Choose a valid berry."
		if i >= int(r.flavor_slots) and String(b.status) == "":
			return "The last %d slots require status berries." % int(r.status_slots)
	if r.mode == "gratin":
		var flavors: Array = []
		for i in 3:
			var flavor: = String(berry(String(ids[i * 2])).flavor)
			if flavor != String(berry(String(ids[i * 2 + 1])).flavor) or flavors.has(flavor):
				return "Gratin needs three different flavour pairs (2 + 2 + 2)."
			flavors.append(flavor)
	var c: = cost(r, ids)
	var missing: = PackedStringArray()
	for item in c:
		var n: = int(c[item]) - int(bag.get(item, 0))
		if n > 0:
			missing.append("%s ×%d" % [String(item).replace("_", " "), n])
	return "Missing: " + ", ".join(missing) if not missing.is_empty() else ""

static func _stat_for(flavor: String, roll: int) -> String:
	for b in data().berries.values():
		if b.flavor == flavor and b.stat != "random":
			return String(b.stat)
	return STATS[posmod(roll, STATS.size())]

static func _add(stats: Dictionary, stat: String, n: int) -> void :
	stats[stat] = clampi(int(stats.get(stat, 0)) + n, -6, 6)


static func resolve(id: String, ids: Array, minutes: float, roll: = 0) -> Dictionary:
	var r: = recipe(id)
	if r.is_empty() or ids.size() != slots(r):
		return {}
	var flavor_ids: Array = ids.slice(0, int(r.flavor_slots))
	var status_ids: Array = ids.slice(int(r.flavor_slots))
	var flavor: = dominant(flavor_ids if not flavor_ids.is_empty() else status_ids, "flavor")
	var stat: = _stat_for(flavor, roll)
	var stats: = {}
	if r.mode in ["stat", "stew", "curry", "broth"]:
		_add(stats, stat, 1)
	if r.mode == "stew":
		_add(stats, "spd", 1)
	if r.mode in ["tradeoff", "feast"]:
		_add(stats, stat, 2)
		var opposite: = {"atk": "spa", "spa": "atk", "def": "spd", "spd": "def", "spe": "spd"}
		var malus: String = opposite[stat]
		if flavor == "wild":
			malus = STATS[posmod(STATS.find(stat) + 1 + absi(roll / 5) % 4, 5)]
		_add(stats, malus, -1)
	if r.mode == "gratin":
		for i in 3:
			var s: = _stat_for(dominant(ids.slice(i * 2, i * 2 + 2), "flavor"), roll)
			while stats.has(s):
				s = STATS[(STATS.find(s) + 1) % STATS.size()]
			_add(stats, s, 1)
	var immunity: = {}
	if int(r.status_slots) > 0:
		var status: = dominant(status_ids, "status")
		if status == "random":
			status = STATUS_NAMES.keys()[posmod(roll, STATUS_NAMES.size())]
		immunity = {"status": status, "charges": -1 if r.mode in ["broth", "feast"] else 1}
	return {"recipe": id, "flavor": flavor, "stats": stats, "immunity": immunity, 
		"expires_minute": minutes + float(r.duration_min)}

static func description(buff: Dictionary) -> String:
	var parts: = PackedStringArray()
	for stat in buff.get("stats", {}):
		parts.append("%s %+d" % [STAT_NAMES.get(stat, stat), int(buff.stats[stat])])
	var im: Dictionary = buff.get("immunity", {})
	if not im.is_empty():
		parts.append("%s: %s" % ["Immunity" if int(im.charges) < 0 else "Shield ×%d" % int(im.charges), STATUS_NAMES.get(String(im.status), im.status)])
	return " · ".join(parts)



static func heal_of(id: String) -> float:
	return clampf(float(recipe(id).get("heal", 0.0)), 0.0, 1.0)



static func healed_hp(id: String, hp: int, max_hp: int) -> int:
	if hp <= 0 or heal_of(id) <= 0.0:
		return hp
	return mini(max_hp, hp + maxi(1, ceili(float(max_hp) * heal_of(id))))

static func clean_buff(value: Variant) -> Dictionary:
	if not value is Dictionary or recipe(String(value.get("recipe", ""))).is_empty():
		return {}
	var expires: = float(value.get("expires_minute", 0))
	if not is_finite(expires) or expires <= 0:
		return {}
	var out: = {"recipe": String(value.recipe), "flavor": String(value.get("flavor", "")), "stats": {}, "immunity": {}, "expires_minute": expires}
	var stats = value.get("stats", {})
	if stats is Dictionary:
		for key in STATS:
			if stats.has(key):
				out.stats[key] = clampi(int(stats[key]), -6, 6)
	var im = value.get("immunity", {})
	if im is Dictionary and STATUS_NAMES.has(String(im.get("status", ""))):
		out.immunity = {"status": String(im.status), "charges": clampi(int(im.get("charges", 0)), -1, 1)}
	return out
