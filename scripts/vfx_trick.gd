extends Control



const TRAVEL_AT: = 0.3
const TRAVEL: = 1.0
const LIFE: = 2.2

var user: Node3D
var target: Node3D
var user_item: = true
var target_item: = true
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_trick")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user) or not is_instance_valid(target):
		queue_free()
		return
	queue_redraw()


func _item(at: Vector2, u: float, berry: bool, a: float) -> void :
	var p: = at.round()
	if berry:
		draw_rect(Rect2(p - Vector2(u * 3.0, u * 3.0), Vector2(u * 6.0, u * 6.0)), Color("e0405a", a))
		draw_rect(Rect2(p + Vector2( - u, - u * 5.0), Vector2(u * 2.0, u * 2.0)), Color("5ad05a", a))
		draw_rect(Rect2(p + Vector2( - u, - u * 2.0), Vector2(u * 2.0, u * 2.0)), Color(1, 1, 1, a * 0.7))
	else:
		draw_rect(Rect2(p + Vector2( - u * 3.0, - u), Vector2(u * 6.0, u * 4.0)), Color("9aa6b8", a))
		draw_rect(Rect2(p + Vector2( - u * 2.0, - u * 3.0), Vector2(u * 4.0, u * 2.0)), Color("c8d2e0", a))
		draw_rect(Rect2(p + Vector2( - u, - u), Vector2(u * 2.0, u * 2.0)), Color(1, 1, 1, a * 0.7))


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or not is_instance_valid(target):
		return
	var uf: = cam.unproject_position(user.global_position)
	var tf: = cam.unproject_position(target.global_position)
	var hpx: = absf(cam.unproject_position(user.global_position + Vector3.UP * body_h).y - uf.y)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var ua: = uf + Vector2(0, - hpx * 0.9)
	var ta: = tf + Vector2(0, - hpx * 0.75)
	var fade: = 1.0 - clampf((_t - 1.8) / 0.4, 0.0, 1.0)
	if _t < TRAVEL_AT:
		var lift: = clampf(_t / TRAVEL_AT, 0.0, 1.0) * hpx * 0.1
		if user_item:
			_item(ua + Vector2(0, - lift), u, false, 1.0)
		if target_item:
			_item(ta + Vector2(0, - lift), u, true, 1.0)
	elif _t < TRAVEL_AT + TRAVEL:
		var k: = (_t - TRAVEL_AT) / TRAVEL
		var e: = k * k * (3.0 - 2.0 * k)
		var arc: = sin(e * PI) * hpx * 0.6
		if user_item:
			_item(ua.lerp(ta, e) + Vector2(0, - arc), u, false, 1.0)
		if target_item:
			_item(ta.lerp(ua, e) + Vector2(0, - arc * 0.8), u, true, 1.0)
		for i in range(1, 6):
			var q: = maxf(0.0, e - float(i) * 0.04)
			var qa: = sin(q * PI) * hpx * 0.6
			if user_item:
				draw_rect(Rect2((ua.lerp(ta, q) + Vector2(0, - qa)).round(), Vector2(u, u) * 1.5), Color(0.9, 0.9, 1.0, 1.0 - float(i) / 6.0))
			if target_item:
				draw_rect(Rect2((ta.lerp(ua, q) + Vector2(0, - qa * 0.8)).round(), Vector2(u, u) * 1.5), Color(1.0, 0.7, 0.75, 1.0 - float(i) / 6.0))
	else:
		var d: = _t - TRAVEL_AT - TRAVEL
		if user_item:
			_item(ta, u, false, fade)
		if target_item:
			_item(ua, u, true, fade)
		var qa: = (1.0 - clampf(d / 0.9, 0.0, 1.0)) * fade
		var f: = ThemeDB.fallback_font
		for at in [ua, ta]:
			draw_string(f, at + Vector2( - u * 2.0, - hpx * 0.3 - d * hpx * 0.2), "?", HORIZONTAL_ALIGNMENT_CENTER, -1, int(u * 9.0), Color(0.9, 0.82, 1.0, qa))
