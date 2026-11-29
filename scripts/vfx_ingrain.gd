extends Control




const GROW: = 0.7
const PULSE_LIFE: = 0.9
const ROOT_A: = Color("a67a44")
const ROOT_B: = Color("6a4a28")

var user: Node3D
var body_h: = 1.0
var _t: = 0.0
var _pulse: = -1.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_ingrain")


func pulse() -> void :
	_pulse = 0.0


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_t += d
	if _pulse >= 0.0:
		_pulse += d
		if _pulse > PULSE_LIFE:
			_pulse = -1.0
	if not is_instance_valid(user) or not user.combat.ingrained:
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
	var g: = 1.0 - pow(1.0 - clampf(_t / GROW, 0.0, 1.0), 3.0)
	for k in 7:
		var dir: = (float(k) - 3.0) / 3.0
		var reach: = (0.7 + 0.3 * float((k * 37) % 10) / 10.0) * g
		for i in 41:
			var s: = float(i) / 40.0
			if s > reach:
				break
			var x: = feet.x + dir * s * hpx * 1.1 + sin(s * 7.0 + float(k)) * u
			var y: = feet.y + u * 2.0 + s * hpx * 0.55 * (1.0 - absf(dir) * 0.35) + absf(dir) * s * hpx * 0.15
			draw_rect(Rect2((Vector2(x, y) / u).round() * u, Vector2(u * 2.0, u * 2.0)), ROOT_A if i % 5 < 2 else ROOT_B)
	if _pulse >= 0.0:
		var p: = _pulse / PULSE_LIFE
		var a: = 1.0 - p
		for k in 4:
			var at: = Vector2(feet.x + (float(k) - 1.5) * hpx * 0.28, feet.y + hpx * 0.3 - p * hpx * 1.15 + float(k) * u)
			var c: = Color("8fe070", a * (1.0 if k % 2 == 0 else 0.7))
			draw_rect(Rect2(at + Vector2( - u, - u * 3.0), Vector2(u * 2.0, u * 6.0)), c)
			draw_rect(Rect2(at + Vector2( - u * 3.0, - u), Vector2(u * 6.0, u * 2.0)), c)
