extends Control






var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var cp: Dictionary = {}
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_crescent")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t * 1000.0 > float(cp.get("ms", 260.0)):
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
	var r: = clampf(_t * 1000.0 / maxf(float(cp.get("ms", 260.0)), 1.0), 0.0, 1.0)

	var to_foe: = anchor + dir
	var centre: = 0.0
	if dir.length_squared() > 0.0001 and cam.unproject_position(to_foe).x < p.x:
		centre = PI
	var rad: = lerpf(float(cp.get("r0", 0.5)), float(cp.get("r1", 0.9)), r) * hpx
	var col: = Color(String(cp.get("col", "#7a5cc8")))
	col.a = 1.0 - r
	var wid: = maxf(float(cp.get("width", 0.071)) * hpx, 1.5)
	var line: = PackedVector2Array()
	for i in 25:
		var a: = centre + lerpf(-1.2, 1.2, float(i) / 24.0)
		line.append(p + Vector2(cos(a) * rad, sin(a) * rad))
	draw_polyline(line, col, wid, true)
