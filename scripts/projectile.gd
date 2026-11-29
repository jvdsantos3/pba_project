extends Node3D






const Dex: = preload("res://scripts/dex.gd")
const ProjectileClash: = preload("res://scripts/projectile_clash.gd")

const CLASH_R: = 0.8

const CLASH_DASH_R: = 1.0

const HIT_OFFSET: = 0.6



const ART_R: = 0.15
const CLOSE_MAX: = 0.2

var user: Node
var mv: Dictionary
var vel: = Vector3.ZERO
var homing: = false
var _follow_redirected: = false
var speed: = 12.0
var range_m: = 10.0
var turn: = 4.0
var target: Node3D

var miss_target: Node



var hide_body: = false
var legacy_fx: = true
var _travelled: = 0.0


var _prev_pos: = Vector3.ZERO
var _col: = Color.WHITE
var _moves: Node
var _vfx: Node


var _bsp: = 1.0
var fx: = ""



var only_target: Node3D = null
var style_art: = ""
var _head_scale: = 1.0

var live_wire: = false

var chain_bolt: = false

var travel_ease: = {}


var arc_h: = 0.0
var _arc_now: = 0.0

var final_hit: = true
var leaf_i: = 0

var launched: = false
var hit_radius: = 0.75
var _flight_t: = 0.0
var _flight: = 0.9
var launch_delay: = 0.0
var _art: Node
var _from: = Vector3.ZERO
var _aim: = Vector3.ZERO
var _curve_c: = Vector3.ZERO
var _curve_end: = Vector3.ZERO
var _curved: = false
var _curve_len: = 1.0
var _shot_len: = 1.0
var _delay: = 0.0
var _started: = false
var _lob_from_y: = 0.0
var _lob_to_y: = 0.0
var _lob_dist: = 1.0
var _spin_axis: = Vector3.RIGHT
var _hit_done: = false

var cooldown_resolved: = false


var clashing: = false
var _closing: Node = null
var _close_t: = 0.0
var _close_prev: = INF
var held: = false
var speed_scale: = 1.0
var power_scale: = 1.0


var _landing: = false
var _grounded: = false
var _fall_vel: = 0.0
var _fall_flat_vel: = Vector3.ZERO
var _flight_vel: = Vector3.ZERO
var _floor_fallback: = 0.0

var _rejected: = {}
var _rings: Array = []
var _strand_segs: Array = []
var _strand_mat: StandardMaterial3D


func setup(u: Node, m: Dictionary, dir: Vector3, is_homing: bool) -> void :
	user = u
	mv = m
	homing = is_homing
	speed = float(m.get("speed", 12.0)) * Dex.dist_scale
	range_m = float(m.get("range", 10.0))
	turn = float(m.get("turn", 4.0))
	fx = String(m.get("fx", ""))
	vel = dir * speed
	_col = Dex.type_color(m.get("type", "normal"))
	var sa: Dictionary = StyleA.params(m)
	style_art = String(sa.get("art", ""))
	_head_scale = float(sa.get("head_scale", 1.0))
	live_wire = bool(sa.get("live_wire", false))
	chain_bolt = not (sa.get("chain_bolt", {}) as Dictionary).is_empty()
	travel_ease = sa.get("travel_ease", {})
	arc_h = float(sa.get("arc", 0.0))
	_delay = launch_delay


