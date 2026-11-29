extends Control




const GOLD: = Color(1.0, 0.847, 0.29)
const CREAM: = Color(1.0, 0.965, 0.784)

var user: Node3D = null
var anchor: = Vector3.ZERO
var body_h: = 1.0
var gp: Dictionary = {}
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_glint")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t * 1000.0 > float(gp.start_ms) + float(gp.travel_ms):
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or body_h <= 0.0:
		return
	var t: = _t * 1000.0
	var r: = clampf((t - float(gp.start_ms)) / float(gp.travel_ms), 0.0, 1.0)
	if t < float(gp.start_ms):
		return
	var hpx: = absf(cam.unproject_position(anchor - Vector3(0, body_h * 0.5, 0)).y - cam.unproject_position(anchor + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return

	var ah: float = user.look_height() if user.has_method("look_height") else 1.0
	var away: Vector3 = anchor - user.global_position
	away.y = 0.0
	var back: Vector3 = - away.normalized() * (float(gp.end_back) * ah) if away.length_squared() > 0.0001 else Vector3.ZERO
	var s: = cam.unproject_position(anchor)
	var e: = cam.unproject_position(user.global_position + back + Vector3(0, float(gp.end_up) * ah, 0))
	var ease_r: = 1.0 - pow(1.0 - r, 3.0)
	var p: = Vector2(lerpf(s.x, e.x, ease_r), lerpf(s.y, e.y, r) - float(gp.arc) * hpx * sin(PI * r))
	var alpha: = 1.0 - clampf((r - 0.85) / 0.15, 0.0, 1.0)
	_star(p, hpx * float(gp.size), Color(GOLD.r, GOLD.g, GOLD.b, alpha), r * 3.0)
	_star(p, hpx * float(gp.size) * 0.5, Color(CREAM.r, CREAM.g, CREAM.b, alpha), r * 3.0)




func _star(c: Vector2, rad: float, col: Color, rot: float) -> void :
	if rad < 0.5 or col.a <= 0.0:
		return
	for i in 8:
		var a0: = rot + float(i) * PI / 4.0
		var a1: = rot + float(i + 1) * PI / 4.0
		var r0: = rad * (0.35 if i % 2 == 1 else 1.0)
		var r1: = rad * (0.35 if (i + 1) % 2 == 1 else 1.0)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * r0, c + Vector2(cos(a1), sin(a1)) * r1]), col)
