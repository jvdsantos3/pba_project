class_name WildWounded
extends RefCounted






const POISON: = "poison"
const PARALYSIS: = "paralysis"
const BURN: = "burn"
const LOW_HP: = "hp"
const CONDITIONS: = [POISON, PARALYSIS, BURN, LOW_HP]


const TAGS: = {POISON: "POISON", PARALYSIS: "PARALYSIS", BURN: "BURN", LOW_HP: "LOW HP"}


const TINTS: = {
	POISON: Color(0.66, 0.42, 1.0), 
	PARALYSIS: Color(1.0, 0.88, 0.25), 
	BURN: Color(1.0, 0.45, 0.3), 
	LOW_HP: Color(1.0, 0.32, 0.32), 
}


const CRY_EVERY: = 20.0
const CRY_RANGE: = 60.0
const CRY_DB: = -16.0


const LIFETIME: = 180.0


const START_FRIEND: = 10


static func tag(cond: String) -> String:
	return String(TAGS.get(cond, "LOW HP"))


static func tint(cond: String) -> Color:
	return TINTS.get(cond, Color(1, 0.32, 0.32))


static func is_condition(cond: String) -> bool:
	return CONDITIONS.has(cond)



static func pick_condition(r: float) -> String:
	var i: = clampi(int(float(r) * float(CONDITIONS.size())), 0, CONDITIONS.size() - 1)
	return String(CONDITIONS[i])




static func cures(cond: String, effect: Dictionary) -> bool:
	if cond == LOW_HP:
		return int(effect.get("hp", 0)) > 0
	return String(effect.get("cure", "")) == cond



static func has_cure(cond: String, bag: Dictionary, effect_of: Callable) -> bool:
	for id in bag:
		if int(bag[id]) <= 0:
			continue
		var eff: Dictionary = effect_of.call(String(id))
		if cures(cond, eff):
			return true
	return false