func _ready() -> void :
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	reset_physics_interpolation.call_deferred()
	_moves = get_node("/root/Moves")
	_vfx = get_node("/root/Vfx")
	var b: = get_node_or_null("/root/Battle")
	_bsp = b.fight_speed() if b else 1.0
	if not hide_body and style_art == "":
		match fx:
			"rock":
				_build_rock()
			"silk":
				_build_silk()
			"rings":
				_build_rings()
			_:
				_build_generic()
	if String(mv.id) in ["leech_life", "supersonic"]:
		add_to_group("style_a_projectile")
	if live_wire:
		add_to_group("live_wire_shot")
	if chain_bolt:
		add_to_group("chain_bolt_shot")
	if style_art != "":
		add_to_group("style_a_projectile")
		add_to_group("clash_shot")
		var hh: float = user.look_height() if is_instance_valid(user) and user.has_method("look_height") else 1.0
		if style_art == "dragon_rage":
			_art = _vfx.dragon_rage(user, "travel", self, global_position, hh)
		elif style_art == "fire_blast":
			_art = _vfx.fire_blast(user, "travel", self, null, global_position, hh, vel.normalized())
		elif style_art == "psy_bubble":
			_art = _vfx.style_a_psy_bubble(self, hh, StyleA.params(mv).get("ball", {}))
		else:


			if style_art == "sludge":
				hh = minf(hh, 1.3)
			_art = _vfx.style_a_projectile(self, style_art, hh, vel.normalized(), leaf_i)
		if _art != null and style_art not in ["fire_blast", "dragon_rage", "psy_bubble"]:
			_art.start_world = global_position
			_art.head_scale = _head_scale
			if style_art == "electro_ball":
				_art.k = StyleA.electro_k(user)
			_art.shot_range = range_m
			_art.ground_y = user.ground_y() if is_instance_valid(user) else 0.0
	if is_instance_valid(user):
		if is_instance_valid(only_target):
			target = only_target
		elif is_instance_valid(user.opponent):
			target = user.opponent
		else:
			var ts: Array = _moves.targets_of(user)
			target = ts[0] if not ts.is_empty() else null


func _unshaded(col: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	return m


func _build_generic() -> void :
	var mi: = MeshInstance3D.new()
	var r: = 0.12 if homing else 0.17
	if mv.get("type", "") == "grass" or mv.get("category", "") == "status":
		r = 0.12
	var sm: = SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 8
	sm.rings = 4
	sm.material = _unshaded(_col.lightened(0.35))
	mi.mesh = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	add_child(_vfx.make_trail(_col))



func _build_rock() -> void :
	var piece: Dictionary = _vfx.rock_piece(self, 0.45, false, false)
	if piece.is_empty() or not is_instance_valid(piece.get("inst")):
		_build_generic()
		return
	_spin_axis = Vector3(0.5, 1.0, 0.3).normalized()



func _build_silk() -> void :
	_strand_mat = _unshaded(Color(0.957, 0.945, 0.902))
	_strand_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tip: = MeshInstance3D.new()
	var sm: = SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = _strand_mat
	tip.mesh = sm
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tip)
	for i in 5:
		var seg: = MeshInstance3D.new()
		var cm: = CylinderMesh.new()
		cm.top_radius = 0.025
		cm.bottom_radius = 0.025
		cm.height = 1.0
		cm.radial_segments = 5
		cm.material = _strand_mat
		seg.mesh = cm
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(seg)
		_strand_segs.append(seg)



func _build_rings() -> void :
	for i in 5:
		var mi: = MeshInstance3D.new()
		var tm: = TorusMesh.new()
		tm.inner_radius = 0.9
		tm.outer_radius = 1.0
		tm.rings = 24
		tm.ring_segments = 6
		var m: = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.965, 0.784, 0.9)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tm.material = m
		mi.mesh = tm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation.x = PI / 2.0
		mi.position = Vector3(0, 0, - speed * 0.07 * float(i))
		add_child(mi)
		_rings.append({"mi": mi, "mat": m, "i": i})
	rotation.y = atan2(vel.x, vel.z)






var debug_physics_move: = false


func _process(delta: float) -> void :
	if not debug_physics_move:
		_advance(delta)


func _physics_process(delta: float) -> void :
	if debug_physics_move:
		_advance(delta)



