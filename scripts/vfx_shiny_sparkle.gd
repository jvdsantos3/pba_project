extends Control











const GOLD: = Color(1.0, 0.847, 0.29)
const CREAM: = Color(1.0, 0.965, 0.784)
const STARS: = 6
const STAGGER: = 0.05
const LIFE: = 0.34

var body: Node3D = null
var body_h: = 1.0

var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 20


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t > STAGGER * (STARS - 1) + LIFE or not is_instance_valid(body):
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(body) or body_h <= 0.0:
		return
	var feet: = body.global_position
	var hpx: = absf(cam.unproject_position(feet).y - cam.unproject_position(feet + Vector3(0, body_h, 0)).y)
	if not is_finite(hpx) or hpx <= 1.0:
		return
	var centre: = cam.unproject_position(feet + Vector3(0, body_h * 0.55, 0))

	var unit: = clampf(hpx * 0.13, 9.0, 30.0)
	for i in STARS:
		var t: = _t - STAGGER * float(i)
		if t < 0.0 or t > LIFE:
			continue

		var k: = clampf(t / (LIFE * 0.22), 0.0, 1.0)
		var out: = clampf((t - LIFE * 0.55) / (LIFE * 0.45), 0.0, 1.0)
		var scale_k: = (0.55 + 0.45 * k) * (1.0 - out)
		var alpha: = (1.0 - out) * k
		if scale_k <= 0.02 or alpha <= 0.01:
			continue
		var a: = PI * 2.0 * float(i) / float(STARS) + 0.32
		var off: = Vector2(cos(a), sin(a) * 0.75) * clampf(hpx * 0.4, 20.0, 72.0)
		var p: = centre + off
		_star(p, unit * scale_k, Color(GOLD.r, GOLD.g, GOLD.b, alpha), a)
		_star(p, unit * scale_k * 0.45, Color(CREAM.r, CREAM.g, CREAM.b, alpha), a)





func _star(c: Vector2, rad: float, col: Color, rot: float) -> void :
	if rad < 1.5 or col.a <= 0.0 or not c.is_finite():
		return
	for i in 8:
		var a0: = rot + float(i) * PI / 4.0
		var a1: = rot + float(i + 1) * PI / 4.0
		var r0: float = rad if i % 2 == 0 else rad * 0.35
		var r1: float = rad * 0.35 if i % 2 == 0 else rad
		var p1: = c + Vector2(cos(a0), sin(a0)) * r0
		var p2: = c + Vector2(cos(a1), sin(a1)) * r1


		draw_primitive(PackedVector2Array([c, p1, p2]), 
			PackedColorArray([col, col, col]), PackedVector2Array())
