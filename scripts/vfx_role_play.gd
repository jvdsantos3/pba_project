extends Control




const FLIGHT_AT: = 0.35
const FLIGHT: = 0.6
const FLASH: = 0.3
const LIFE: = 2.2

var user: Node3D
var target: Node3D
var ability_name: = ""
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_role_play")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user) or not is_instance_valid(target):
		queue_free()
		return
	queue_redraw()


func _star(at: Vector2, u: float, col: Color, k: float) -> void :
	draw_rect(Rect2(at + Vector2( - u, - u * 3.0) * k, Vector2(u * 2.0, u * 6.0) * k), col)
	draw_rect(Rect2(at + Vector2( - u * 3.0, - u) * k, Vector2(u * 6.0, u * 2.0) * k), col)
	draw_rect(Rect2(at + Vector2( - u * 2.0, - u * 2.0) * k, Vector2(u * 4.0, u * 4.0) * k), Color(col.r, col.g, col.b, col.a * 0.9))


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or not is_instance_valid(target):
		return
	var uf: = cam.unproject_position(user.global_position)
	var tf: = cam.unproject_position(target.global_position)
	var uh: = absf(cam.unproject_position(user.global_position + Vector3.UP * user.look_height()).y - uf.y)
	var th: = absf(cam.unproject_position(target.global_position + Vector3.UP * target.look_height()).y - tf.y)
	var u: = maxf(2.0, roundf(uh / 24.0))
	var from: = tf + Vector2(0, - th * 1.05)
	var to: = uf + Vector2(0, - uh * 1.05)
	if _t > FLIGHT_AT and _t < FLIGHT_AT + FLIGHT:
		var k: = (_t - FLIGHT_AT) / FLIGHT
		var e: = k * k * (3.0 - 2.0 * k)
		var at: = from.lerp(to, e) + Vector2(0, - sin(e * PI) * uh * 0.6)
		_star(at, u, Color("ffe070"), 1.3)
		_star(at, u, Color(1, 1, 1), 0.6)
		for i in range(1, 5):
			var q: = maxf(0.0, e - float(i) * 0.05)
			draw_rect(Rect2(from.lerp(to, q) + Vector2(0, - sin(q * PI) * uh * 0.6), Vector2(u, u) * 1.5), Color(1.0, 0.88, 0.44, 1.0 - float(i) / 5.0))
	var f: = _t - FLIGHT_AT - FLIGHT
	if f >= 0.0 and f < FLASH:
		var a: = 1.0 - f / FLASH
		draw_rect(Rect2(to + Vector2( - uh * 0.35, uh * 0.05), Vector2(uh * 0.7, uh * 0.9)), Color(0.92, 0.84, 1.0, a * 0.5))
		_star(to, u * 2.0, Color(1, 1, 1, a), 1.0)
	if f > 0.15 and ability_name != "":
		var a2: = (1.0 - clampf((f - 0.9) / 0.4, 0.0, 1.0)) * clampf((f - 0.15) / 0.2, 0.0, 1.0)
		var font: = ThemeDB.fallback_font
		var txt: = ability_name.to_upper()
		var pos: = to + Vector2( - uh * 0.4, - uh * 0.15 - clampf(f * 20.0, 0.0, 14.0))
		draw_string(font, pos + Vector2(2, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(12.0, u * 6.0)), Color(0, 0, 0, a2))
		draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(12.0, u * 6.0)), Color(0.91, 0.82, 1.0, a2))
