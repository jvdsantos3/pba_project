extends Control



const FALL: = 0.5
const BURST: = 0.5
const TRAVEL: = 0.9
const LIFE: = 2.3
const DARK: = Color("403060")
const VIOLET: = Color("8a60d0")
const LIGHT: = Color("c0a8ff")

var user: Node3D
var target: Node3D
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_memento")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(target):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or not is_instance_valid(target):
		return
	var uh: = maxf(absf(cam.unproject_position(user.global_position + Vector3.UP * user.look_height()).y - cam.unproject_position(user.global_position).y), 40.0)
	var u: = maxf(2.0, roundf(uh / 32.0))
	var up: = cam.unproject_position(user.global_position + Vector3.UP * user.look_height() * 0.5)
	var tp: = cam.unproject_position(target.global_position + Vector3.UP * target.look_height() * 0.5)

	if _t < FALL:
		var k: = _t / FALL
		var at: = (up + Vector2(0, - uh * 1.3 * (1.0 - k * k))).round()
		draw_rect(Rect2(at + Vector2( - u * 2, - u * 4), Vector2(u * 4, u * 6)), DARK)
		draw_rect(Rect2(at + Vector2( - u, - u * 7), Vector2(u * 2, u * 3)), DARK)
		draw_rect(Rect2(at + Vector2( - u, - u * 2), Vector2(u, u * 2)), LIGHT)

	var bt: = _t - FALL
	if bt >= 0.0 and bt < BURST + 0.4:
		for i in 3:
			var q: = clampf(bt / (BURST + 0.2) - float(i) * 0.15, 0.0, 1.0)
			if q > 0.0:
				draw_arc(up, uh * (0.2 + 1.0 * q), 0.0, TAU, 28, Color(VIOLET, (1.0 - q) * 0.9), maxf(u * 2.0, 2.0), true)
		for i in 10:
			var an: = float(i) / 10.0 * TAU
			var rr: = uh * (0.2 + 0.9 * clampf(bt / BURST, 0.0, 1.0))
			draw_rect(Rect2((up + Vector2(cos(an), sin(an) * 0.8) * rr).round() - Vector2(u, u), Vector2(u * 2, u * 2)), Color(LIGHT, 1.0 - clampf(bt / (BURST + 0.4), 0.0, 1.0)))

	var wt: = _t - FALL - 0.25
	if wt >= 0.0 and wt < TRAVEL:
		var k2: = wt / TRAVEL
		var c: = up.lerp(tp, k2)
		for i in 3:
			var rr2: = uh * (0.5 + 0.18 * i) * (0.6 + 0.4 * sin(k2 * PI))
			draw_arc(c, rr2, -1.0, 1.0, 12, Color(VIOLET, 0.75 * (1.0 - 0.3 * i)), maxf(u * 2.0, 2.0), true)
	var at_t: = _t - FALL - 0.25 - TRAVEL
	if at_t >= 0.0 and at_t < 0.7:
		var q2: = at_t / 0.7
		draw_circle(tp, uh * (0.5 + 0.6 * q2), Color(DARK, 0.35 * (1.0 - q2)))
		draw_arc(tp, uh * (0.35 + 1.0 * q2), 0.0, TAU, 28, Color(VIOLET, 1.0 - q2), maxf(u * 3.0, 3.0), true)
