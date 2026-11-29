extends Control



const SPLASH_AT: = 0.75
const LIFE: = 1.4
const DROP: = Color("7fc8ff")
const DROP_LIGHT: = Color("e6f6ff")
const DROP_DARK: = Color("3a86d0")

var user: Node3D
var target: Node3D
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_tears")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user) or not is_instance_valid(target):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or not is_instance_valid(target):
		return
	var ubase: Vector3 = user.sprite.global_position if user.get("sprite") != null else user.global_position
	var feet: = cam.unproject_position(ubase)
	var hpx: = maxf(absf(cam.unproject_position(ubase + Vector3.UP * user.look_height()).y - feet.y), 36.0)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var facing: = 1.0 if cam.unproject_position(target.global_position).x >= feet.x else -1.0
	var eyes: = feet + Vector2(facing * hpx * 0.18, - hpx * 0.68)
	var tgt: = cam.unproject_position(target.global_position + Vector3.UP * target.look_height() * 0.45)

	for side in [-1.0, 1.0]:
		var o: = eyes + Vector2(side * hpx * 0.12, 0)
		for i in 9:
			var born: = 0.05 + float(i) * 0.065
			var q: = clampf((_t - born) / 0.55, 0.0, 1.0)
			if q <= 0.0 or q >= 1.0:
				continue
			var at: = o.lerp(tgt + Vector2(side * hpx * 0.1, 0), q)
			at.y -= sin(q * PI) * hpx * 0.35
			_drop(at, u, 1.0 - q * 0.2)

		var run: = fposmod(_t * 2.0 + (0.5 if side > 0 else 0.0), 1.0)
		if _t < SPLASH_AT:
			_drop(o + Vector2(side * u, run * hpx * 0.22), u, 0.9 * (1.0 - run))
	if _t > SPLASH_AT:
		var d: = (_t - SPLASH_AT) / 0.5
		for i in 14:
			var an: = float(i) / 14.0 * TAU + 0.2
			var sp: = hpx * (0.15 + 0.35 * fposmod(float(i) * 0.37, 1.0)) * clampf(d, 0.0, 1.0)
			var at2: = tgt + Vector2(cos(an), - absf(sin(an)) * 0.9) * sp + Vector2(0, d * d * hpx * 0.3)
			draw_rect(Rect2(at2.round(), Vector2(u * 2.0, u * 2.0)), Color(DROP, clampf(1.0 - d, 0.0, 1.0)))
		draw_arc(tgt, hpx * (0.25 + 0.4 * clampf(d, 0.0, 1.0)), 0.0, TAU, 24, Color(DROP_LIGHT, clampf(1.0 - d, 0.0, 1.0)), maxf(u, 2.0), true)


func _drop(at: Vector2, u: float, a: float) -> void :
	var p: = at.round()
	draw_rect(Rect2(p + Vector2( - u, - u * 2.0), Vector2(u * 2.0, u * 3.0)), Color(DROP, a))
	draw_rect(Rect2(p + Vector2( - u * 0.5, - u * 3.0), Vector2(u, u)), Color(DROP, a))
	draw_rect(Rect2(p + Vector2( - u, u), Vector2(u * 2.0, u)), Color(DROP_DARK, a))
	draw_rect(Rect2(p + Vector2( - u * 0.5, - u * 1.5), Vector2(u * 0.7, u * 0.7)), Color(DROP_LIGHT, a))
