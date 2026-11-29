class_name AiBrawler
extends AiBrain






































var _idle_t: = 0.0
var _ready_t: = 0.0
var _ready_wait: = -1.0
var _was_evading: = false
var _counter_t: = 0.0
var _last_status_ms: = -100000
var _water_t: = 0.0
var _water_go: = false
var _water_dir: = Vector3.ZERO
var _winding: = false
var _dodge_roll: = true


func think_delay(_c, used: bool, base: float) -> float:
	return base * float(p.get("think_mult", 1.0))


func cast_ok(c, id: String) -> bool:
	if not bool(p.get("never_exhaust", false)):
		return true
	return c.stamina >= c.Dex.fatigue(c.Dex.move(id))


func may_fire(c, ready: bool, delta: float) -> bool:
	if ready and c.super_coming(float(p.get("super_wait", 0.0))):
		return false
	if ready and bool(p.get("never_exhaust", false)) and c.stamina < c.max_move_fatigue():
		return false
	if not ready:
		_ready_t = 0.0
		_ready_wait = -1.0
		return true
	if _ready_wait < 0.0:
		_ready_wait = randf_range(float(p.get("wait_min", 0.0)), float(p.get("wait_max", 0.0)))
	_ready_t += delta
	return _ready_t >= _ready_wait


func band(_c, base: Vector2) -> Vector2:
	return Vector2(base.x * float(p.get("band_near", 0.55)), base.y * float(p.get("band_far", 0.85)))


func steer(_c, d: float, dir: Vector3, side_v: Vector3, b: Vector2, _low_hp: bool, 
		want: Vector3, delta: float) -> Vector3:
	if _idle_t > 0.0:
		_idle_t -= delta
		return Vector3.ZERO
	if randf() < float(p.get("idle_chance", 0.0)) * delta:
		_idle_t = float(p.get("idle_time", 0.6))
		return Vector3.ZERO
	if bool(p.get("no_retreat", true)) and want.dot(dir) < -0.1:
		return side_v.normalized() * 0.6
	if d > b.x * 1.15:
		return (dir + side_v * 0.3).normalized()
	return _orbit(side_v, want, delta)


var _orbit_sign: = 1.0
var _orbit_t: = 0.0



func _orbit(side_v: Vector3, want: Vector3, delta: float) -> Vector3:
	var o: = float(p.get("orbit", 0.0))
	if o <= 0.0 or side_v.length_squared() < 0.0001:
		return want
	_orbit_t -= delta
	if _orbit_t <= 0.0:
		_orbit_t = randf_range(2.0, 4.0)
		_orbit_sign = - _orbit_sign if randf() < 0.6 else _orbit_sign
	return (side_v.normalized() * _orbit_sign * o + want * (1.0 - o)).limit_length(1.0)





func _prefer_super(c, pool: Array, dmg: Dictionary, best: String) -> String:
	if randf() >= float(p.get("super_chance", 0.0)):
		return best
	var best_id: = best
	var best_dmg: = -1.0
	for id in c.super_effective_moves(pool):
		if float(dmg.get(id, 0.0)) > best_dmg:
			best_dmg = float(dmg.get(id, 0.0))
			best_id = id
	return best_id






func _pick_restraint(c, pool: Array) -> String:
	var holds: Array = c.restraint_moves(pool)
	if holds.is_empty():
		return ""
	if c.foe_speed_ratio() < float(p.get("bind_min_speed_ratio", 0.0)):
		return ""
	if c.hold_ticks_estimate() < float(p.get("bind_survive_ticks", 0.0)):
		return ""
	if randf() >= float(p.get("bind_chance", 0.0)):
		return ""
	return String(holds.pick_random())






func pick_move(c, pool: Array, dmg: Dictionary, best_hit: String) -> String:
	var foe = c.opponent
	if not is_instance_valid(foe):
		return ""
	var best: = _prefer_super(c, pool, dmg, best_hit)
	var hold: = _pick_restraint(c, pool)
	if hold != "":
		return hold
	if best in c.RESTRAINT_MOVES:

		var others: Array = pool.filter( func(id): return id not in c.RESTRAINT_MOVES)
		if others.is_empty():
			return "-"
		best = others[0]
		for id in others:
			if float(dmg.get(id, 0.0)) > float(dmg.get(best, 0.0)):
				best = id
	var oc = foe.combat
	var opening: bool = foe.stagger_t > 0.0 or oc._recover_t > 0.0 or oc.gcd_t > 0.0
	if opening and best != "" and bool(p.get("punish", true)):
		return best
	var now: = Time.get_ticks_msec()
	if (now - _last_status_ms) / 1000.0 < float(p.get("status_gap", 4.0)):
		return best
	if float(c.body.hp) / maxf(c.body.max_hp, 1) < float(p.get("status_min_hp", 0.5)):
		return best
	if randf() >= float(p.get("status_chance", 1.0)):
		return best
	if bool(p.get("status_free_only", true)) and (foe.root_t > 0.0 or oc.dash_t > 0.0 or not oc.prepare_move.is_empty()):
		return best
	var kit: Array = pool.filter( func(id): return c._worth_status(id, best != ""))
	if kit.is_empty():
		return best
	_last_status_ms = now
	return String(kit.pick_random())


func counter(c, ready: bool, delta: float) -> bool:
	var evading: bool = c.evade_t > 0.0
	if _was_evading and not evading and randf() < float(p.get("counter_chance", 0.0)):
		_counter_t = float(p.get("counter_window", 1.0))
	_was_evading = evading
	if _counter_t <= 0.0:
		return false
	_counter_t -= delta
	if ready:
		_counter_t = 0.0
		return true
	return false


func flight_keep(_c, base: float) -> float:
	return float(p.get("fly_keep", base))


func flight_min(_c, base: float) -> float:
	return float(p.get("fly_min", base))


func flight_idle(_c, base: float) -> float:
	return float(p.get("fly_idle", base))





func water_steer(c, _d: float, _dir: Vector3, want: Vector3, delta: float) -> Vector3:
	if c.locomotion != "ground" or c.fish:
		return want
	var edge: Vector3 = c.water_edge()
	if not edge.is_finite():
		return want
	var to: Vector3 = edge - c.body.global_position
	to.y = 0.0
	if c.swimmer:
		_water_t -= delta
		if _water_t <= 0.0:
			_water_t = 2.0
			_water_go = randf() < float(p.get("swim_prefer", 0.0))
		if _water_go and c.on_dry_land():
			if to.length() > 0.3:
				_water_dir = to.normalized()
			if _water_dir != Vector3.ZERO:
				return _water_dir
		return want
	if c.foe_swims() and c.on_dry_land():
		var danger: float = c.SHORE_DANGER * float(p.get("shore_avoid", 0.0))
		if to.length() < danger and to.length() > 0.01:
			return (want - to.normalized() * 1.5).normalized()
	return want


func react_time(_c, base: float) -> float:
	return base * float(p.get("react_mult", 1.0))


func tactic_ok(_c, base: bool) -> bool:
	if not p.has("tactic_reliability"):
		return base
	return randf() < float(p.tactic_reliability)


func evade_reason(c, base: bool) -> bool:
	var wind: bool = is_instance_valid(c.opponent) and c.opponent.root_t > 0.0
	if wind and not _winding:
		_dodge_roll = randf() < float(p.get("dodge_chance", 1.0))
	_winding = wind
	return base and _dodge_roll


func evade_ok(c) -> bool:
	var reserve: = float(p.get("evade_reserve", -1.0))
	if reserve < 0.0:
		return true
	return c.stamina - c.pp_max * c.EVADE_FATIGUE >= c.pp_max * reserve