func _advance(delta: float) -> void :
	if not is_instance_valid(user):
		queue_free()
		return
	if style_art == "dragon_rage":
		var battle: = get_node_or_null("/root/Battle")
		if battle != null and not battle.in_battle:
			queue_free()
			return
	if held:
		return
	_prev_pos = global_position
	var d: = delta * _bsp
	if not _started:
		_started = true
		_from = global_position



		_lob_from_y = global_position.y
		_lob_to_y = global_position.y
		_lob_dist = maxf(range_m, 0.01)
		_aim = global_position + vel.normalized() * range_m
		if is_instance_valid(target) and target.alive():


			var aim_h: = HIT_OFFSET
			if target.has_method("look_height"):
				aim_h = target.look_height() * 0.4
			var aim: = target.global_position + Vector3(0, aim_h, 0)
			_aim = aim
			if is_instance_valid(miss_target):


				var flat: = Vector3(vel.x, 0.0, vel.z)
				if flat.length() > 0.001:
					var miss_dist: = Vector2(_aim.x - global_position.x, _aim.z - global_position.z).length()
					_aim = Vector3(global_position.x, _aim.y, global_position.z) + flat.normalized() * miss_dist
			_lob_to_y = aim.y
			_lob_dist = maxf(Vector2(aim.x - global_position.x, aim.z - global_position.z).length(), 0.01)


			if not homing:
				var flat: = Vector3(vel.x, 0.0, vel.z)
				var hspeed: = flat.length()
				if hspeed > 0.01:
					vel.y = (aim.y - global_position.y) / maxf(_lob_dist / hspeed, 0.05)
		if style_art == "rock_throw" and is_instance_valid(miss_target):


			var heading: = Vector3(vel.x, 0.0, vel.z).normalized()
			var dist: = Vector2(_aim.x - global_position.x, _aim.z - global_position.z).length()
			_aim = Vector3(global_position.x, user.ground_y(), global_position.z) + heading * dist
		if String(mv.id) == "supersonic":
			_vfx.moon_sound(_from, _aim, user.look_height(), speed)
		_shot_len = global_position.distance_to(_aim)
		_arc_now = arc_h * _shot_len
		if style_art == "razor_leaf":
			_init_leaf_curve()
			_shot_len = _curve_len
	var attractor: = preload("res://scripts/combat/combatant.gd").follow_me_target(user)
	if style_art == "air_cutter":
		attractor = null
	if attractor != null and is_instance_valid(target) and target.side == attractor.side and target != attractor and not _hit_done:
		if miss_target == target:
			miss_target = attractor
		target = attractor
		homing = true
		turn = maxf(turn, 20.0)
		_closing = null
		_follow_redirected = true
		_curved = false
	if _follow_redirected and is_instance_valid(target) and target.alive() and target != miss_target and not _landing:
		_from = global_position
		_aim = target.global_position + Vector3.UP * target.look_height() * 0.4
		_shot_len = maxf(_from.distance_to(_aim), 0.01)
		_travelled = 0.0

	if homing and is_instance_valid(target) and target.alive() and target != miss_target:
		var aim_y: = HIT_OFFSET
		if target.has_method("look_height"):
			aim_y = target.look_height() * 0.4
		var want: = (target.global_position + Vector3(0, aim_y, 0) - global_position).normalized() * speed
		vel = vel.lerp(want, clampf(turn * d, 0.0, 1.0)).normalized() * speed
	if style_art in ["swift", "magical_leaf"]:
		_step_swift(d)
	elif style_art in ["fire_blast", "dragon_rage"]:


		if _landing:
			_fall_step(d)
		else:
			var step: = vel * d * speed_scale
			global_position += step
			_travelled += step.length()
			_flight_vel = vel
			var floor_y: = Transitions.ground_y(global_position, user.ground_y())
			if global_position.y <= floor_y + 0.02:
				global_position.y = floor_y
				_land()
	elif style_art != "":
		_step_style_a(d)
	else:
		var step: = vel * d
		match fx:
			"rock", "lob":
				global_position.x += step.x
				global_position.z += step.z
				_travelled += Vector2(step.x, step.z).length()
				var p: = clampf(_travelled / maxf(_lob_dist, 0.01), 0.0, 1.0)
				global_position.y = lerpf(_lob_from_y, _lob_to_y, p) + sin(p * PI) * float(mv.get("lob_height", 1.2))
				rotate_object_local(_spin_axis, d * 9.0)
			"rings":
				global_position += step
				_travelled += step.length()
				_update_rings()
			"silk":
				global_position += step
				_travelled += step.length()
				_update_silk()
			_:
				global_position += step
				_travelled += step.length()


	if _grounded or is_queued_for_deletion():
		return
	if ProjectileClash.eligible(self):
		for t in _moves.targets_of(user):
			var th2: float = t.look_height() * 0.4 if t.has_method("look_height") else HIT_OFFSET
			if ProjectileClash.dasher_ok(t) and _seg_dist(_prev_pos, global_position, t.global_position + Vector3(0, th2, 0)) < CLASH_DASH_R:
				ProjectileClash.clash_dash(self, t)
				return
		for o in get_tree().get_nodes_in_group("clash_shot"):
			if o != self and ProjectileClash.eligible(o) and o.user.side != user.side\
			and _seg_dist(_prev_pos, global_position, o.global_position) < CLASH_R:
				ProjectileClash.try_start(self, o)
				return
	if fx != "rings" or not _hit_done:
		for t in _moves.targets_of(user):
			if only_target != null and t != only_target:
				continue
			if t == miss_target:
				continue
			var th: = HIT_OFFSET
			if t.has_method("look_height"):
				th = t.look_height() * 0.4


			var rad: = hit_radius
			if t.has_method("body_radius"):
				rad = maxf(rad, t.body_radius() + 0.1)
			var inside: bool = _seg_dist(_prev_pos, global_position, t.global_position + Vector3(0, th, 0)) < rad
			var tid: int = t.get_instance_id()
			if not inside:
				_rejected.erase(tid)
				continue
			if _rejected.has(tid):
				continue
			if not _touching(t, th, d):
				continue
			if not _moves.hit(user, t, mv, vel.normalized(), power_scale, final_hit):
				_rejected[tid] = true
				continue
			cooldown_resolved = true
			_splash(t)
			if fx == "rings":
				_hit_done = true
			else:
				_on_hit(t)
				return
	if _travelled > range_m and not _landing and not is_instance_valid(_closing):
		_on_end()




