extends Node










const Dex: = preload("res://scripts/dex.gd")
const LOCK: = 0.32
const PUSH: = 0.3
const PUSH_SPEED: = 0.6
const SURGE_SPEED: = 1.6
const WINNER_KEEPS: = 0.5
const RATIO: = 1.5

const SKIP_ART: = ["swift", "magical_leaf"]

enum {DRAW, A_WINS, B_WINS}



static func verdict(d_a: float, d_b: float) -> int:
	if d_a > RATIO * d_b:
		return A_WINS
	if d_b > RATIO * d_a:
		return B_WINS
	return DRAW



static func shot_damage(moves: Node, user: Node, target: Node, mv: Dictionary) -> float:
	return moves.expected_damage(user, target, mv) / maxf(float(mv.get("count", 1)), 1.0)



static func eligible(p: Node) -> bool:
	if not is_instance_valid(p) or not is_instance_valid(p.user):
		return false
	var art: = String(p.style_art)
	return art != "" and art not in SKIP_ART and not p.clashing and p._started and not p._landing\
	and not p._grounded and p._delay <= 0.0 and not p.homing and not is_instance_valid(p.miss_target)\
	and not p.live_wire and not p.chain_bolt and float(p.mv.get("power", 0)) > 0.0


static func try_start(a: Node, b: Node) -> void :
	if a.clashing or b.clashing:
		return
	a.clashing = true
	b.clashing = true
	var moves: = a.get_node("/root/Moves")
	var d_a: float = shot_damage(moves, a.user, b.user, a.mv)
	var d_b: float = shot_damage(moves, b.user, a.user, b.mv)
	var node: = Node.new()
	node.set_script(load("res://scripts/projectile_clash.gd"))
	a.get_tree().current_scene.add_child(node)
	node.run(a, b, verdict(d_a, d_b))



static func dasher_ok(t: Node) -> bool:
	if not is_instance_valid(t) or not t.alive() or t.combat == null:
		return false
	var c = t.combat
	var dmv: Dictionary = c.dash_move
	return c.dash_t > 0.0 and not c._dash_hit and String(dmv.get("kind", "")) == "dash"\
	and float(dmv.get("power", 0)) > 0.0







static func clash_dash(p: Node, t: Node) -> void :
	p.clashing = true
	var moves: = p.get_node("/root/Moves")
	var vfx: = p.get_node("/root/Vfx")
	var c = t.combat
	var dmv: Dictionary = c.dash_move
	var result: = verdict(shot_damage(moves, p.user, t, p.mv), moves.expected_damage(t, p.user, dmv))
	var dir: Vector3 = p.vel.normalized()
	var at: Vector3 = p.global_position
	var h: float = maxf(p.user.look_height(), t.look_height())
	var text: = "CLASH!"
	var col: = Color(1.0, 0.91, 0.63)
	var k: = 1.0
	match result:
		A_WINS:
			moves.hit(p.user, t, p.mv, dir, 1.0, true)
			c.dash_t = 0.0
			c.root_t = 0.0
			c._dash_coasting = false
			c._dash_settle = false
			text = "INTERCEPTED!"
			col = Color(0.75, 0.9, 1.0)
			k = 0.8
		B_WINS:
			moves.hit(p.user, t, p.mv, dir, WINNER_KEEPS, true)
			text = "SMASHED!"
			col = Color(1.0, 0.8, 0.55)
			k = 0.8
		_:
			moves.hit(p.user, t, p.mv, dir, 0.5, true)
			c.dash_power_scale = 0.5
	var fx: Control = vfx.style_a_clash(at, h, Dex.type_color(String(p.mv.get("type", "normal"))), 
		Dex.type_color(String(dmv.get("type", "normal"))), p.user.ground_y())
	_blow(fx, vfx, at, h, k, 2.6 * k, 0.22 * k, text, col)
	p.clash_end()


