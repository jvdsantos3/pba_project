extends RefCounted
class_name StyleA






const ROCK_THROW_H: = 0.43

const DEFAULTS: = {
	"twister": false, 
	"dragon_breath": false, 
	"heat_haze": false, 
	"hop": 0.5, 
	"hop_h": 0.0, 
	"hop_lean": 0.0, 
	"pose_from": 0.0, 
	"tumble": {}, 
	"travel_ms": 0.0, 
	"ghosts": 5, 
	"ghost_ms": 28.0, 
	"ghost_tint": Color(0.667, 0.549, 1.0), 
	"ghost_alpha": 0.55, 
	"spark": 1.0, 
	"debris": 10, 
	"stop": 0.07, 
	"shake": 0.08, 
	"knockback": 0.27, 
	"ring": true, 
	"art": "", 
	"travel_ease": {}, 
	"arc": 0.0, 
	"spin": false, 
	"spin_turns": 1, 
	"leap_spin": 0, 
	"pose": "", 
	"prep_pose": "", 
	"head_first": {}, 
	"head_glint": {}, 
	"whiff_fx": true, 
	"hit_fx": false, 
	"feathers": {}, 
	"launch": {}, 
	"final_spark": 1.0, 
	"star_power": [], 
	"tomb": false, 
	"body_spin": false, 
	"live_wire": false, 
	"heavy_wire": {}, 
	"charge_aura": false, 
	"dash_wire": {}, 
	"sky_strike": false, 
	"each_hit": false, 
	"volley": false, 
	"burst": {}, 
	"punch": 1.0, 
	"vines": {}, 
	"head_scale": 1.0, 
	"ball": {}, 
	"orbs": {}, 
	"sun_gather": false, 
	"petal_storm": false, 
	"stream_art": {}, 
	"icicles": {}, 
	"boulders": false, 
	"eggs": false, 
	"egg_blast": false, 
	"waterfall": {}, 
	"guillotine": {}, 
	"hoof": {}, 
	"needle_art": "needle", 
	"needle_scale": 1.0, 
	"needles": false, 
	"wind_hit": {}, 
	"teleport": false, 
	"flight_ms": 130.0, 
	"aoe_art": "", 
	"aoe_cfg": {}, 
	"quake": {}, 
	"no_slam": false, 
	"quake_tremble": false, 
	"blast": false, 
	"rampage": false, 
	"thrash": false, 
	"chain_bolt": {}, 
	"glint": {}, 
	"skid": {}, 
	"blink": 0.0, 
	"crescent": {}, 
	"fist": {}, 
	"shock_ring": {}, 
	"chevron": {}, 
	"pin": {}, 
	"cut_through": {}, 
	"water_cloak": {}, 
	"bolt_trail": {}, 
	"body_flash": {}, 
	"twist": {}, 
	"wind_back": {}, 
	"rake": {}, 
	"gouges": {}, 
	"talon": {}, 
	"jaws": {}, 
	"shadow_jaws": {}, 
	"halving_bite": {}, 
	"pincer": {}, 
	"iron_slam": false, 
	"fist_drop": false, 
	"drill_cone": false, 
	"aqua_tail": false, 
	"poison_jab": false, 
	"seismic_toss": false, 
	"ring_scale": -1.0, 
	"close_barrage": false, 
	"comet": false, 
	"sole_print": false, 
	"roundhouse": false, 
	"grudge_fist": false, 
	"palm_shatter": false, 
	"x_chop": false, 
	"flail": false, 
	"squeeze": {}, 
	"ring_final": false, 
	"rise": {}, 
	"axis_drill": {}, 
	"contact_sheet": {}, 
	"spark_col": "", 
	"ring_col": "", 
	"wing_lift": {}, 
	"sfx": "", 
}




static func params(mv: Dictionary, species: = "") -> Dictionary:
	var p: = DEFAULTS.duplicate()
	var tier: = impact_tier(float(mv.get("power", 0)))
	p.stop = tier.stop
	p.shake = tier.shake
	var o = mv.get("style_a")
	if o is Dictionary:
		_apply(p, o)
		var tail = o.get("tail")
		if tail is Dictionary and species != "" and species in tail.get("species", []):
			_apply(p, tail)
	var tint = p.ghost_tint
	if tint is Array:
		p.ghost_tint = Color(float(tint[0]), float(tint[1]), float(tint[2]))
	return p




static func impact_tier(power: float) -> Dictionary:
	if power >= 100.0:
		return {"stop": 0.13, "shake": 0.13}
	if power >= 70.0:
		return {"stop": 0.1, "shake": 0.1}
	return {"stop": 0.07, "shake": 0.08}




static func impact_mult(crit: bool, eff: float) -> float:
	if crit or eff > 1.0:
		return 1.5
	if eff > 0.0 and eff < 1.0:
		return 0.75
	return 1.0


static func _apply(p: Dictionary, o: Dictionary) -> void :
	for k in o:
		if DEFAULTS.has(k):
			p[k] = o[k]




static func electro_k(user) -> float:
	var foe = user.combat.opponent if user != null and user.combat != null else null
	if not is_instance_valid(foe):
		return 1.2
	var ratio: float = user.stat("spe") / maxf(foe.stat("spe"), 1.0)
	return lerpf(0.8, 1.7, clampf((ratio - 0.75) / 2.25, 0.0, 1.0))




static func windup(mv: Dictionary) -> bool:
	return String(mv.get("kind", "")) in ["dash", "arc", "multi_arc", "projectile", "stream", "homing"] or mv.has("style_a")




static func windup_compression(progress: float) -> float:
	var t: = clampf(progress, 0.0, 1.0) * 0.3
	if t < 0.033:
		return 1.18 * t / 0.033
	if t < 0.083:
		return 1.18 - 0.18 * (t - 0.033) / 0.05
	return 1.0