func _touching(t: Node, th: float, d: float) -> bool:
	if fx == "rings":
		return true
	var gap: float = global_position.distance_to(t.global_position + Vector3(0, th, 0))\
	- (t.body_radius() if t.has_method("body_radius") else 0.3) - art_radius()
	if _closing != t:
		_closing = t
		_close_t = 0.0
		_close_prev = INF
	_close_t += d
	var closest: bool = gap >= _close_prev
	_close_prev = gap
	if gap <= 0.0 or closest or _close_t >= CLOSE_MAX:
		_closing = null
		return true
	return false




func art_radius() -> float:
	if style_art == "psy_bubble":
		var hh: float = user.look_height() if is_instance_valid(user) and user.has_method("look_height") else 1.0
		return float(StyleA.params(mv).get("ball", {}).get("size", 1.7)) * maxf(hh, 0.3) * 0.25
	return ART_R




func _splash(first: Node) -> void :
	var radius: = float(mv.get("splash", 0.0))
	if radius <= 0.0 or not is_instance_valid(first):
		return
	for o in _moves.targets_of(user):
		if o == first or o == miss_target or not is_instance_valid(o) or not o.alive():
			continue
		if o.global_position.distance_to(first.global_position) <= radius:
			_moves.hit(user, o, mv, vel.normalized(), power_scale, false)



static func _seg_dist(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab: = b - a
	var l2: = ab.length_squared()
	if l2 < 1e-08:
		return a.distance_to(p)
	return (a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0)).distance_to(p)



func art_progress() -> float:
	return clampf(_travelled / maxf(_shot_len, 0.01), 0.0, 1.0)


func _on_hit(t: Node) -> void :
	cooldown_resolved = true
	if is_instance_valid(_art) and style_art == "rock_throw":
		_art.target = t
	if live_wire:
		if Dex.effectiveness(String(mv.type), t.types) == 0.0 and not _moves.promo_authored:
			_vfx.style_a_live_wire_event(user, "end", null)
		else:
			_vfx.style_a_live_wire_event(user, "hit", t)
	if chain_bolt:
		_vfx.style_a_chain_bolt_event(user, "hit", t)
	if style_art != "":
		_finish_art(style_art == "bubble")
		queue_free()
		return
	if fx == "silk":
		if legacy_fx:
			_vfx.silk_wrap(t)
		_end_silk()
	elif legacy_fx:
		_vfx.burst(global_position, _col, 16)
		queue_free()
	else:
		queue_free()


func _on_end() -> void :
	cooldown_resolved = true
	if _grounded or _landing:
		return
	if style_art != "":


		_begin_landing()
	elif fx == "silk":
		_end_silk()
	else:
		_end()


func _end() -> void :
	cooldown_resolved = true
	if is_instance_valid(_art) and style_art == "rock_throw":
		_art.ground_hit = true
		_vfx.shake(0.1)
	if live_wire:
		_vfx.style_a_live_wire_event(user, "end", null)
	if style_art != "":
		_finish_art(false)
		queue_free()
		return
	if fx == "rock":
		if legacy_fx:
			_vfx.burst(global_position, Color(0.45, 0.4, 0.34), 10, 0.3, 2.0, 0.12, 180.0, Vector3.UP, Vector3(0, -8, 0), 0.2)
	elif legacy_fx:
		_vfx.burst(global_position, _col, 6, 0.3, 1.5)
	queue_free()




