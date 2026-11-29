extends Node











const ProjectileClash: = preload("res://scripts/projectile_clash.gd")
const Dex: = preload("res://scripts/dex.gd")
const KINDS: = ["jet", "mega", "tube", "cyclone", "flame", "vortex"]
const WINNER_KEEPS: = 0.5


const SHOVES: = [[0.0, 0.22], [0.286, 0.46], [0.571, 0.7]]
const SURGE_AT: = 0.857
const SHOVE_T: = 0.157
const SPAN_MAX: = 0.7
const SPAN_MIN: = 0.35
const CAM_HOLD: = 0.16
const AFTER_HIT: = 0.3
const LANE_R: = 1.0

var _recs: = {}
var _clashes: Array = []


func register(user: Node, mv: Dictionary, art: Control) -> void :
	if art == null or String(art.cfg.get("kind", "jet")) not in KINDS:
		return
	_recs[user.get_instance_id()] = {"user": user, "mv": mv, "art": art, "blocked": false, "clash": null, "done": false}


func unregister(user: Node) -> void :
	_recs.erase(user.get_instance_id())



func blocked(user: Node) -> bool:
	var r = _recs.get(user.get_instance_id())
	if r == null:
		return false
	if bool(r.blocked):
		return true


	for o in _recs.values():
		if o != r and _facing(r, o):
			return true

	if r.done or not is_instance_valid(r.art):
		return false
	if ProjectileClash.dasher_ok(r.art.target):
		return true

	for p in get_tree().get_nodes_in_group("clash_shot"):
		if is_instance_valid(p) and p.user == r.art.target and ProjectileClash.eligible(p):
			r["held"] = int(r.get("held", 0)) + 1
			return true
	return false


func _facing(a: Dictionary, b: Dictionary) -> bool:
	return not a.done and not b.done and a.user.side != b.user.side and _live(a) and _live(b) and a.art.target == b.user and b.art.target == a.user


func _live(r: Dictionary) -> bool:
	return is_instance_valid(r.user) and is_instance_valid(r.art) and r.art._fl >= 0.0 and r.art._fl <= r.art.dur


func _physics_process(delta: float) -> void :
	for id in _recs.keys():
		var r: Dictionary = _recs[id]


		if not is_instance_valid(r.user) or ( not is_instance_valid(r.art) and not r.blocked):
			_recs.erase(id)
	var ids: = _recs.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Dictionary = _recs[ids[i]]
			var b: Dictionary = _recs[ids[j]]
			if a.clash != null or b.clash != null or not _facing(a, b):
				continue
			var fa: = clampf(a.art._fl / a.art.travel, 0.0, 1.0)
			var fb: = clampf(b.art._fl / b.art.travel, 0.0, 1.0)
			if fa + fb >= 1.0:
				_start(a, b, fa / (fa + fb))
	_find_intercepts()
	_find_shot_intercepts()
	var d: float = delta * get_node("/root/Battle").fight_speed()
	for c in _clashes.duplicate():
		_tick(c, d)


func _mouth(r: Dictionary) -> Vector3:
	return r.art._sources()[0]



static func _fire_dry(fx: Control, mva: Dictionary, mvb: Dictionary) -> void :
	if fx == null:
		return
	for mv in [mva, mvb]:
		if String(((mv.get("style_a", {}) as Dictionary).get("stream_art", {}) as Dictionary).get("kind", "")) == "flame":
			fx.steam = false


func _start(a: Dictionary, b: Dictionary, s0: float) -> void :
	var moves: = get_node("/root/Moves")
	var vfx: = get_node("/root/Vfx")
	var result: = ProjectileClash.verdict(moves.expected_damage(a.user, b.user, a.mv), 
		moves.expected_damage(b.user, a.user, b.mv))
	var h: float = maxf(a.user.look_height(), b.user.look_height())
	var seam: Vector3 = _mouth(a).lerp(_mouth(b), s0)
	var c: = {"a": a, "b": b, "s0": s0, "t": 0.0, "result": result, "h": h, "n": 0}
	c["fx"] = vfx.style_a_clash(seam, h, Dex.type_color(String(a.mv.get("type", "normal"))), 
		Dex.type_color(String(b.mv.get("type", "normal"))), a.user.ground_y())
	_fire_dry(c.fx, a.mv, b.mv)
	if c.fx != null:
		c.fx.lock()
	vfx.camera_hold(CAM_HOLD)
	vfx.camera_punch(0.12)
	vfx.shake(0.05 * h, 0.25)
	a.blocked = true
	b.blocked = true
	a.clash = c
	b.clash = c

	var left: = minf(a.art.dur - a.art._fl, b.art.dur - b.art._fl)
	c["span"] = clampf(left * 0.75, SPAN_MIN, SPAN_MAX)
	_clashes.append(c)
	if result != ProjectileClash.DRAW:
		vfx.popup(seam + Vector3(0, 0.6 * h, 0), "OVERPOWERED!", Color(0.75, 0.9, 1.0), 1.4, "clash")



