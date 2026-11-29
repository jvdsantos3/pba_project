extends RefCounted







const ACT_MIN: = 15.0
const ACT_MAX: = 40.0
const ACT_HOLD_MIN: = 3.0
const ACT_HOLD_MAX: = 6.0
const ACT_RANGE: = 30.0
const PARTNER_RANGE: = 8.0
const DRINK_RANGE: = 6.0
const GRAZE_RANGE: = 3.0
const STARTLE_RANGE: = 3.5
const STARTLE_SPEED: = 5.0
const STARTLE_HOLD: = 1.2
const RUN_SPEED: = 1.4
const WALK_SPEED: = 0.6
const CHASE_SPEED: = 0.9
const CURIOUS_STANDOFF: = 3.0
const FX_EVERY: = 1.2
const BUBBLE_H: = 0.5
const UNIVERSAL_WEIGHT: = 2.0


const NIGHT_START: = 1140.0
const DAWN: = 360.0
const WAKE_SPREAD: = 30.0
const WAKE_RANGE: = 3.5


const NOCTURNAL: = ["Zubat", "Golbat", "Oddish", "Gloom", "Vileplume", "Venonat", "Venomoth", 
	"Meowth", "Persian", "Koffing", "Weezing", "Ekans", "Arbok"]
const BASK_MIDDAY_WEIGHT: = 3.0


const POOLS: = {
	"flying": ["perch", "forage", "curious", "play"], 
	"water": ["splash", "drink", "curious"], 
	"ground": ["dig", "forage", "bask"], 
	"rock": ["dig", "forage", "bask"], 
	"grass": ["graze", "bask", "play"], 
	"bug": ["forage", "groom", "play"], 
	"poison": ["faceoff", "groom", "forage"], 
	"electric": ["run", "play"], 
	"fighting": ["run", "faceoff", "play"], 
	"fire": ["bask", "run", "faceoff"], 
	"psychic": ["curious", "play", "rest"], 
	"normal": ["graze", "forage", "curious", "play", "run"], 
	"ice": ["rest", "play"], 
	"dragon": ["faceoff", "run"], 
	"steel": ["bask", "faceoff"], 
}


const PAIR_ACTS: = ["faceoff", "groom"]



const KIND_ACTS: = {
	"rock": ["bask", "perch", "dig", "rest"], 
	"stump": ["perch", "forage", "groom", "curious"], 
	"log": ["forage", "dig", "rest", "play"], 
	"pond": ["drink", "splash", "curious"], 


	"tree": ["shelter", "rest", "forage", "perch", "groom"], 
}
const POI_BIAS: = 4.0
const POI_GAP: = 0.4


const FX: = {
	"run": "wildrun", 
	"perch": "wildperch", 
	"play": "wildplay", 
	"splash": "wildsplash", 
	"forage": "wildforage", 
	"graze": "wildgraze", 
	"drink": "wilddrink", 
	"dig": "dig", 
	"rest": "wildrest", 
	"bask": "wildbask", 
	"curious": "wildcurious", 
	"faceoff": "wildfaceoff", 
	"groom": "wildgroom", 
	"shelter": "wildshelter", 
	"sleep": "wildsleep", 
	"startle": "wildstartle", 
}







