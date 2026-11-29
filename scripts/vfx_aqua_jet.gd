extends Control











const TEX: = preload("res://assets/vfx/pmd/aqua_tail_splash.png")
const FRAME: = 32
const FRAMES: = 9
const FPS: = 22.0

var combat: RefCounted = null
var body: Node3D = null
var dir: = Vector3.ZERO
var body_h: = 1.0
var wc: Dictionary = {}
var _t: = 0.0
var _post: = -1.0
var _hit: = false


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_aqua_jet")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	if not is_instance_valid(combat) or not is_instance_valid(body):
		queue_free()
		return
	_t += delta
	if _post < 0.0:


		if float(combat.dash_t) <= 0.0:
			_post = 0.0
		elif _t > 3.0:
			queue_free()
			return
	else:
		_post += delta


	_hit = _hit or bool(combat._dash_hit)
	queue_redraw()
	var fade: = float(wc.get("fade_ms", 70.0)) / 1000.0
	var splash: = float(wc.get("splash_ms", 70.0)) / 1000.0 + float(FRAMES) / FPS + 0.05
	if _post >= 0.0 and _post > (splash if _hit else fade):
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0 or wc.is_empty():
		return


	var origin: = _origin()
	var feet: = cam.unproject_position(origin)
	var hpx: = absf(cam.unproject_position(origin - Vector3(0, body_h * 0.5, 0)).y
		- cam.unproject_position(origin + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return
	var age: = _post * 1000.0


	var side: = 1.0
	if dir.length_squared() > 0.0001 and cam.unproject_position(origin + dir).x < feet.x:
		side = -1.0
	var fade: = maxf(float(wc.get("fade_ms", 70.0)), 1.0)
	var a: = 1.0 - clampf(age / fade, 0.0, 1.0) if _post >= 0.0 else 1.0
	if a > 0.001:
		_shell(feet, hpx, a, side)
	if _hit and age >= float(wc.get("splash_ms", 70.0)):
		_splash(cam, age - float(wc.get("splash_ms", 70.0)), hpx)


func _origin() -> Vector3:
	var s = body.get("sprite")
	return s.global_position if s is Node3D else body.global_position



func _shell(feet: Vector2, hpx: float, a: float, side: float) -> void :
	var c: = feet + Vector2(0.0, - float(wc.get("cy", 0.48)) * hpx)
	var rx: = float(wc.get("rx", 0.52)) * hpx
	var ry: = float(wc.get("ry", 0.46)) * hpx
	var fill: = Color(String(wc.get("fill", "#69c8ff")))
	fill.a = float(wc.get("fill_a", 0.55)) * a
	var pts: = PackedVector2Array()
	for i in 32:
		var ang: = TAU * i / 32.0
		pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
	draw_colored_polygon(pts, fill)
	var rim: = Color(String(wc.get("rim", "#e8f8ff")))
	rim.a = float(wc.get("rim_a", 0.9)) * a
	var arc: = PackedVector2Array()
	var a0: = float(wc.get("rim_from", -2.6))
	var a1: = float(wc.get("rim_to", -1.2))
	for i in 25:
		var ang: = lerpf(a0, a1, i / 24.0)
		arc.append(c + Vector2(cos(ang) * rx * side, sin(ang) * ry))
	draw_polyline(arc, rim, maxf(1.5, hpx / float(wc.get("rim_w", 26.0))), true)
	var drop: = Color(String(wc.get("drop_col", "#bfeaff")))
	drop.a = a
	var sz: = maxf(2.0, hpx / float(wc.get("drop_size", 16.0)))
	var n: = int(wc.get("drops", 6))
	for i in n:


		var q: = fmod(_t * float(wc.get("drop_speed", 4.0)) + i * 0.37, 1.0)
		var p: = feet + Vector2( - side * hpx * (0.5 + q * 0.8), 
			- hpx * (0.2 + 0.6 * fmod(i * 0.31, 1.0)) - hpx * 0.2 * q * q)
		draw_rect(Rect2(p, Vector2(sz, sz)), drop)




func _splash(cam: Camera3D, age: float, hpx: float) -> void :
	var f: = int(age / 1000.0 * FPS)
	if f < 0 or f >= FRAMES:
		return
	var away: = Vector3(dir.x, 0.0, dir.z)
	if away.length_squared() > 0.0001:
		away = away.normalized()
	var at: = _origin() + away * (float(wc.get("splash_fwd", 0.3)) * body_h)\
	+ Vector3(0, float(wc.get("splash_up", 0.5)) * body_h, 0)
	var p: = cam.unproject_position(at)
	var s: = float(wc.get("splash_size", 1.7)) * hpx
	draw_texture_rect_region(TEX, Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), 
		Rect2(f * FRAME, 0, FRAME, FRAME), Color(1, 1, 1, 1))
