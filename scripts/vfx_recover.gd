extends Control




const LIFE: = 1.6
const GATHER: = 0.3
const FLASH_AT: = 0.3
const PLUS_AT: = 0.35
const PLUS_LIFE: = 0.9
const MOTES: = 26

var user: Node3D
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_recover")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or cam.is_position_behind(user.global_position):
		return
	var feet: = cam.unproject_position(user.global_position)
	var hpx: = absf(cam.unproject_position(user.global_position + Vector3.UP * body_h).y - feet.y)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var centre: = Vector2(feet.x, feet.y - hpx * 0.5)
	if _t < GATHER:
		for i in MOTES:
			var an: = _rnd(float(i)) * TAU
			var r0: = hpx * (1.1 + _rnd(float(i + 40)) * 0.7)
			var ph: = clampf(_t / GATHER * 0.85 + _rnd(float(i + 80)) * 0.15, 0.0, 1.0)
			var r: = r0 * (1.0 - ph)
			var at: = centre + Vector2(cos(an) * r, sin(an) * r * 0.8)
			var c: = Color("8fe070") if i % 2 == 0 else Color("e8ffe0")
			c.a = minf(1.0, ph * 3.0)
			draw_rect(Rect2(at.round() - Vector2(u, u), Vector2(u * 2.0, u * 2.0)), c)
	if _t > FLASH_AT and _t < FLASH_AT + 0.3:
		var p: = (_t - FLASH_AT) / 0.3
		var k: = 1.0 - absf(p * 2.0 - 1.0)
		draw_rect(Rect2(centre - Vector2(hpx * 0.4, hpx * 0.5), Vector2(hpx * 0.8, hpx)), Color(0.9, 1.0, 0.88, 0.35 * k))
	for k in 5:
		var d: = _t - PLUS_AT - float(k) * 0.12
		if d <= 0.0 or d >= PLUS_LIFE:
			continue
		var p: = d / PLUS_LIFE
		var at: = Vector2(feet.x + (float(k) - 2.0) * hpx * 0.25, feet.y - hpx * 0.4 - p * hpx * 1.0)
		var c: = Color("8fe070", 1.0 - p)
		draw_rect(Rect2(at + Vector2( - u, - u * 3.0), Vector2(u * 2.0, u * 6.0)), c)
		draw_rect(Rect2(at + Vector2( - u * 3.0, - u), Vector2(u * 6.0, u * 2.0)), c)
		draw_rect(Rect2(at + Vector2( - u, - u), Vector2(u * 2.0, u * 2.0)), Color("d8ffc0", 1.0 - p))
