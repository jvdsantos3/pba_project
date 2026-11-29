extends RefCounted






const Dex: = preload("res://scripts/dex.gd")

const STEP: = 10
const SLACK: = 2
const EV_PER_TIER: = 170
const EV_CAP: = 252
const AI_LADDER: = ["low", "lowmid", "mid", "midhigh", "high"]


static func max_tiers(def: Dictionary) -> int:
	var rm = def.get("rematch")
	return int(rm.get("max", 3)) if rm is Dictionary else 0



static func team_avg(levels: Array) -> int:
	if levels.is_empty():
		return 0
	var s: = 0
	for l in levels:
		s += int(l)
	return roundi(float(s) / levels.size())


static func top_level(def: Dictionary) -> int:
	var top: = 0
	for e in def.get("party", []):
		if e is Array and e.size() >= 2:
			top = maxi(top, int(e[1]))
	return top



static func open_tier(def: Dictionary, won: int, avg: int) -> int:
	var t: = won + 1
	if t > max_tiers(def):
		return 0
	return t if avg >= top_level(def) + STEP * t - SLACK else 0




static func evolve(species: String, level: int, last: bool, hold: Array = []) -> String:
	var sp: = species
	for _i in 4:
		if hold.has(sp):
			break
		var evo = Dex.species(sp).get("evolution")
		if not (evo is Dictionary) or String(evo.get("into", "")) == "":
			break
		var ok: bool = level >= int(evo.level) if evo.has("level") else last
		if not ok:
			break
		sp = String(evo.into)
	return sp





static func evs(species: String, tier: int, base: Dictionary = {}, per_tier: int = EV_PER_TIER) -> Dictionary:
	var bs: Dictionary = Dex.species(species).get("base", {})
	var keys: = ["atk", "def", "spa", "spd", "spe"]
	keys.sort_custom( func(a, b): return int(bs.get(a, 0)) > int(bs.get(b, 0)))
	var picks: = ["hp", keys[0], keys[1]]
	var out: = {}
	for s in base:
		out[String(s)] = int(base[s])
	var total: = per_tier * tier
	for i in picks.size():
		var share: = total / 3 + (1 if i < total % 3 else 0)
		out[picks[i]] = mini(int(out.get(picks[i], 0)) + share, EV_CAP)
	return out


static func ai_tier(start: String, tier: int) -> String:
	var i: = AI_LADDER.find(start if start != "" else "low")
	if i < 0:
		return start
	return AI_LADDER[mini(i + tier - 1, AI_LADDER.size() - 1)]




static func party(def: Dictionary, tier: int, avg: int) -> Array:
	var rm: Dictionary = def.get("rematch", {})
	var over: Array = rm.get("party", [])
	var per: = int(rm.get("ev_per_tier", EV_PER_TIER))
	var last: = tier >= max_tiers(def)
	var out: Array = []
	var i: = 0
	for e in def.get("party", []):
		if not (e is Array and e.size() >= 2):
			continue
		var orig: = String(e[0])
		var lv: = maxi(int(e[1]), mini(int(e[1]) + STEP * tier, avg))
		var sp: = orig
		if i < over.size() and over[i] is Array and not (over[i] as Array).is_empty():
			sp = String(over[i][0])
		if not sp.begins_with("@"):
			sp = evolve(sp, lv, last, rm.get("hold", []))
		var spec: Dictionary = (e[3] as Dictionary).duplicate() if e.size() >= 4 and e[3] is Dictionary else {}
		spec["evs"] = evs(sp, tier, spec.get("evs", {}), per)
		out.append([sp, lv, [], spec])
		i += 1


	for a in rm.get("add", []):
		if not (a is Dictionary) or tier < int(a.get("from", 1)):
			continue
		var m: Array = a.get("mon", [])
		var lv: = maxi(int(m[1]), mini(int(m[1]) + STEP * tier, avg))
		var sp: = String(m[0])
		if tier > int(a.get("hold_to", 0)):
			sp = evolve(sp, lv, last, rm.get("hold", []))
		var spec: Dictionary = (m[3] as Dictionary).duplicate() if m.size() >= 4 and m[3] is Dictionary else {}
		spec["evs"] = evs(sp, tier, spec.get("evs", {}), per)
		out.append([sp, lv, [], spec])
	return out



static func by_tier(table, tier: int, fallback):
	var best: = 0
	var out = fallback
	if table is Dictionary:
		for k in table:
			var t: = int(k)
			if t <= tier and t > best:
				best = t
				out = table[k]
	return out