func _progress(c: Dictionary) -> float:
	var p: float = c.t / c.span
	var pos: = 0.0
	for sh in SHOVES:
		pos = maxf(pos, float(sh[1]) * ease_out(clampf((p - float(sh[0])) / SHOVE_T, 0.0, 1.0)))
	if p >= SURGE_AT:
		var q: = clampf((p - SURGE_AT) / (1.0 - SURGE_AT), 0.0, 1.0)
		pos = 0.7 + 0.3 * q * q
	return pos



func _centre(r: Dictionary) -> Vector3:
	return r.user.global_position + Vector3.UP * r.user.look_height() * 0.5


static func ease_out(p: float) -> float:
	return 1.0 - pow(1.0 - p, 3.0)


func _tick(c: Dictionary, d: float) -> void :
	var a: Dictionary = c.a
	var b: Dictionary = c.b
	var vfx: = get_node("/root/Vfx")
	if not is_instance_valid(a.user) or not is_instance_valid(b.user) or not is_instance_valid(a.art) or not is_instance_valid(b.art):
		_finish(c, false)
		return
	c.t += d

	var seam: Vector3 = _mouth(a).lerp(_mouth(b), c.s0)
	if c.result != ProjectileClash.DRAW:
		seam = seam.lerp(_centre(b if c.result == ProjectileClash.A_WINS else a), _progress(c))
	a.art.clash_point = seam
	b.art.clash_point = seam
	if c.fx != null:
		c.fx.anchor = seam
	c.n += 1
	if c.n % 4 == 0:
		vfx.shake((0.014 + 0.03 * clampf(c.t / c.span, 0.0, 1.0)) * c.h)
	var live_a: bool = a.art._fl <= a.art.dur and _recs.has(a.user.get_instance_id())
	var live_b: bool = b.art._fl <= b.art.dur and _recs.has(b.user.get_instance_id())
	if c.result == ProjectileClash.DRAW:
		if not (live_a and live_b):
			_finish(c, true)
		return
	var winner: Dictionary = a if c.result == ProjectileClash.A_WINS else b
	var loser: Dictionary = b if winner == a else a
	var live_w: bool = live_a if winner == a else live_b
	var live_l: bool = live_b if winner == a else live_a
	if not live_w:
		_finish(c, true)
	elif c.t >= c.span or not live_l:
		_arrive(c, winner, loser)





func _arrive(c: Dictionary, winner: Dictionary, loser: Dictionary) -> void :
	var vfx: = get_node("/root/Vfx")
	var at: Vector3 = _centre(loser)
	ProjectileClash._blow(c.fx, vfx, at, c.h, 1.0, 3.0, 0.24, "", Color.WHITE)
	vfx.camera_hold(0.0)
	loser.art.clash_hide = true
	winner.art.clash_point = at
	winner.art.dur = minf(winner.art.dur, winner.art._fl + AFTER_HIT)
	_clashes.erase(c)
	for r in [winner, loser]:
		r.clash = null
		r.done = true
	if is_instance_valid(winner.user) and is_instance_valid(loser.user) and loser.user.alive():
		var dir: Vector3 = loser.user.global_position - winner.user.global_position
		dir.y = 0.0
		get_node("/root/Moves").hit(winner.user, loser.user, winner.mv, dir.normalized(), WINNER_KEEPS, true)





func _deliver(winner: Dictionary, loser: Dictionary, count: = -1, scale: = WINNER_KEEPS, knock_last: = true, extend: = true) -> void :
	var moves: = get_node("/root/Moves")
	var battle: = get_node("/root/Battle")
	var mv: Dictionary = winner.mv
	var tick: = float(mv.get("tick", 0.25))
	var n: = maxi(1, int(round(float(mv.get("duration", 1.0)) / tick)))
	var total: = n
	if count > 0:
		n = mini(count, n)
	var mv_split: = mv
	if total > 1:
		mv_split = mv.duplicate()
		mv_split["hits"] = total
		mv_split["_clash_tick"] = true
	var splits: = {}
	if extend and is_instance_valid(winner.art):
		winner.art.dur = winner.art._fl + n * tick
	if extend and is_instance_valid(winner.user):
		winner.user.root_t = maxf(winner.user.root_t, n * tick)
	for i in n:
		if not is_instance_valid(winner.user) or not is_instance_valid(loser.user) or not loser.user.alive()\
		or not winner.user.can_act():
			return
		var dir: Vector3 = loser.user.global_position - winner.user.global_position
		dir.y = 0.0
		moves.hit(winner.user, loser.user, mv_split, dir.normalized(), scale, knock_last and i == n - 1, 
			moves._split_for(splits, loser.user, i) if total > 1 else {})
		if i < n - 1:
			await battle.fight_wait(tick)










