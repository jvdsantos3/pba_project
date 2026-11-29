class_name AiCaster
extends "res://scripts/combat/ai/ai_brawler.gd"










var _last_band: = Vector2(1.8, 3.0)
var _rushed: = false
var _retreat_roll: = true


func band(_c, base: Vector2) -> Vector2:
	_last_band = Vector2(base.x * float(p.get("band_near", 0.95)), base.y * float(p.get("band_far", 1.0)))
	return _last_band


func steer(_c, d: float, dir: Vector3, side_v: Vector3, b: Vector2, _low_hp: bool, 
		want: Vector3, delta: float) -> Vector3:
	var rushed: = d < b.x
	if rushed and not _rushed:
		_retreat_roll = randf() < float(p.get("retreat_chance", 1.0))
	_rushed = rushed
	if _idle_t > 0.0:
		_idle_t -= delta
		return Vector3.ZERO
	if randf() < float(p.get("idle_chance", 0.0)) * delta:
		_idle_t = float(p.get("idle_time", 0.6))
		return Vector3.ZERO
	if rushed and _retreat_roll:
		return ( - dir + side_v * 0.5).normalized()
	if d > b.y:
		return (dir + side_v * 0.3).normalized()
	return _orbit(side_v, want, delta)


func pick_move(c, pool: Array, dmg: Dictionary, best: String) -> String:
	if _rushed and not bool(p.get("status_rushed", false)):
		return best
	return super.pick_move(c, pool, dmg, best)


func evade_reason(c, base: bool) -> bool:
	var rush: = false
	if bool(p.get("rush_dodge", true)) and _rushed and is_instance_valid(c.opponent):
		rush = c.body.global_position.distance_to(c.opponent.global_position) < _last_band.x * 0.8
	return super.evade_reason(c, base or rush)
