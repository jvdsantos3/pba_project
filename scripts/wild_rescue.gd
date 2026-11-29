class_name WildRescue
extends RefCounted




const TABLE: = "res://data/rescue.json"



const VICTIM_FRIEND: = 40
const STANDOFF_S: = 180.0
const CRY_EVERY: = 20.0
const CRY_DB: = -16.0
const ATTACKERS: = [2, 3]

const LEVEL_FALLBACK: = Vector2i(5, 9)




static func level_band(entries: Array) -> Vector2i:
	var lo: = 999
	var hi: = 0
	for e in entries:
		var m: = String(e.get("mode", "both"))
		var lr: Array = e.get("level_range", [])
		if m == "water" or m == "swim" or lr.size() < 2:
			continue
		lo = mini(lo, int(lr[0]))
		hi = maxi(hi, int(lr[1]))
	return LEVEL_FALLBACK if hi == 0 else Vector2i(lo, hi)



static func row_for(zone: String) -> Dictionary:
	if not ResourceLoader.exists(TABLE):
		return {}
	var doc = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	if not (doc is Dictionary):
		return {}
	var row = doc.get(zone, {})
	return row if row is Dictionary else {}



static func pick_victim(row: Dictionary, r: float) -> String:
	var pool: Array = row.get("victims", [])
	var total: = 0.0
	for v in pool:
		total += float(v[1])
	if total <= 0.0:
		return ""
	var x: = clampf(r, 0.0, 0.9999) * total
	for v in pool:
		x -= float(v[1])
		if x <= 0.0:
			return String(v[0])
	return String(pool[-1][0]) if not pool.is_empty() else ""



static func boss_and_count(row: Dictionary, r: float) -> Array:
	var list: Array = row.get("attackers", [])
	if list.is_empty():
		return ["", 0]
	var n: int = ATTACKERS[0] + (1 if r >= 0.5 else 0)
	n = mini(n, list.size())
	return [String(list[0]), n]



static func attackers(row: Dictionary, count: int) -> Array:
	var list: Array = row.get("attackers", [])
	var out: Array = []
	for i in range(0, maxi(count - 1, 0)):
		out.append(String(list[mini(i + 1, list.size() - 1)]))
	return out



static func is_win(result: String) -> bool:
	return result == "won" or result == "caught"
