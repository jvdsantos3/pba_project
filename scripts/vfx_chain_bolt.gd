extends Control








const YEL: = Color("ffe94a")
const YEL2: = Color("fff6a0")
const WHT: = Color("ffffff")
const GLO: = Color(1.0, 0.63, 0.08)

var user: Node3D
var windup: = 0.32


var cfg: = {}
var _t: = 0.0
var _shot: Node3D = null
var _state: = "tell"
var _age: = 0.0
var _target: Node3D = null
var _contact: = Vector2.ZERO
var _relay_contact: = Vector2.ZERO
var _foe_h: = 1.0

var _l1: = -1
var _rl: = -1
var _l2: = -1
var _foe_l: = -1


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("style_a_chain_bolt")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)



func event(kind: String, target: Node3D) -> void :
	if _state in ["hit", "miss"]:
		return
	_target = target
	_age = 0.0
	if kind == "hit" and target != null and _cam() != null:
		_state = "hit"
		_foe_h = _hpx(target)
		_contact = _contact_screen(target)
	elif kind == "hit" and target != null:
		_state = "hit"
	else:
		_state = "miss"


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _speed() -> float:
	var c = user.get("combat")
	return c.battle_speed() if c != null else 1.0


func _process(delta: float) -> void :
	if not is_instance_valid(user):
		queue_free()
		return
	var d: = delta * _speed()
	_t += d
	if _state in ["tell", "travel"]:
		if not is_instance_valid(_shot):
			_shot = _find_shot()
			if _shot != null:
				_state = "travel"
				if _shot.get("target") is Node3D and _cam() != null:
					_target = _shot.target
					_relay_contact = _contact_screen(_target)
		if _state == "travel" and not is_instance_valid(_shot):
			_state = "miss"
			_age = 0.0
		elif _state == "tell" and _t > windup + 0.4:
			queue_free()
			return
	else:
		_age += d
		if _age > 0.46:
			queue_free()
			return
	_update_lights()
	queue_redraw()



func _mouth_world(body: Node3D) -> Vector3:
	return body.global_position + Vector3.UP * body.look_height() * 0.5


func _contact_world(body: Node3D) -> Vector3:
	return body.global_position + Vector3.UP * body.look_height() * 0.5




func _update_lights() -> void :
	var vfx: = get_node_or_null("/root/Vfx")
	if vfx == null or not is_instance_valid(user):
		return
	if _state == "tell":
		if _rl >= 0:
			vfx.release_light(_rl, 0.12)
			_rl = -1
		return
	var reach: = 1.0
	if is_instance_valid(_shot):
		reach = clampf(_shot.art_progress(), 0.0, 1.0)
	var mouth: = _mouth_world(user)
	var contact: = _contact_world(_target) if is_instance_valid(_target) else mouth
	var relay: Vector3 = mouth.lerp(contact, 0.5) + Vector3.UP * user.look_height() * 0.42
	var hinge_a: = 0.42
	var hold: = clampf(float(cfg.get("hold", 0.26)), 0.0, 0.6)
	var hinge_b: = minf(hinge_a + hold, 0.85)
	var p1: = clampf(reach / hinge_a, 0.0, 1.0)
	var hold_p: = clampf((reach - hinge_a) / maxf(hinge_b - hinge_a, 0.001), 0.0, 1.0)
	var p2: = clampf((reach - hinge_b) / maxf(1.0 - hinge_b, 0.001), 0.0, 1.0)
	var fade: = 1.0 if _state in ["travel", "miss"] else clampf(1.0 - (_age - 0.16) / 0.22, 0.0, 1.0)
	if _l1 < 0 and p1 > 0.0 and p1 < 1.0 and fade > 0.02:
		_l1 = vfx.cast_light(mouth, {"energy": 2.4, "range": 4.0, "attack": 0.03, 
			"hold": 0.05, "decay": 0.22, "flicker": true})
	if _l1 >= 0:
		if p1 > 0.0 and p1 < 1.0 and fade > 0.02:
			vfx.move_light(_l1, mouth.lerp(relay, p1))
		else:
			vfx.release_light(_l1, 0.08)
			_l1 = -1
	if _rl < 0 and p1 >= 1.0 and fade > 0.02:
		_rl = vfx.cast_light(relay, {"energy": 2.0, "range": 4.5, "attack": 0.01, 
			"hold": 0.5, "decay": 0.2, "flicker": true, "color": WHT})
	if _rl >= 0:
		if fade > 0.02:
			vfx.move_light(_rl, relay)
			vfx.set_light_energy(_rl, 2.0 * (1.0 + 0.55 * sin(PI * hold_p)) * fade)
		else:
			vfx.release_light(_rl, 0.1)
			_rl = -1
	if _l2 < 0 and p2 > 0.0 and fade > 0.02:
		_l2 = vfx.cast_light(relay, {"energy": 2.9, "range": 4.5, "attack": 0.03, 
			"hold": 0.05, "decay": 0.2, "flicker": true})
	if _l2 >= 0:
		if p2 > 0.0 and p2 < 1.0 and fade > 0.02:
			vfx.move_light(_l2, relay.lerp(contact, p2))
		else:
			vfx.release_light(_l2, 0.08)
			_l2 = -1
	if _state == "hit" and is_instance_valid(_target) and _foe_l < 0:
		_foe_l = vfx.cast_light(contact, {"energy": 2.4, "range": 4.5, "attack": 0.0, 
			"hold": 0.2, "decay": 0.3, "flicker": true, 
			"color": WHT})
	if _foe_l >= 0:
		if _state == "hit" and _age < 0.4:
			vfx.move_light(_foe_l, _contact_world(_target))
		else:
			vfx.release_light(_foe_l, 0.1)
			_foe_l = -1


