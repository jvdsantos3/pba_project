extends Control



var target: Node3D
var body_h: = 1.0
var _t: = 0.0
var _face: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_nightmare")
	pulse()


func pulse() -> void :
	_face = 0.6


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_t += d
	_face = maxf(_face - d, 0.0)
	if not is_instance_valid(target) or not target.combat.nightmare or not target.alive():
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(target) or cam.is_position_behind(target.global_position):
		return
	var feet: = cam.unproject_position(target.global_position)
	var hpx: = absf(cam.unproject_position(target.global_position + Vector3.UP * body_h).y - feet.y)
	var u: = maxf(2.0, roundf(hpx / 22.0))
	var c: = Vector2(feet.x, feet.y - hpx * 0.5)
	var a: = clampf(_t / 0.4, 0.0, 1.0)
	for i in 30:
		var an: = float(i) / 30.0 * TAU + _t * 2.5
		var r: = hpx * (0.3 + float((i * 37) % 30) / 100.0)
		var col: = Color("3a1a5a") if i % 2 == 0 else Color("6a3a9a")
		col.a = a * 0.75
		draw_rect(Rect2((c + Vector2(cos(an) * r, sin(an) * r * 0.6)).round() - Vector2(u, u) * 0.5, Vector2(u, u) * 1.5), col)
	if _face > 0.0:
		var fa: = clampf(_face / 0.2, 0.0, 1.0)
		var f: = c + Vector2(0, - hpx * 0.85)
		draw_rect(Rect2(f + Vector2( - u * 4.0, - u * 4.0), Vector2(u * 8.0, u * 7.0)), Color(0.1, 0.04, 0.16, fa))
		draw_rect(Rect2(f + Vector2( - u * 3.0, - u * 2.0), Vector2(u * 2.0, u * 2.0)), Color(1.0, 0.23, 0.23, fa))
		draw_rect(Rect2(f + Vector2(u, - u * 2.0), Vector2(u * 2.0, u * 2.0)), Color(1.0, 0.23, 0.23, fa))
		draw_rect(Rect2(f + Vector2( - u * 2.0, u), Vector2(u * 4.0, u)), Color(1.0, 0.23, 0.23, fa))