func _find_intercepts() -> void :
	for r in _recs.values():
		if r.done or not _live(r) or r.art._fl < r.art.travel:
			continue
		var t = r.art.target
		if is_instance_valid(t) and t.side != r.user.side and ProjectileClash.dasher_ok(t):
			_intercept(r, t)


func _intercept(r: Dictionary, dasher: Node) -> void :
	var moves: = get_node("/root/Moves")
	var shooter: Node = r.user
	var c = dasher.combat
	var result: = ProjectileClash.verdict(moves.expected_damage(shooter, dasher, r.mv), 
		moves.expected_damage(dasher, shooter, c.dash_move))
	r.done = true
	r.blocked = true
	if result == ProjectileClash.B_WINS:
		c.dash_slow = 0.5
		c.dash_power_scale = 0.5
	else:
		c._dash_hit = true
		c.dash_t = 0.0
		c._dash_coasting = false
		c._dash_settle = false
	_dash_scene(r, dasher, shooter, result)


func _dash_scene(r: Dictionary, dasher: Node, shooter: Node, result: int) -> void :
	var vfx: = get_node("/root/Vfx")
	var battle: = get_node("/root/Battle")
	var dmv: Dictionary = dasher.combat.dash_move
	var h: float = maxf(dasher.look_height(), shooter.look_height())
	var tick: = float(r.mv.get("tick", 0.25))
	var up: = Vector3(0, 0.4 * h, 0)
	var fx: Control = vfx.style_a_clash(dasher.global_position + up, h, Dex.type_color(String(r.mv.get("type", "normal"))), 
		Dex.type_color(String(dmv.get("type", "normal"))), dasher.ground_y())
	_fire_dry(fx, r.mv, dmv)
	var as_dasher: = {"user": dasher}
	if result == ProjectileClash.A_WINS:
		ProjectileClash._blow(fx, vfx, dasher.global_position + up, h, 0.8, 2.4, 0.2, "INTERCEPTED!", Color(0.75, 0.9, 1.0))
		dasher.combat.stun_t = maxf(dasher.combat.stun_t, 4.0 * tick)
		await _deliver(r, as_dasher, 4, 1.0, true, false)
		return
	var win: bool = result == ProjectileClash.B_WINS
	if not win:
		dasher.combat.stun_t = maxf(dasher.combat.stun_t, tick + 0.2)
		ProjectileClash._blow(fx, vfx, dasher.global_position + up, h, 1.0, 2.8, 0.24, "CLASH!", Color(1.0, 0.91, 0.63))
	elif fx != null:
		fx.lock()
	_deliver(r, as_dasher, 2, 1.0, false, false)
	var t: = 0.0
	var n: = 0
	var hold: = tick + 0.1
	while t < hold:
		await get_tree().physics_frame
		if not is_instance_valid(dasher) or not is_instance_valid(shooter):
			return
		t += get_physics_process_delta_time() * battle.fight_speed()
		n += 1
		if fx != null and win:
			fx.anchor = dasher.global_position + up
			if n % 6 == 0:
				vfx.shake((0.01 + 0.014 * t / hold) * 1.4 * h)
	if is_instance_valid(r.art):
		r.art.finish(true)
	if win:
		dasher.combat.dash_slow = 1.0
		ProjectileClash._blow(fx, vfx, dasher.global_position + up, h, 1.3, 3.4, 0.34, "SMASHED!", Color(1.0, 0.8, 0.55))
	dasher.combat.stun_t = 0.0 if not win else dasher.combat.stun_t








func _find_shot_intercepts() -> void :
	var shots: = get_tree().get_nodes_in_group("clash_shot")
	for r in _recs.values():
		if r.done or r.clash != null or not _live(r) or r.art._fl <= 0.0:
			continue
		var t = r.art.target
		if not is_instance_valid(t):
			continue
		var a: Vector3 = _mouth(r)
		var to: Vector3 = t.global_position + Vector3(0, 0.5 * t.look_height(), 0) - a
		var length: = to.length()
		if length < 0.1:
			continue
		var u: = to / length

		var front: float = length * clampf(r.art._fl / r.art.travel, 0.0, 1.0)
		var best: Node = null
		var best_along: = INF
		for p in shots:
			if not ProjectileClash.eligible(p) or p.user.side == r.user.side or t != p.user:
				continue
			var rel: Vector3 = p.global_position - a
			var along: = rel.dot(u)
			if along > 0.0 and along <= front and along < best_along and (rel - u * along).length() < LANE_R:
				best = p
				best_along = along
		if best != null:
			_intercept_shot(r, best)


