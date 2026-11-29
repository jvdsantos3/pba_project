extends Control



const LIFE: = 1.9

var user: Node3D
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_amnesia")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or cam.is_position_behind(user.global_position):
		return
	var feet: = cam.unproject_position(user.global_position)
	var hpx: = absf(cam.unproject_position(user.global_position + Vector3.UP * body_h).y - feet.y)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var a: = clampf((_t - 0.3) / 0.2, 0.0, 1.0) * (1.0 - clampf((_t - 1.6) / 0.3, 0.0, 1.0))
	if a <= 0.0:
		return
	var o: = Vector2(feet.x + hpx * 0.2, feet.y - hpx * 1.25)
	draw_rect(Rect2(o + Vector2( - u * 4.0, - u * 5.0), Vector2(u * 14.0, u * 8.0)), Color(1, 1, 1, a))
	draw_rect(Rect2(o + Vector2( - u * 3.0, u * 3.0), Vector2(u * 3.0, u * 2.0)), Color(1, 1, 1, a))
	var wiped: = int(floorf((_t - 0.6) / 0.25))
	for i in 3:
		var gone: = i < wiped
		draw_rect(Rect2(o + Vector2(u * (float(i) * 4.0 - 1.0), - u * 3.0), Vector2(u * 2.0, u * 2.0)), Color(0.3, 0.3, 0.38, a * (0.15 if gone else 1.0)))
