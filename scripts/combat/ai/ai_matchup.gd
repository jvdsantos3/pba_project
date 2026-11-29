class_name AiMatchup
extends RefCounted











const Dex: = preload("res://scripts/dex.gd")
const RANGED_KINDS: = ["projectile", "homing", "stream", "zone", "aoe_target"]
const CFG: = {

	"ranged_types": ["water", "fire", "electric", "psychic", "ghost", "ice", "dragon", "poison", "grass"], 
	"kite_eff": 2.0, 
	"jam_eff": 2.0, 
}



const ROLES: = ["auto", "brawler", "caster", "flyer"]



static func available_roles(moves: Array, flies: bool) -> Array:
	var out: Array = ["auto"]
	var melee: = false
	var ranged: = false
	for m in moves:
		if bool(m.ranged):
			ranged = true
		else:
			melee = true
	if melee:
		out.append("brawler")
	if ranged:
		out.append("caster")
	if flies:
		out.append("flyer")
	return out



static func roles_for(species: String, move_ids: Array) -> Array:
	var kit: Array = []
	for id in move_ids:
		var mv: Dictionary = Dex.move_for(String(id), species)
		if float(mv.get("power", 0.0)) > 0.0:
			kit.append({"power": float(mv.power), "ranged": is_ranged(mv)})
	return available_roles(kit, Dex.locomotion(species) == "fly")



static func resolve_role(role: String, available: Array) -> String:
	return role if role in available else "auto"



static func is_ranged(mv: Dictionary) -> bool:
	return String(mv.get("kind", "")) in RANGED_KINDS



static func group(moves: Array, flies: bool) -> String:
	if flies:
		return "flyer"
	var best_power: = -1.0
	var best_ranged: = false
	for m in moves:
		if float(m.power) > best_power:
			best_power = float(m.power)
			best_ranged = bool(m.ranged)
	return "caster" if best_ranged else "brawler"





static func stance(tier: String, seen: Array, foe_types: Array, eff_foe_on_me: float, 
		eff_me_on_foe: float, tool_melee: bool, tool_ranged: bool) -> String:
	if tier == "low" or tier == "":
		return ""
	var foe_ranged: bool
	if tier == "high" and not seen.is_empty():
		var r: = 0
		for m in seen:
			r += int(bool(m.ranged))
		foe_ranged = r * 2 >= seen.size()
	else:
		var hits: = 0
		for t in foe_types:
			hits += int(String(t) in CFG.ranged_types)
		foe_ranged = not foe_types.is_empty() and hits * 2 >= foe_types.size()
	if foe_ranged and tool_melee:
		return "jam"
	if not foe_ranged and eff_foe_on_me >= CFG.kite_eff and tool_ranged:
		return "kite"
	if eff_me_on_foe >= CFG.jam_eff and eff_foe_on_me <= 1.0 and tool_melee:
		return "jam"
	return ""



static func brain_id(group_name: String, stance_name: String, tier: String) -> String:
	var g: = group_name
	if g != "flyer":
		if stance_name == "jam":
			g = "brawler"
		elif stance_name == "kite":
			g = "caster"
	return "%s_%s" % [g, tier]
