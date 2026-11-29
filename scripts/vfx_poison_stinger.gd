extends Control













const STING: = Color(0.784, 0.416, 1.0)
const CORE: = Color(0.941, 0.816, 1.0)
const START: = 0.5
const AFTER: = 0.04

var combat: RefCounted = null
var body: Node3D = null
var body_h: = 1.0
var _prep_gen: = -1
var _t: = 0.0
var _started: = false
var _post: = -1.0
var _on: = false
var _idle: = 0.0


func _ready() -> void :
	_prep_gen = int(combat.prepare_gen) if combat != null else -1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_poison_stinger")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	if not is_instance_valid(combat) or not is_instance_valid(body):
		queue_free()
		return
	_t += delta
	if _post >= 0.0:
		_post += delta
		_on = _post < AFTER
		if _post >= AFTER:
			queue_free()
			return
	elif float(combat.prepare_t) > 0.0:
		var e: = 1.0 - float(combat.prepare_t) / maxf(float(combat.prepare_total), 0.001)
		_on = e >= START
		if int(combat.prepare_gen) != _prep_gen:
			queue_free()
			return
	elif float(combat.dash_t) > 0.0:
		_started = true
		_on = true
	elif _started:
		_post = 0.0
	else:
		if int(combat.prepare_gen) != _prep_gen:
			queue_free()
			return

		_idle += delta
		if _idle > 2.0:
			queue_free()
			return
	queue_redraw()


func _draw() -> void :
	if not _on:
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var spr = body.get("sprite")
	var feet: Vector3 = spr.global_position if spr is Node3D else body.global_position
	var hpx: = absf(cam.unproject_position(feet - Vector3(0, body_h * 0.5, 0)).y
		- cam.unproject_position(feet + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return

	var d: Vector3 = body.aim_dir() if body.has_method("aim_dir") else body.facing
	var side: = 1.0 if d.dot(cam.global_transform.basis.x) >= 0.0 else -1.0
	var p: = cam.unproject_position(feet + Vector3(0, body_h * 0.5, 0))\
	+ Vector2(side * 0.55 * hpx, 0.0)
	var g: = 0.6 + 0.4 * sin(_t * 50.0)
	_star(p, 0.2 * hpx * g, Color(STING, 0.9), _t * 10.0)
	_star(p, 0.1 * hpx, Color(CORE, 0.9), 0.0)




func _star(c: Vector2, rad: float, col: Color, rot: float) -> void :
	if rad < 0.5 or col.a <= 0.0:
		return
	for i in 12:
		var a0: = rot + float(i) * PI / 6.0
		var a1: = rot + float(i + 1) * PI / 6.0
		var r0: = rad * (0.35 if i % 2 == 1 else 1.0)
		var r1: = rad * (0.35 if (i + 1) % 2 == 1 else 1.0)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * r0, 
			c + Vector2(cos(a1), sin(a1)) * r1]), col)