func _step_style_a(d: float) -> void :
	if _landing:
		_fall_step(d)
		return
	if _delay > 0.0:
		_delay -= d
		if _delay > 0.0:
			return


		d = - _delay
		_delay = 0.0
	var before: = global_position
	var p: = clampf(_travelled / maxf(_shot_len, 0.01), 0.0, 1.0)
	var mult: = 1.0
	if travel_ease is Dictionary and travel_ease.has("v0"):
		mult = lerpf(float(travel_ease.v0), float(travel_ease.v1), p)
	_travelled += speed * mult * speed_scale * d
	p = clampf(_travelled / maxf(_shot_len, 0.01), 0.0, 1.0)
	if _curved:
		global_position = _bezier(p)
	elif style_art == "rock_throw":

		var u: = pow(p, 1.15)
		global_position = _from.lerp(_aim, u) + Vector3.UP * StyleA.ROCK_THROW_H * 0.72 * 4.0 * u * (1.0 - u)
	else:
		global_position = _from.lerp(_aim, p)
		if _arc_now != 0.0:

			global_position.y += _arc_now * sin(PI * p)

	if d > 0.0 and p < 1.0:
		_flight_vel = (global_position - before) / d
	if p >= 1.0:
		_begin_landing()





func _step_swift(d: float) -> void :
	if _landing:
		_fall_step(d)
		return
	if _delay > 0.0:
		_delay -= d
		if _delay > 0.0:
			return


		d = - _delay
		_delay = 0.0
	var cam: = get_viewport().get_camera_3d()
	var aim: = _aim
	var hh: = 1.0
	if is_instance_valid(target) and target.alive():
		hh = target.look_height()
		aim = target.global_position + Vector3(0, hh * 0.4, 0)
	if not launched:
		launched = true
		hit_radius = 0.28
		_flight = clampf(0.9 * _from.distance_to(aim) / 6.0, 0.45, 1.4)
	_flight_t += d
	var p: = _flight_t / _flight
	_travelled = minf(p, 1.0) * _shot_len
	var right: = cam.global_transform.basis.x if cam != null else Vector3.RIGHT
	var up: = cam.global_transform.basis.y if cam != null else Vector3.UP
	var n: = maxi(int(mv.get("count", 6)), 1)
	var a: = leaf_i * TAU / n
	var r: = 1.4 * hh


	var vr: = r * 0.7
	var floor_y: float = (user.global_position.y if is_instance_valid(user) else 0.0) + hh * 0.08
	var ring: = aim + right * cos(a) * r - up * sin(a) * vr
	var u: = pow(clampf(p, 0.0, 1.0), 1.35)
	if u < 0.65:
		var q: = u / 0.65
		var v: = 1.0 - q
		var c: = _from + (aim - _from) * 0.35 + right * cos(a) * r * 0.4 - up * sin(a) * vr * 1.2
		global_position = _from * (v * v) + c * (2.0 * v * q) + ring * (q * q)
	else:
		global_position = ring.lerp(aim, pow((u - 0.65) / 0.35, 2.2))
	global_position.y = maxf(global_position.y, floor_y)
	if p >= 1.3:
		_on_end()



func _begin_landing() -> void :
	if _landing or _grounded:
		return
	_landing = true
	var motion: = _flight_vel if _flight_vel.length_squared() > 0.001 else vel
	_fall_vel = - motion.y
	_fall_flat_vel = Vector3(motion.x, 0.0, motion.z)
	_floor_fallback = user.ground_y() if is_instance_valid(user) and user.has_method("ground_y") else global_position.y



func _fall_step(d: float) -> void :
	_fall_vel += 14.0 * d
	global_position.y -= _fall_vel * d
	global_position += _fall_flat_vel * d
	var floor_y: = Transitions.ground_y(global_position, _floor_fallback)
	if global_position.y <= floor_y + 0.02:
		global_position.y = floor_y
		_land()