const MARK: = {
	"run": {"kind": "ambient", "fps": 24, "deform": "punch", "size": 0.45, "anchor": "feet"}, 
	"perch": {"kind": "ambient", "fps": 10, "deform": "breathe", "size": 0.5, "anchor": "head"}, 
	"play": {"kind": "ambient", "fps": 24, "deform": "punch", "size": 0.55, "anchor": "head"}, 
	"splash": {"kind": "ambient", "fps": 18, "deform": "punch", "size": 0.5, "anchor": "feet"}, 
	"forage": {"kind": "ambient", "fps": 18, "deform": "punch", "size": 0.45, "anchor": "head"}, 
	"graze": {"kind": "ambient", "fps": 14, "deform": "breathe", "size": 0.5, "anchor": "feet"}, 
	"drink": {"kind": "ambient", "fps": 18, "deform": "breathe", "size": 0.45, "anchor": "feet"}, 
	"dig": {"kind": "ambient", "fps": 20, "deform": "punch", "size": 0.5, "anchor": "feet"}, 
	"rest": {"kind": "ambient", "fps": 14, "deform": "breathe", "size": 0.6, "anchor": "head"}, 
	"bask": {"kind": "ambient", "fps": 10, "deform": "breathe", "size": 0.55, "anchor": "body"}, 
	"curious": {"kind": "callout", "fps": 10, "deform": "breathe", "size": 0.5, "anchor": "head"}, 
	"faceoff": {"kind": "callout", "fps": 24, "deform": "punch", "size": 0.7, "anchor": "between"}, 
	"groom": {"kind": "ambient", "fps": 18, "deform": "breathe", "size": 0.5, "anchor": "head"}, 
	"shelter": {"kind": "ambient", "fps": 14, "deform": "breathe", "size": 1.0, "anchor": "body"}, 
	"sleep": {"kind": "ambient", "fps": 10, "deform": "breathe", "size": 0.6, "anchor": "head"}, 
	"startle": {"kind": "beat", "fps": 24, "deform": "punch", "size": 0.55, "anchor": "body"}, 
}


const PUNCH_MARK: = [Vector2(0.86, 0.9), Vector2(1.14, 0.92), Vector2(0.94, 1.16), Vector2.ONE]
const PUNCH_BODY: = [Vector2(1.03, 0.96), Vector2(0.97, 1.05), Vector2(1.02, 0.98), Vector2.ONE]



static func pool(types: Array) -> Array:
	var out: = []
	for t in types:
		for a in POOLS.get(str(t), []):
			if not out.has(a):
				out.append(a)
	return out



static func universal(wet: bool) -> Array:
	return ["shelter"] if wet else []



static func can_do(act: String, here: Dictionary) -> bool:
	if PAIR_ACTS.has(act):
		return bool(here.get("partner", false))
	if act == "graze":
		return bool(here.get("grass", false))
	if act == "drink":
		return bool(here.get("water", false))
	return true


static func weight(act: String, period: String) -> float:
	if act == "shelter":
		return UNIVERSAL_WEIGHT
	if act == "bask" and period == "midday":
		return BASK_MIDDAY_WEIGHT
	return 1.0



static func poi_bias(act: String, kinds: Array) -> float:
	for k in kinds:
		if KIND_ACTS.get(String(k), []).has(act):
			return POI_BIAS
	return 1.0




static func choose(types: Array, period: String, wet: bool, here: Dictionary, roll: float) -> String:
	var cands: = []
	var total: = 0.0
	var kinds: Array = here.get("pois", [])
	for a in pool(types) + universal(wet):
		if cands.has(a) or not can_do(a, here):
			continue
		cands.append(a)
		total += weight(a, period) * poi_bias(a, kinds)
	if total <= 0.0:
		return ""
	var r: = roll * total
	for a in cands:
		r -= weight(a, period) * poi_bias(a, kinds)
		if r < 0.0:
			return a
	return cands[-1]


static func gap(roll: float, near_poi: = false) -> float:
	return lerpf(ACT_MIN, ACT_MAX, roll) * (POI_GAP if near_poi else 1.0)


static func hold(roll: float) -> float:
	return lerpf(ACT_HOLD_MIN, ACT_HOLD_MAX, roll)


static func in_sight(d: float) -> bool:
	return d <= ACT_RANGE



static func startled(d: float, player_speed: float) -> bool:
	return d < STARTLE_RANGE and player_speed >= STARTLE_SPEED



static func wake_at_for(roll: float) -> float:
	return DAWN + WAKE_SPREAD * roll




static func should_sleep(species: String, minutes: float, wake_at: float) -> bool:
	if NOCTURNAL.has(species):
		return false
	var m: = fposmod(minutes, 1440.0)
	return m >= NIGHT_START or m < wake_at



static func should_wake(d: float) -> bool:
	return d < WAKE_RANGE