func _intercept_shot(r: Dictionary, p: Node) -> void :
	var moves: = get_node("/root/Moves")
	var vfx: = get_node("/root/Vfx")
	p.clashing = true


	var jump: = maxf(r.art.travel - r.art._fl, 0.0)
	r.art._fl += jump
	r.art.dur += jump
	r.art.clash_point = p.global_position
	var result: = ProjectileClash.verdict(moves.expected_damage(r.user, p.user, r.mv), 
		ProjectileClash.shot_damage(moves, p.user, r.user, p.mv))
	var h: float = maxf(r.user.look_height(), p.user.look_height())
	var at: Vector3 = p.global_position
	var fx: Control = vfx.style_a_clash(at, h, Dex.type_color(String(r.mv.get("type", "normal"))), 
		Dex.type_color(String(p.mv.get("type", "normal"))), r.user.ground_y())
	_fire_dry(fx, r.mv, p.mv)
	match result:
		ProjectileClash.A_WINS:
			ProjectileClash._blow(fx, vfx, at, h, 0.8, 2.4, 0.2, "INTERCEPTED!", Color(0.75, 0.9, 1.0))
			var target: Node = p.user
			r.art.clash_point = Vector3.INF
			p.clash_end()
			var held: = int(r.get("held", 0))
			r["held"] = 0
			if held > 0:
				_deliver(r, {"user": target}, held, 1.0, false, false)
		ProjectileClash.DRAW:
			r.done = true
			r.blocked = true
			if is_instance_valid(r.art):
				r.art.finish(true)
			ProjectileClash._blow(fx, vfx, at, h, 1.0, 3.0, 0.28, "CLASH!", Color(1.0, 0.91, 0.63))
			p.clash_end()
		_:
			r.done = true
			r.blocked = true
			_shot_struggle(r, p, fx, h)




func _shot_struggle(r: Dictionary, p: Node, fx: Control, h: float) -> void :
	var vfx: = get_node("/root/Vfx")
	var battle: = get_node("/root/Battle")
	var tick: = float(r.mv.get("tick", 0.25))
	p.speed_scale = 0.5
	if fx != null:
		fx.lock()
	var t: = 0.0
	var n: = 0
	var hold: = tick + 0.1
	var last: Vector3 = p.global_position
	while t < hold:
		await get_tree().physics_frame
		if not is_instance_valid(p) or p.is_queued_for_deletion():
			break
		last = p.global_position
		if is_instance_valid(r.art):
			r.art.clash_point = last
		t += get_physics_process_delta_time() * battle.fight_speed()
		n += 1
		if fx != null:
			fx.anchor = p.global_position
			if n % 6 == 0:
				vfx.shake((0.01 + 0.014 * t / hold) * 1.4 * h)
	if is_instance_valid(r.art):
		r.art.finish(true)
	var at: Vector3 = p.global_position if is_instance_valid(p) else last
	ProjectileClash._blow(fx, vfx, at, h, 1.3, 3.4, 0.34, "SMASHED!", Color(1.0, 0.8, 0.55))
	if is_instance_valid(p):
		p.speed_scale = 1.0



func _finish(c: Dictionary, blow: bool) -> void :
	var vfx: = get_node("/root/Vfx")
	var a: Dictionary = c.a
	var b: Dictionary = c.b
	if blow and c.fx != null and is_instance_valid(a.art):
		var seam: Vector3 = a.art.clash_point if a.art.clash_point.is_finite() else _mouth(a)
		var draw: bool = c.result == ProjectileClash.DRAW
		ProjectileClash._blow(c.fx, vfx, seam, c.h, 1.0 if draw else 0.8, 3.0 if draw else 2.4, 0.28 if draw else 0.18, 
			"CLASH!" if draw else "", Color(1.0, 0.91, 0.63))
	vfx.camera_hold(0.0)
	if blow:
		vfx.camera_punch(0.14)
	if not blow and c.fx != null and is_instance_valid(c.fx):
		c.fx.queue_free()
	for r in [a, b]:
		if is_instance_valid(r.art):
			r.art.finish(true)
	_clashes.erase(c)
	for r in [a, b]:
		r.clash = null
		r.done = true
