class_name BattleProto
extends RefCounted































const RT_INPUT: = 1
const RT_SNAP: = 2
const SNAP_HZ: = 20.0
const INPUT_HZ: = 30.0
const INTERP_DELAY: = 0.1
const SIZES: = [1, 2, 3, 4, 5, 6]
const ARENA: = "colosseum"
const WEATHER: = "sunny"
const SIDE_HOST: = 0
const SIDE_GUEST: = 1



static func snap_fighter(c, side: int) -> Dictionary:
	if c == null or not is_instance_valid(c):
		return {}
	return {
		"side": side, "species": String(c.species), "level": int(c.level), 
		"pos": c.global_position, "vel": c.velocity, "facing": c.facing, 
		"hp": int(c.hp), "max_hp": int(c.max_hp), "pp_max": float(c.pp_max), "stamina": float(c.stamina), "fly_pp": float(c.combat.fly_pp), 
		"status": String(c.status), "mode": int(c.mode), "air": bool(c.is_airborne()), 
		"move_cd": (c.move_cd as Dictionary).duplicate(), "gcd_t": float(c.gcd_t), 
		"gcd_duration": float(c.combat.gcd_duration), "evade_cd_t": float(c.combat.evade_cd_t), 
		"cooldown_move": String(c.combat.cooldown_move), 
		"sel": String(c.selected_move), "stagger_t": float(c.stagger_t), 
		"prep_id": String(c.combat.prepare_id), "prep_t": float(c.combat.prepare_t), 
	}



static func apply_fighter(c, d: Dictionary) -> void :
	if c == null or d.is_empty():
		return
	c.max_hp = int(d.get("max_hp", c.max_hp))
	c.hp = int(d.get("hp", c.hp))
	c.pp_max = float(d.get("pp_max", c.pp_max))
	c.stamina = float(d.get("stamina", c.stamina))
	c.combat.fly_pp = float(d.get("fly_pp", c.combat.fly_pp))
	c.status = String(d.get("status", ""))
	c.move_cd = (d.get("move_cd", {}) as Dictionary).duplicate()
	c.gcd_t = float(d.get("gcd_t", 0.0))
	c.combat.gcd_duration = float(d.get("gcd_duration", 2.0))
	c.combat.evade_cd_t = float(d.get("evade_cd_t", 0.0))
	c.combat.cooldown_move = String(d.get("cooldown_move", ""))
	c.selected_move = String(d.get("sel", ""))
	c.stagger_t = float(d.get("stagger_t", 0.0))
	c.combat.prepare_id = String(d.get("prep_id", ""))
	c.combat.prepare_t = float(d.get("prep_t", 0.0))



static func v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a is Array and a.size() >= 3 else Vector3.ZERO


static func v2(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1])) if a is Array and a.size() >= 2 else Vector2.ZERO