func run(a: Node, b: Node, result: int) -> void :
	var vfx: = get_node("/root/Vfx")
	var h: float = maxf(a.user.look_height(), b.user.look_height())
	var col_a: Color = _col(a)
	var col_b: Color = _col(b)
	var fx: Control = vfx.style_a_clash((a.global_position + b.global_position) * 0.5, h, col_a, col_b, 
		a.user.ground_y())
	if result == DRAW:
		await _draw(a, b, fx, vfx, h)
	else:
		await _win(a if result == A_WINS else b, b if result == A_WINS else a, fx, vfx, h)
	queue_free()


func _col(p: Node) -> Color:
	return Dex.type_color(String(p.mv.get("type", "normal")))



func _alive(p) -> bool:
	return is_instance_valid(p) and not p.is_queued_for_deletion()




func _down(p) -> bool:
	if not is_instance_valid(p):
		return false
	var u = p.user
	return u != null and is_instance_valid(u) and u.has_method("alive") and not u.alive()



func _draw(a: Node, b: Node, fx: Control, vfx: Node, h: float) -> void :
	a.held = true
	b.held = true
	var mid: Vector3 = (a.global_position + b.global_position) * 0.5
	fx.anchor = mid
	fx.lock()
	for i in 4:
		await get_node("/root/Battle").fight_wait(LOCK / 4.0)
		if not _alive(a) or not _alive(b) or _down(a) or _down(b):
			return _abort(a, b, fx)
		vfx.shake((0.008 + 0.01 * i) * h)
	_blow(fx, vfx, mid, h, 1.0, 3.0, 0.28, "CLASH!", Color(1.0, 0.91, 0.63))
	a.clash_end()
	b.clash_end()



func _win(w: Node, l: Node, fx: Control, vfx: Node, h: float) -> void :
	l.held = true
	w.speed_scale = PUSH_SPEED
	var to_loser: Vector3 = l.user.global_position - w.global_position
	to_loser.y = 0.0
	var dir: Vector3 = to_loser.normalized() if to_loser.length() > 0.01 else Vector3.FORWARD
	fx.lock()
	var t: = 0.0
	var n: = 0
	while t < PUSH:
		await get_tree().physics_frame
		if not _alive(w) and _alive(l) and not _down(l):


			_blow(fx, vfx, l.global_position, h, 0.8, 2.4, 0.18, "INTERCEPTED!", Color(0.75, 0.9, 1.0))
			l.clash_end()
			return
		if not _alive(w) or not _alive(l) or _down(w) or _down(l):
			return _abort(w, l, fx)
		t += get_physics_process_delta_time() * get_node("/root/Battle").fight_speed()
		l.global_position = w.global_position + dir * 0.28 * (0.6 + 0.4 * clampf(1.0 - t / PUSH, 0.0, 1.0))
		fx.anchor = (w.global_position + l.global_position) * 0.5
		n += 1
		if n % 6 == 0:
			vfx.shake((0.008 + 0.012 * t / PUSH) * h)
	var at: Vector3 = l.global_position
	_blow(fx, vfx, at, h, 0.8, 2.4, 0.18, "INTERCEPTED!", Color(0.75, 0.9, 1.0))
	l.clash_end()
	w.power_scale = WINNER_KEEPS
	w.speed_scale = SURGE_SPEED



static func _blow(fx: Control, vfx: Node, at: Vector3, h: float, k: float, star: float, punch: float, 
		text: String, col: Color) -> void :
	fx.burst(at, k)
	vfx.style_a_impact(at - Vector3(0, 0.5 * h, 0), h, Vector3.ZERO, star, 0, Color(0, 0, 0, 0), true, Color(0, 0, 0, 0), true, 1.0 * k)
	vfx.camera_punch(punch)
	vfx.shake(0.07 * h * k, 0.3)
	for l in vfx.CLASH_BLOW_SFX:
		vfx.get_node("/root/Audio").play_at(l[0], at, l[1] + 2.0 * k, l[2] * (1.1 - 0.15 * k), true)
	if text != "":
		vfx.popup(at + Vector3(0, 0.6 * h, 0), text, col, 1.4, "clash")


func _abort(a, b, fx: Control) -> void :
	for p in [a, b]:
		if _alive(p):
			p.held = false
	if is_instance_valid(fx):
		fx.queue_free()