func _exit_tree() -> void :
	var vfx: = get_node_or_null("/root/Vfx")
	if vfx == null:
		return
	for h in [_l1, _rl, _l2, _foe_l]:
		if h >= 0:
			vfx.release_light(h, 0.0)


func _find_shot() -> Node3D:
	for s in get_tree().get_nodes_in_group("chain_bolt_shot"):
		if s.get("user") == user:
			return s
	return null



func _cam() -> Camera3D:
	return get_viewport().get_camera_3d()



func _hpx(body: Node3D) -> float:
	var cam: = _cam()
	var feet: Vector3 = body.sprite.global_position
	var head: Vector3 = feet + Vector3.UP * body.look_height() * body.sprite.scale.y
	return maxf(absf(cam.unproject_position(head).y - cam.unproject_position(feet).y), 8.0)



func _facing() -> float:
	var cam: = _cam()
	var u: = cam.unproject_position(user.sprite.global_position).x
	if is_instance_valid(user.opponent):
		return 1.0 if cam.unproject_position(user.opponent.sprite.global_position).x >= u else -1.0
	return 1.0 if user.aim_dir().x >= 0.0 else -1.0



func _mouth(h: float) -> Vector2:
	var feet: = _cam().unproject_position(user.sprite.global_position)
	return feet + Vector2(_facing() * h * 0.5, - h * 0.5)



func _contact_screen(foe: Node3D) -> Vector2:
	var h: = _hpx(foe)
	var feet: = _cam().unproject_position(foe.global_position)
	return feet + Vector2( - _facing() * h * 0.1, - h * 0.5)



func _jag(a: Vector2, b: Vector2, seed: float, amp: float, n: int) -> PackedVector2Array:
	var pts: = PackedVector2Array([a])
	var dv: = b - a
	var dl: = maxf(dv.length(), 0.001)
	var nn: = Vector2( - dv.y, dv.x) / dl
	for i in range(1, n):
		var q: = float(i) / n
		var j: = (_rnd(seed + i * 7.3) - 0.5) * 2.0 * amp * pow(sin(PI * q), 0.6)
		pts.append(a + dv * q + nn * j)
	pts.append(b)
	return pts


func _bolt(a: Vector2, b: Vector2, h: float, w: float, forks: int, seed_base: float, alpha: = 1.0) -> void :
	var l: = a.distance_to(b)
	var ph: = floorf(_t * 1000.0 / 45.0)
	var seed: = ph * 13.0 + seed_base
	var n: = maxi(6, int(round(l / maxf(h * 0.22, 1.0))))
	var pts: = _jag(a, b, seed, h * 0.18, n)
	draw_polyline(pts, Color(GLO, 0.35 * alpha), maxf(w * 1.9, 2.0), true)
	draw_polyline(pts, Color(YEL, alpha), maxf(w, 2.0), true)
	draw_polyline(pts, Color(WHT, alpha), maxf(w * 0.45, 1.0), true)
	for k in forks:
		var i: = maxi(1, int(floor(pts.size() * (0.25 + 0.5 * _rnd(seed + k * 3.0)))))
		var p: Vector2 = pts[i]
		var an: = (b - a).angle() + (_rnd(seed + k * 5.0) - 0.5) * 1.6
		var fl: = l * (0.12 + 0.15 * _rnd(seed + k * 9.0))
		var f: = _jag(p, p + Vector2(cos(an), sin(an)) * fl, seed + k * 17.0, h * 0.08, 4)
		draw_polyline(f, Color(YEL, 0.9 * alpha), maxf(w * 0.6, 1.5), true)
		draw_polyline(f, Color(WHT, 0.9 * alpha), maxf(w * 0.25, 1.0), true)



