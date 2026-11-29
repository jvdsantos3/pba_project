extends Node3D








const WhipSweep: = preload("res://scripts/combat/whip_sweep.gd")
const VineRibbon: = preload("res://scripts/vine_ribbon.gd")

const LAYER_OFFSET: = 0.24
const SEGMENTS: = 24
const STREAK_S: = 0.085

var user: Node3D
var foe: Node3D = null
var aim: = Vector3.FORWARD
var reach: = 4.0
var arc: Dictionary = {}
var cfg: Dictionary = {}
var delay: = 0.0
var u_hit: = 0.7



var windup: = 0.0
var idx: = 0
var launched: = true
var _launch_age: = 0.0

var _age: = 0.0
var _tgt: = Vector3.ZERO
var _frozen: = false
var _hist: Array = []
var _mi: MeshInstance3D
var _mesh: = ImmediateMesh.new()


func _ready() -> void :
	_mi = MeshInstance3D.new()
	_mi.mesh = _mesh
	var m: = VineRibbon.material()
	_mi.material_override = m
	_mi.top_level = true
	add_child(_mi)
	add_to_group("style_a_vine")
	_tgt = _target_now()


func _bulb() -> Vector3:
	var h: float = user.look_height()
	return user.sprite.global_position + Vector3.UP * h * 0.7 + aim * h * 0.04


func _target_now() -> Vector3:
	if is_instance_valid(foe):
		return foe.global_position + Vector3.UP * foe.look_height() * 0.52
	return _bulb() + aim * reach



func launch(foe_node: Node3D, aim_dir: Vector3, reach_m: float, delay_s: float, hit_u: float) -> void :
	foe = foe_node
	aim = aim_dir
	reach = reach_m
	delay = delay_s
	u_hit = hit_u
	launched = true
	_launch_age = _age
	_frozen = false
	_tgt = _target_now()


func _process(delta: float) -> void :
	if not is_instance_valid(user) or user.sprite == null:
		queue_free()
		return
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	var sweep: = float(cfg.sweep_ms) / 1000.0
	var hold: = float(cfg.hold_ms) / 1000.0
	var ret: = float(cfg.return_ms) / 1000.0
	if not launched:
		if _age > windup + 0.6:
			queue_free()
			return
		_mesh.clear_surfaces()
		_draw_vine(-1.0, sweep, hold, ret)
		return
	var s: = _age - _launch_age - delay
	if s > sweep + hold + ret + 0.03:
		queue_free()
		return
	_mesh.clear_surfaces()
	if s < 0.0:
		if windup > 0.0:
			_draw_vine(-1.0, sweep, hold, ret)
		return
	if not _frozen:
		if s >= sweep * u_hit:
			_frozen = true
		else:
			_tgt = _target_now()
	_draw_vine(s, sweep, hold, ret)




func _raised_point(bulb: Vector3, q: float, lat: Vector3, cam_right: Vector3, lr: float) -> Vector3:
	var h: float = user.look_height()
	var grow: = 1.0
	if windup > 0.0:
		grow = _ease_io(clampf(_age / (windup * 0.45), 0.0, 1.0))
	var spread: = lat * (lr * h * 0.22 + float(idx) * h * 0.14 * lr) * (1.0 - 0.7 * absf(lat.dot(cam_right)))
	var top: = bulb + Vector3.UP * h * (0.8 + 0.08 * float(idx)) + aim * h * (0.12 + 0.16 * (float(idx) - 0.5)) + spread
	var sway: = lat * sin(_age * 12.0 + float(idx) * 2.0) * h * 0.07 * grow
	var tip: = bulb.lerp(top, grow) + sway
	var ctl: = bulb + Vector3.UP * h * 0.45 * grow + spread * 0.3
	return bulb * (1.0 - q) * (1.0 - q) + ctl * 2.0 * (1.0 - q) * q + tip * q * q


func _ease_io(p: float) -> float:
	p = clampf(p, 0.0, 1.0)
	return 2.0 * p * p if p < 0.5 else 1.0 - pow(-2.0 * p + 2.0, 2.0) / 2.0


func _draw_vine(s: float, sweep: float, hold: float, ret: float) -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var bulb: = _bulb()
	var flat: = _tgt - bulb
	flat.y = 0.0
	var a: = flat.normalized() if flat.length() > 0.05 else aim
	var u: = clampf(s / sweep, 0.0, 1.0)

	var blend: = 1.0 if windup <= 0.0 else (_ease_io(clampf(s / (sweep * 0.35), 0.0, 1.0)) if s >= 0.0 else 0.0)
	var r_q: = 0.0
	var alpha: = 1.0
	if s > sweep + hold:
		r_q = _ease_io((s - sweep - hold) / ret)
		alpha = 1.0 - clampf((r_q - 0.6) / 0.4, 0.0, 1.0)

	var lat: = a.cross(Vector3.UP).normalized()
	var to_bulb: = bulb - cam.global_position
	to_bulb.y = 0.0
	var away: = 1.0 if lat.dot(to_bulb) > 0.0 else -1.0
	var side_sign: = away if String(arc.layer) == "back" else - away


	var cam_right: = cam.global_basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized()
	var frontal: = absf(lat.dot(cam_right))
	var lr: = 1.0 if String(arc.layer) == "back" else -1.0
	var root_off: = cam_right * lr * float(user.body_radius()) * 0.5 * frontal
	var cam_right_for_rise: = cam_right
	var lr_for_rise: = lr
	var pts: Array[Vector3] = []
	for i in SEGMENTS + 1:
		var q: = float(i) / SEGMENTS
		var p: = WhipSweep.body_point(arc, u, q, float(cfg.trail), bulb, a, _tgt)
		if blend < 1.0:
			p = _raised_point(bulb, q, lat, cam_right_for_rise, lr_for_rise).lerp(p, blend)
		p = bulb.lerp(p, 1.0 - r_q)
		p += lat * side_sign * LAYER_OFFSET * (0.2 + 0.8 * q)
		p += root_off * (1.0 - q) * (1.0 - r_q * 0.0)
		pts.append(p)

	if s >= 0.0 and s < sweep:
		_hist.append([_age, pts[SEGMENTS]])
	while _hist.size() > 0 and _age - float(_hist[0][0]) > STREAK_S:
		_hist.pop_front()
	VineRibbon.draw(_mesh, pts, cam, VineRibbon.scale(user), alpha)
	if _hist.size() > 1 and s < sweep + 0.05:
		var tp: Array[Vector3] = []
		for e in _hist:
			tp.append(e[1])
		VineRibbon.ribbon(_mesh, tp, cam, 0.07, 0.01, Color("c9ff9e"), Color("ffffff"), 0.85, 0.0, 0.04, true)
