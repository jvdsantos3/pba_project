class_name AiFlyer
extends "res://scripts/combat/ai/ai_caster.gd"















enum State{ORBIT, DIVE, OUT}

var _state: = State.ORBIT
var _state_t: = 0.0
var _orbit_wait: = -1.0
var _grounded_t: = 0.0


func steer(c, d: float, dir: Vector3, side_v: Vector3, b: Vector2, _low_hp: bool, 
		_want: Vector3, delta: float) -> Vector3:
	_rushed = d < b.x
	_state_t += delta
	var radius: = (b.x + b.y) * 0.5
	var side: = side_v.normalized()
	match _state:
		State.DIVE:
			var fired: bool = c.gcd_t > 0.0 or c._recover_t > 0.0
			if fired or _state_t > float(p.get("dive_timeout", 2.0)):
				_go(State.OUT)
				return ( - dir + side * 0.7).normalized()
			return (dir + side * 0.15).normalized()
		State.OUT:
			if d >= radius * 0.9 or _state_t > 1.5:
				_go(State.ORBIT)
			return ( - dir + side * 0.7).normalized()

	if _orbit_wait < 0.0:
		_orbit_wait = randf_range(float(p.get("dive_wait_min", 0.5)), float(p.get("dive_wait_max", 1.5)))
	if _state_t >= _orbit_wait and c.ai_move_cooled() and not _rushed\
	and randf() < float(p.get("dive_chance", 1.0)) * delta * 4.0:
		_go(State.DIVE)
		return (dir + side * 0.15).normalized()
	var radial: = dir * clampf((d - radius) / maxf(radius, 0.1), -1.0, 1.0) * 1.5
	var v: = side * float(p.get("orbit_speed", 1.0)) + radial
	if _rushed:
		v = side * 0.5 - dir
	return v.normalized()


func land_now(_c, airborne_s: float) -> bool:
	_grounded_t = 0.0
	var air_max: = float(p.get("fly_air_max", 0.0))
	return air_max > 0.0 and airborne_s > air_max


func takeoff_ok(_c, delta: float) -> bool:
	_grounded_t += delta
	return _grounded_t >= float(p.get("fly_ground_min", 0.0))


func _go(s: State) -> void :
	_state = s
	_state_t = 0.0
	_orbit_wait = -1.0
