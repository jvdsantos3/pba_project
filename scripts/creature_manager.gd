extends Node























const TIER_FRAMES: = [1, 3, 8, 12, 12]

const BASE_HZ: = 60.0

const TIER_DIST: = [0.0, 18.0, 34.0, 55.0]

const NEAR_FULL_RATE: = 14.0


const FREEZE_DIST: = 45.0




const MAX_STEP: = 0.2




static func tier_interval(tier: int, hz: float) -> int:
	return maxi(1, int(round(float(TIER_FRAMES[tier]) * hz / BASE_HZ)))

var _all: Array = []
var _tier: = {}
var _next: = {}
var _accum: = {}
var _frame: = 0
var _cam: Camera3D


var throttled: = true


var light_roam: = not ("--no-light-roam" in OS.get_cmdline_user_args())

var _phase_seq: = 0
var freeze_far: = not ("--no-freeze" in OS.get_cmdline_user_args())
var stagger: = not ("--no-stagger" in OS.get_cmdline_user_args())



var prof_on: = false
var prof_skip_sim: = false
var prof_skip_tier: = false
var stats: = {"ticks": 0, "loop_us": 0, "sim_us": 0, "sims": 0, "gated": 0, "cant": 0, "tier_us": 0, "max_loop_us": 0, "max_sims": 0, "ticks_over_2ms": 0}
var _sims_this_tick: = 0
var last_loop_us: = 0
var last_sims: = 0
var by_kind: = {}
var slow_sims: Array = []


func _ready() -> void :


	process_priority = -9







func _process(delta: float) -> void :
	for i in range(_all.size() - 1, -1, -1):
		var c = _all[i]
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			continue
		if not c.has_method("advances_per_frame") or not c.advances_per_frame():
			continue
		if not c.can_process():
			continue
		c.sim(delta)


func _physics_process(delta: float) -> void :
	var t_loop: = Time.get_ticks_usec() if prof_on else 0
	_frame += 1
	var cam: = _camera()
	for i in range(_all.size() - 1, -1, -1):
		var c = _all[i]
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			if is_instance_valid(c):
				var gone: int = c.get_instance_id()
				_tier.erase(gone)
				_next.erase(gone)
				_accum.erase(gone)
			_all.remove_at(i)
			continue
		if not c.can_process():
			if prof_on:
				stats.cant += 1
			continue
		var id: int = c.get_instance_id()
		if c.has_method("advances_per_frame") and c.advances_per_frame():


			continue
		var t: = 0
		if throttled:
			var t_tier: = Time.get_ticks_usec() if prof_on else 0
			t = _tier_for(c, cam)
			if prof_on:
				stats.tier_us += Time.get_ticks_usec() - t_tier
		if t != int(_tier.get(id, 0)):
			_tier[id] = t
			if t > 0:



				_next[id] = _frame + 1 + (_phase_seq % tier_interval(t, float(Engine.physics_ticks_per_second))) if stagger else _frame + t
				_phase_seq += 1
		if t >= 4:
			_accum[id] = 0.0
			if prof_on:
				stats.gated += 1
			continue
		if t > 0 and _frame < int(_next.get(id, 0)):
			_accum[id] = float(_accum.get(id, 0.0)) + delta
			if prof_on:
				stats.gated += 1
			continue
		var dt: float = delta + float(_accum.get(id, 0.0))
		_accum[id] = 0.0
		if dt > MAX_STEP:
			_accum[id] = dt - MAX_STEP
			dt = MAX_STEP
		_next[id] = _frame + tier_interval(t, float(Engine.physics_ticks_per_second))
		if c is Creature:
			c.light_roam = light_roam and t > 0
			c.offscreen_far = light_roam and t >= 3
		if prof_skip_sim:
			continue
		if prof_on:
			var t_sim: = Time.get_ticks_usec()
			c.sim(dt)
			var sim_dt: = Time.get_ticks_usec() - t_sim
			var kind: = "tier%d loco=%s wild=%s mode=%d floats=%s swim=%s light=%s" % [t, c.combat.locomotion, c.is_wild, int(c.mode), c.combat.floats(), c.combat.swimmer, c._light_roam_ok()]
			var kv: Array = by_kind.get(kind, [0, 0])
			kv[0] += 1
			kv[1] += sim_dt
			by_kind[kind] = kv
			stats.sim_us += sim_dt
			if sim_dt > 2000 and slow_sims.size() < 30:
				slow_sims.append([sim_dt, String(c.species), int(c.mode), t, c.global_position])
			stats.sims += 1
			_sims_this_tick += 1
		else:
			c.sim(dt)
	if prof_on:
		var lu: = Time.get_ticks_usec() - t_loop
		stats.ticks += 1
		stats.loop_us += lu
		stats.max_loop_us = maxi(stats.max_loop_us, lu)
		stats.max_sims = maxi(stats.max_sims, _sims_this_tick)
		if lu > 2000:
			stats.ticks_over_2ms += 1
		last_loop_us = lu
		last_sims = _sims_this_tick
		_sims_this_tick = 0





func _tier_for(c: Node3D, cam: Camera3D) -> int:
	if cam == null or not cam.is_inside_tree():
		return 0
	var p: = c.global_position


	var player: Node3D = Game.get_player() if Game != null else null
	if player != null and player.global_position.distance_to(p) < NEAR_FULL_RATE:
		return 0
	if c.has_method("sim_tier_locked") and c.sim_tier_locked():
		return 0
	if not cam.is_position_in_frustum(p):
		if freeze_far and c is Creature and not c.leaving and cam.global_position.distance_to(p) > FREEZE_DIST:
			return 4
		return 3
	var d: = cam.global_position.distance_to(p)
	for t in range(TIER_DIST.size() - 1, 0, -1):
		if d >= TIER_DIST[t]:
			return t
	return 0


func _camera() -> Camera3D:
	if _cam != null and is_instance_valid(_cam) and _cam.is_inside_tree():
		return _cam
	_cam = get_viewport().get_camera_3d() if is_inside_tree() else null
	return _cam


func add(c: Node) -> void :
	if not _all.has(c):
		_all.append(c)


func remove(c: Node) -> void :
	_all.erase(c)



func count() -> int:
	return _all.size()


func tiers() -> Dictionary:
	var out: = {}
	for c in _all:
		if is_instance_valid(c):
			out[String(c.name)] = int(_tier.get(c.get_instance_id(), 0))
	return out
