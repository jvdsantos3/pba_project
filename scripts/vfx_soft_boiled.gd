extends Control




const LIFE: = 2.8
const TOSS_AT: = 0.2
const TOSS: = 0.9
const EAT: = 0.4
const HEARTS_AT: = 1.5
const PLUS_AT: = 1.7
const PLUS_LIFE: = 0.9

var user: Node3D
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_soft_boiled")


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
	var mouth: = Vector2(feet.x, feet.y - hpx * 0.55)
	var eggu: = u * 1.1
	if _t >= TOSS_AT and _t < TOSS_AT + TOSS:
		var p: = (_t - TOSS_AT) / TOSS
		var at: = mouth + Vector2( - hpx * 0.25 * (1.0 - p), - sin(p * PI) * hpx * 1.0)
		preload("res://scripts/vfx_egg_shot.gd").draw_egg(self, at, eggu, p * 2.0, 1.0)
	elif _t >= TOSS_AT + TOSS and _t < TOSS_AT + TOSS + EAT:
		var q: = (_t - TOSS_AT - TOSS) / EAT
		preload("res://scripts/vfx_egg_shot.gd").draw_egg(self, mouth, eggu * (1.0 - q), 0.0, 1.0)
	if _t > HEARTS_AT and _t < HEARTS_AT + 0.9:
		var p: = (_t - HEARTS_AT) / 0.9
		for i in 6:
			var hx: = feet.x + (_rnd(float(i)) - 0.5) * hpx * 0.8
			var hy: = feet.y - hpx * 0.45 - p * hpx * 0.9 - _rnd(float(i + 9)) * hpx * 0.25
			var c: = Color("ff80a8", 1.0 - p)
			draw_rect(Rect2(Vector2(hx - u * 2.0, hy).round(), Vector2(u * 2.0, u * 2.0)), c)
			draw_rect(Rect2(Vector2(hx + u, hy).round(), Vector2(u * 2.0, u * 2.0)), c)
			draw_rect(Rect2(Vector2(hx - u, hy + u * 2.0).round(), Vector2(u * 3.0, u * 2.0)), c)
	for k in 4:
		var d: = _t - PLUS_AT - float(k) * 0.18
		if d <= 0.0 or d >= PLUS_LIFE:
			continue
		var p: = d / PLUS_LIFE
		var at: = Vector2(feet.x + (float(k) - 1.5) * hpx * 0.3, feet.y - hpx * 0.3 - p * hpx * 1.1)
		var c: = Color("8fe070", 1.0 - p)
		draw_rect(Rect2(at + Vector2( - u, - u * 3.0), Vector2(u * 2.0, u * 6.0)), c)
		draw_rect(Rect2(at + Vector2( - u * 3.0, - u), Vector2(u * 6.0, u * 2.0)), c)
		draw_rect(Rect2(at + Vector2( - u, - u), Vector2(u * 2.0, u * 2.0)), Color("d8ffc0", 1.0 - p))
