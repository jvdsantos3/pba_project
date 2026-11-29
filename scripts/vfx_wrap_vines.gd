extends Node3D





const VineRibbon: = preload("res://scripts/vine_ribbon.gd")
const SEGMENTS: = 24

var hold: Control
var _mi: MeshInstance3D
var _mesh: = ImmediateMesh.new()


func _ready() -> void :
	_mi = MeshInstance3D.new()
	_mi.mesh = _mesh
	_mi.material_override = VineRibbon.material()
	_mi.top_level = true
	add_child(_mi)


func _smooth(p: float) -> float:
	p = clampf(p, 0.0, 1.0)
	return p * p * (3.0 - 2.0 * p)


func _process(_delta: float) -> void :
	if not is_instance_valid(hold) or hold._done or not is_instance_valid(hold.user)\
	or ( not is_instance_valid(hold.foe) and not hold.released):
		queue_free()
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	_mesh.clear_surfaces()
	var user: Node3D = hold.user

	var foe_at: Vector3 = hold.foe.global_position if is_instance_valid(hold.foe) else hold._anchor
	var foe_h: float = hold.foe.look_height() if is_instance_valid(hold.foe) else hold._anchor_h
	var h: float = user.look_height()
	var bulb: Vector3 = user.sprite.global_position + Vector3.UP * h * 0.7
	var aim: = foe_at - user.global_position
	aim.y = 0.0
	aim = aim.normalized() if aim.length() > 0.01 else Vector3.RIGHT
	var lat: = aim.cross(Vector3.UP).normalized()
	var cam_right: = cam.global_basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized()
	var frontal: = absf(lat.dot(cam_right))
	var to_bulb: = bulb - cam.global_position
	to_bulb.y = 0.0
	var away: = 1.0 if lat.dot(to_bulb) > 0.0 else -1.0
	var wrap_at: Vector3 = foe_at + Vector3.UP * (foe_h * 0.25 + hold.lift_m())
	var strike_at: Vector3 = foe_at + Vector3.UP * foe_h * 0.4
	var k: = VineRibbon.scale(user)
	var tips: int = hold.strand_count()
	var alpha: = 1.0

	var back: = _smooth(hold.release_time / hold.RETRACT) if hold.released else 0.0
	if back >= 1.0:
		return
	for i in tips:
		var lr: = -1.0 if i % 2 == 0 else 1.0

		var origin: = bulb + cam_right * lr * float(user.body_radius()) * 0.5 * frontal
		var depth: = lat * away * lr * 0.12
		var spread: = lat * (lr * h * 0.22) * (1.0 - 0.7 * frontal) + cam_right * lr * h * 0.04 * frontal
		var top: = origin + Vector3.UP * h * (0.8 + 0.08 * float(i)) + aim * h * (0.12 + 0.16 * (float(i) - 0.5)) + spread
		var pts: Array[Vector3] = []
		if hold.reaching:
			var t: float = hold.age - hold.REACH_STAGGER * float(i)
			if t < 0.0:
				continue
			var tip: Vector3
			var ctl: Vector3
			var rise_ctl: = origin + Vector3.UP * h * 0.45
			if t < hold.REACH_TELL:
				var g: = _smooth(t / (hold.REACH_TELL * 0.45))
				tip = origin.lerp(top, g) + lat * sin(hold.age * 12.0 + float(i) * 2.0) * h * 0.07 * g
				ctl = origin + Vector3.UP * h * 0.45 * g
			else:
				var u: = _smooth((t - hold.REACH_TELL) / hold.REACH_TRAVEL)
				var sway0: = lat * sin((hold.REACH_TELL + hold.REACH_STAGGER * float(i)) * 12.0 + float(i) * 2.0) * h * 0.07 * (1.0 - u)
				var arch: = (top + strike_at) * 0.5 + Vector3.UP * h * 0.6
				tip = top * (1.0 - u) * (1.0 - u) + arch * 2.0 * (1.0 - u) * u + strike_at * u * u + sway0
				ctl = rise_ctl.lerp((origin + tip) * 0.5 + Vector3.UP * h * 0.3, u)
			for j in SEGMENTS + 1:
				var q: = float(j) / SEGMENTS
				pts.append(origin * (1.0 - q) * (1.0 - q) + ctl * 2.0 * (1.0 - q) * q + tip * q * q + depth * q)
		else:

			var end: Vector3 = wrap_at + lat * lr * foe_h * 0.05 + Vector3.UP * lr * foe_h * 0.14
			var ctl2: Vector3 = (origin + end) * 0.5 + Vector3.UP * h * (0.12 + 0.1 * lr)
			if back > 0.0:

				end = end.lerp(origin, back) + Vector3.UP * h * 0.35 * sin(back * PI)
				ctl2 = ctl2.lerp(origin, back)
			for j in SEGMENTS + 1:
				var q: = float(j) / SEGMENTS
				pts.append(origin * (1.0 - q) * (1.0 - q) + ctl2 * 2.0 * (1.0 - q) * q + end * q * q + depth * q)
		VineRibbon.draw(_mesh, pts, cam, k, alpha, true)
