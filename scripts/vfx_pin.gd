extends Control






var user: Node3D = null
var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var pp: Dictionary = {}
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_pin")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	var end: = 0.0
	for key in ["crack", "recoil"]:
		var d: Dictionary = pp.get(key, {})
		end = maxf(end, float(d.get("at_ms", 70.0)) + float(d.get("ms", 350.0)))
	if _t * 1000.0 > end:
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0 or pp.is_empty():
		return
	var p: = cam.unproject_position(anchor)
	var hpx: = absf(cam.unproject_position(anchor - Vector3(0, body_h * 0.5, 0)).y
		- cam.unproject_position(anchor + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return
	var t: = _t * 1000.0

	var side: = 1.0
	if dir.length_squared() > 0.0001 and cam.unproject_position(anchor + dir).x < p.x:
		side = -1.0
	_crack(t, p, hpx, side)
	_recoil(t, cam, hpx)



func _crack(t: float, p: Vector2, hpx: float, side: float) -> void :
	var c: Dictionary = pp.get("crack", {})
	if c.is_empty():
		return
	var at: = float(c.get("at_ms", 70.0))
	var ms: = maxf(float(c.get("ms", 350.0)), 1.0)
	if t < at or t > at + ms:
		return
	var r: = clampf((t - at) / ms, 0.0, 1.0)
	var e: = 1.0 - pow(1.0 - r, 3.0)
	var col: = Color(String(c.get("col", "#2a2018")))
	col.a = 1.0 - r * float(c.get("fade", 0.6))
	var wid: = maxf(float(c.get("width", 0.033)) * hpx, 2.0)
	var g: = p + Vector2(side * float(c.get("fwd", -0.1)) * hpx, 0.0)
	var lens: Array = c.get("len", [0.15, 0.65])
	for i in 5:
		var a: = - PI + float(i) * PI / 4.0 + 0.1
		var l: = lerpf(float(lens[0]), float(lens[1]), e) * hpx * (0.7 if i % 2 == 1 else 1.0)
		var tip: = g + Vector2( - cos(a) * l * side, - sin(a) * l * 0.25 + 1.0)
		draw_line(g, tip, col, wid, true)



func _recoil(t: float, cam: Camera3D, hpx: float) -> void :
	var s: Dictionary = pp.get("recoil", {})
	if s.is_empty() or not is_instance_valid(user):
		return
	var at: = float(s.get("at_ms", 70.0))
	var ms: = maxf(float(s.get("ms", 190.0)), 1.0)
	if t < at or t > at + ms:
		return
	var ah: float = user.look_height() if user.has_method("look_height") else body_h
	var away: Vector3 = anchor - user.global_position
	away.y = 0.0
	var back: Vector3 = - away.normalized() * (float(s.get("back", 0.1)) * ah) if away.length_squared() > 0.0001 else Vector3.ZERO
	var c: = cam.unproject_position(user.global_position + back + Vector3(0, float(s.get("up", 0.95)) * ah, 0))
	var a: = 1.0 - clampf((t - at) / ms, 0.0, 1.0)
	var col: = Color(String(s.get("col", "#ff5040")))
	col.a = float(s.get("alpha", 0.9)) * a
	_star(c, hpx * float(s.get("size", 0.28)), col, t * float(s.get("spin", 0.01)), 
		int(s.get("points", 6)))




func _star(c: Vector2, rad: float, col: Color, rot: float, n: int) -> void :
	if rad < 0.5 or col.a <= 0.0 or n < 3:
		return
	for i in n * 2:
		var a0: = rot + float(i) * PI / n
		var a1: = rot + float(i + 1) * PI / n
		var r0: = rad * (0.35 if i % 2 == 1 else 1.0)
		var r1: = rad * (0.35 if (i + 1) % 2 == 1 else 1.0)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * r0, 
			c + Vector2(cos(a1), sin(a1)) * r1]), col)
