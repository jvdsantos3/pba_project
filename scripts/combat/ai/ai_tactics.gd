class_name AiTactics
extends RefCounted




















const DATA: = "res://data/tactics.json"
const CONDITIONS: = ["fight_time_lt", "fight_time_gt", "hp_lt", "hp_gt", "foe_hp_lt", "foe_hp_gt", 
	"foe_faster", "foe_slower", "foe_status", "foe_type", "dist_lt", "dist_gt", "ready", "foe_seen", 
	"foe_opening", "foe_preparing_type", "foe_on_pad", "foe_edge_lt", "foe_rim_lt"]
const ACTIONS: = ["use", "avoid", "prefer"]
const ROW_KEYS: = ["_doc", "params", "rules", "group", "stance", "replace", "disable"]

static var _rows: Dictionary = {}


static func _load() -> void :
	if not _rows.is_empty():
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_rows = parsed if parsed is Dictionary else {}



static func unit_ids() -> Array:
	_load()
	return Dictionary(_rows.get("units", {})).keys()



static func class_ids() -> Array:
	_load()
	return Dictionary(_rows.get("classes", {})).keys()



static func resolve(group: String, species: String, unit: String, klass: = "") -> Dictionary:
	_load()
	var layers: Array = []
	for pair in [["groups", group], ["classes", klass], ["species", species], ["units", unit]]:
		var row = Dictionary(_rows.get(pair[0], {})).get(pair[1])
		if row is Dictionary:
			layers.append(row)
	return merge(layers)



static func merge(layers: Array) -> Dictionary:
	var out: = {"params": {}, "rules": [], "group": "", "stance": ""}
	var start: = 0
	for i in layers.size():
		if bool(layers[i].get("replace", false)):
			start = i
	var kept: Array = layers.slice(start)
	for row in kept:
		out.params.merge(Dictionary(row.get("params", {})), true)
		if String(row.get("group", "")) != "":
			out.group = String(row.group)
		if String(row.get("stance", "")) != "":
			out.stance = String(row.stance)
	var seen: = {}
	var disabled: = {}
	for i in range(kept.size() - 1, -1, -1):
		var row: Dictionary = kept[i]
		for rule in row.get("rules", []):
			var nm: = String(rule.get("name", ""))
			if nm != "" and (seen.has(nm) or disabled.has(nm)):
				continue
			if nm != "":
				seen[nm] = true
			out.rules.append(rule)
		for nm in row.get("disable", []):
			disabled[String(nm)] = true
	return out



static func holds(key: String, want, ctx: Dictionary) -> bool:
	match key:
		"fight_time_lt": return float(ctx.fight_t) < float(want)
		"fight_time_gt": return float(ctx.fight_t) > float(want)
		"hp_lt": return float(ctx.hp) < float(want)
		"hp_gt": return float(ctx.hp) > float(want)
		"foe_hp_lt": return float(ctx.foe_hp) < float(want)
		"foe_hp_gt": return float(ctx.foe_hp) > float(want)
		"foe_faster": return float(ctx.speed_ratio) >= float(want)
		"foe_slower": return float(ctx.speed_ratio) <= float(want)
		"foe_status":
			var st: = String(ctx.foe_status)
			return (st != "") if String(want) == "any" else (st == "" if String(want) == "none" else st == String(want))
		"foe_type": return String(want) in ctx.foe_types
		"dist_lt": return float(ctx.dist) < float(want)
		"dist_gt": return float(ctx.dist) > float(want)
		"ready": return String(want) in ctx.pool
		"foe_seen": return String(want) in ctx.seen
		"foe_opening": return bool(ctx.opening) == bool(want)
		"foe_on_pad": return bool(ctx.foe_on_pad) == bool(want)
		"foe_edge_lt": return float(ctx.foe_edge) < float(want)
		"foe_rim_lt": return float(ctx.foe_rim) < float(want)
		"foe_preparing_type": return String(ctx.foe_prep_type) == String(want)
	return false




static func decide(rules: Array, ctx: Dictionary) -> Dictionary:
	var pool: Array = ctx.pool.duplicate()
	var last: = ""
	for rule in rules:
		var when : Dictionary = rule.get("when", {})
		var ok: = true
		for k in when :
			var local: = ctx.duplicate()
			local["pool"] = pool
			if not holds(String(k), when [k], local):
				ok = false
				break
		if not ok:
			continue
		var act: Dictionary = rule.get("do", {})
		if act.has("use"):
			var id: = String(act.use)
			if id in pool:
				return {"pick": id, "pool": pool, "rule": String(rule.get("name", ""))}
			if bool(act.get("wait", false)) and id in ctx.kit:
				return {"pick": "-", "pool": pool, "rule": String(rule.get("name", ""))}
			continue
		if act.has("avoid"):
			pool = pool.filter( func(m): return m not in act.avoid)
			last = String(rule.get("name", ""))
			if pool.is_empty():

				return {"pick": "-", "pool": pool, "rule": last}
		if act.has("prefer"):
			var pref: Array = pool.filter( func(m): return m in act.prefer)
			if not pref.is_empty():
				pool = pref
				last = String(rule.get("name", ""))
	return {"pick": "", "pool": pool, "rule": last}




static func validate(move_ids: Array) -> Array:
	_load()
	var bad: Array = []
	for scope in ["groups", "classes", "species", "units"]:
		var rows: Dictionary = _rows.get(scope, {})
		for key in rows:
			var row: Dictionary = rows[key]
			for k in row:
				if String(k) not in ROW_KEYS:
					bad.append("%s/%s: unknown key %s" % [scope, key, k])
			for rule in row.get("rules", []):
				var nm: = "%s/%s rule %s" % [scope, key, rule.get("name", "?")]
				for c in rule.get("when", {}):
					if String(c) not in CONDITIONS:
						bad.append("%s: unknown condition %s" % [nm, c])
				var act: Dictionary = rule.get("do", {})
				if act.is_empty() or String(act.keys()[0]) not in ACTIONS:
					bad.append("%s: needs one of %s" % [nm, ACTIONS])
				for key2 in ["use", "avoid", "prefer"]:
					if act.has(key2):
						for id in (act[key2] if act[key2] is Array else [act[key2]]):
							if String(id) not in move_ids:
								bad.append("%s: unknown move %s" % [nm, id])
	return bad
