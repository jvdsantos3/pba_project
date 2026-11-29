extends Control








var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var cp: Dictionary = {}
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_shock_ring")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t * 1000.0 > float(cp.get("ms", 340.0)):
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0 or cp.is_empty():
		return
	var p: = cam.unproject_position(anchor)
	var hpx: = absf(cam.unproject_position(anchor - Vector3(0, body_h * 0.5, 0)).y
		- cam.unproject_position(anchor + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return
	var r: = clampf(_t * 1000.0 / maxf(float(cp.get("ms", 340.0)), 1.0), 0.0, 1.0)

	var side: = 1.0
	if dir.length_squared() > 0.0001 and cam.unproject_position(anchor + dir).x < p.x:
		side = -1.0
	var e: = 1.0 - pow(1.0 - r, 3.0)
	var fwd: = float(cp.get("fwd", 0.12)) * hpx + float(cp.get("travel", 1.0)) * hpx * e
	var cx: = p.x + side * fwd
	var col: = Color(String(cp.get("col", "#ffffff")))
	col.a = 1.0 - r * 0.8
	var wid: = maxf(float(cp.get("width", 0.083)) * hpx, 1.5)
	_stroke(Vector2(cx, p.y), _lerp2(cp, "rx", 0.1, 0.2, r) * hpx, 
		_lerp2(cp, "ry", 0.4, 0.6, r) * hpx, col, wid)
	_stroke(Vector2(cx - side * float(cp.get("back", 0.12)) * hpx, p.y), 
		_lerp2(cp, "irx", 0.07, 0.15, r) * hpx, _lerp2(cp, "iry", 0.3, 0.45, r) * hpx, 
		col, wid)



func _stroke(c: Vector2, rx: float, ry: float, col: Color, wid: float) -> void :
	var pts: = PackedVector2Array()
	for i in 33:
		var a: = TAU * float(i) / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, wid, true)



func _lerp2(d: Dictionary, key: String, a: float, b: float, r: float) -> float:
	var v = d.get(key)
	if v is Array and v.size() == 2:
		return lerpf(float(v[0]), float(v[1]), r)
	return lerpf(a, b, r)