func _aura(c: Vector2, rx: float, ry: float, alpha: float) -> void :
	if alpha <= 0.02:
		return
	var seed: = floorf(_t * 1000.0 / 50.0)
	for k in 10:
		if _rnd(seed * 3.0 + k * 5.0) < 0.35:
			continue
		var a0: = float(k) / 10.0 * TAU + _rnd(seed + k) * 0.3
		var ln: = 0.45 + 0.25 * _rnd(seed + k + 3.0)
		var pts: = PackedVector2Array()
		for j in 7:
			var an: = a0 + ln * float(j) / 6.0
			var jit: = 1.0 + (_rnd(seed * 9.0 + k * 7.0 + j) - 0.5) * 0.22
			pts.append(c + Vector2(cos(an) * rx * jit, sin(an) * ry * jit))
		draw_polyline(pts, Color(GLO, 0.35 * alpha), maxf(rx * 0.16, 3.0), true)
		draw_polyline(pts, Color(YEL, alpha), maxf(rx * 0.08, 2.0), true)
		draw_polyline(pts, Color(WHT, alpha), maxf(rx * 0.036, 1.0), true)


func _blob(c: Vector2, r: float, col: Color) -> void :
	draw_circle(c, maxf(r, 2.0), col)



func _draw() -> void :
	var cam: = _cam()
	if cam == null or user.sprite == null:
		return
	var uh: = _hpx(user)
	var mouth: = _mouth(uh)

	var pre: = clampf(_t / maxf(windup, 0.001), 0.0, 1.0)
	var aura_a: = 0.0
	if _state == "tell":
		aura_a = _ease(clampf((pre - 0.25) / 0.75, 0.0, 1.0)) * 0.9
	elif _state in ["travel", "hit"]:
		aura_a = (0.9 if _state == "travel" else 1.0 - clampf(_age / 0.3, 0.0, 1.0)) * 0.9
	if aura_a > 0.0:
		var uc: = cam.unproject_position(user.sprite.global_position) + Vector2(0, - uh * 0.45)
		_aura(uc, uh * 0.5 * 0.95, uh * 0.62 * 0.95, aura_a)

	if _state == "tell":
		return


	var reach: = 1.0
	if is_instance_valid(_shot):
		reach = clampf(_shot.art_progress(), 0.0, 1.0)
	var contact: = _contact_screen(_target) if is_instance_valid(_target) else mouth
	if _state == "hit":
		contact = _contact
		reach = 1.0
	var relay_to: = _relay_contact if _relay_contact != Vector2.ZERO else contact
	var fade: = 1.0 if _state in ["travel", "miss"] else clampf(1.0 - (_age - 0.16) / 0.22, 0.0, 1.0)
	if fade <= 0.02:
		return

	var relay: = mouth + (relay_to - mouth) * 0.5 + Vector2(0, - uh * (0.42 + 0.06 * sin(clampf(reach * 2.0, 0.0, 1.0) * PI)))



	var hinge_a: = 0.42
	var hold: = clampf(float(cfg.get("hold", 0.26)), 0.0, 0.6)
	var hinge_b: = minf(hinge_a + hold, 0.85)
	var p1: = clampf(reach / hinge_a, 0.0, 1.0)
	var hold_p: = clampf((reach - hinge_a) / maxf(hinge_b - hinge_a, 0.001), 0.0, 1.0)
	if p1 > 0.0:
		_bolt(mouth, mouth + (relay - mouth) * p1, uh, maxf(uh * 0.11, 3.0), 1, 3.0, fade)
	if p1 >= 1.0:

		_relay(relay, uh, fade, 1.0 + 0.5 * sin(PI * hold_p))
	var p2: = clampf((reach - hinge_b) / maxf(1.0 - hinge_b, 0.001), 0.0, 1.0)
	if p2 > 0.0:
		_bolt(relay, relay + (contact - relay) * p2, uh, maxf(uh * 0.15, 4.0), 3, 9.0, fade)

	if _state == "hit" and is_instance_valid(_target):
		_aura(_contact, _foe_h * 0.52 * 0.95, _foe_h * 0.64 * 0.95, clampf(1.0 - (_age - 0.16) / 0.26, 0.0, 1.0))



func _relay(p: Vector2, h: float, alpha: float, grow: = 1.0) -> void :
	_blob(p, h * 0.28 * grow, Color(1.0, 0.9, 0.35, 0.5 * alpha))
	_blob(p, h * 0.14 * grow, Color(YEL2, alpha))
	_blob(p, h * 0.07 * grow, Color(WHT, alpha))
	var ph: = floorf(_t * 1000.0 / 45.0)
	for i in 4:
		var an: = _rnd(ph + i) * TAU
		var e: = p + Vector2(cos(an), sin(an)) * h * 0.35 * grow
		var pts: = _jag(p, e, ph + i * 9.0, h * 0.04, 3)
		draw_polyline(pts, Color(YEL, alpha), maxf(h * 0.04, 1.5), true)



func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - p, 3.0)