func _land() -> void :
	if _grounded:
		return
	_grounded = true
	_landing = false
	if style_art == "rock_throw":

		if is_instance_valid(_art):
			_art.ground_hit = true
		_vfx.shake(0.1)
		_finish_art(false)
		queue_free()
		return
	_finish_art(false)
	if live_wire:
		_vfx.style_a_live_wire_event(user, "end", null)
	var h: float = user.look_height() if is_instance_valid(user) and user.has_method("look_height") else 0.8
	_vfx.style_a_impact(global_position - Vector3(0, 0.5 * h, 0), h, Vector3.ZERO, 0.6, 0, 
		Color(0, 0, 0, 0), true, Color(0, 0, 0, 0), false)
	queue_free()



func clash_end() -> void :
	cooldown_resolved = true
	_finish_art(false)
	queue_free()


func _finish_art(pop: bool) -> void :
	if is_instance_valid(_art) and _art.has_method("finish"):
		_art.finish(pop)
	_art = null


func _exit_tree() -> void :
	_finish_art(false)





func _init_leaf_curve() -> void :
	_curved = true
	var dy: = float(leaf_i - 1)
	var ang: = dy * PI / 12.0
	var to: = _aim - _from
	var dist: = to.length()
	var flat: = Vector3(to.x, 0.0, to.z)
	flat = flat.normalized() if flat.length() > 0.001 else Vector3.FORWARD
	_curve_c = _from + flat.rotated(Vector3.UP, - ang) * dist * 0.55
	_curve_c.y = _from.y + to.y * 0.55
	var th: float = target.look_height() if is_instance_valid(target) and target.has_method("look_height") else 1.0
	_curve_end = _aim + Vector3(0, dy * 0.08 * th, 0)
	_curve_len = 0.0
	var last: = _bezier(0.0)
	for i in range(1, 17):
		var q: = _bezier(float(i) / 16.0)
		_curve_len += last.distance_to(q)
		last = q


func _bezier(p: float) -> Vector3:
	var u: = 1.0 - p
	return _from * (u * u) + _curve_c * (2.0 * u * p) + _curve_end * (p * p)



func _end_silk() -> void :
	set_physics_process(false)
	set_process(false)
	var tw: = Battle.fight_tween(self).set_parallel(true)
	tw.tween_property(_strand_mat, "albedo_color:a", 0.0, 0.15)
	for seg in _strand_segs:
		tw.tween_property(seg, "scale:y", 0.05, 0.15)
	tw.chain().tween_callback(queue_free)


func _update_silk() -> void :
	var mouth: Vector3 = user.global_position + Vector3(0, 0.5, 0) + vel.normalized() * 0.3
	var tip: Vector3 = global_position
	var n: = _strand_segs.size()
	for i in n:
		var s0: = float(i) / float(n)
		var s1: = float(i + 1) / float(n)
		var a: = _silk_point(mouth, tip, s0)
		var b: = _silk_point(mouth, tip, s1)
		var seg: MeshInstance3D = _strand_segs[i]
		seg.global_position = (a + b) * 0.5
		var d: = a.distance_to(b)
		seg.scale = Vector3(1, maxf(d, 0.001), 1)
		if d > 0.001:
			seg.look_at(b, Vector3.UP)
			seg.rotate_object_local(Vector3.RIGHT, PI / 2.0)


func _silk_point(mouth: Vector3, tip: Vector3, s: float) -> Vector3:
	var p: = mouth.lerp(tip, s)
	var d: = tip - mouth
	var perp: = Vector3( - d.z, 0.0, d.x)
	if perp.length() > 0.001:
		perp = perp.normalized()
	var bow: = sin(PI * s) * 0.06
	var wob: = sin(Time.get_ticks_msec() / 1000.0 * 18.0 + s * 4.0) * 0.02 * sin(PI * s)
	return p + perp * (bow + wob) + Vector3(0, - bow * 0.5, 0)


func _update_rings() -> void :
	for r in _rings:
		var mi: MeshInstance3D = r.mi
		var offset: float = speed * 0.07 * float(r.i)
		var p: = clampf((_travelled - offset) / maxf(range_m, 0.01), 0.0, 1.0)
		var rad: = lerpf(0.15, 0.9, p)
		mi.visible = _travelled >= offset
		mi.scale = Vector3(rad, rad, rad)
		var m: StandardMaterial3D = r.mat
		m.albedo_color.a = lerpf(0.9, 0.0, p)
