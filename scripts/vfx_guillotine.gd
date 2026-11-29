extends Control




const DROP: = 0.09
const HOLD: = 0.3
const LIFE: = 0.85
const STEEL: = Color("b9c4d4")
const LIGHT: = Color("f2f6ff")
const DARK: = Color("5a6478")
const FRAME: = Color("3a2a1c")

var foe: Node3D
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_guillotine")


static func _out(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(foe):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(foe) or cam.is_position_behind(foe.global_position):
		return
	var feet: = cam.unproject_position(foe.global_position)
	var hpx: = absf(cam.unproject_position(foe.global_position + Vector3.UP * body_h).y - feet.y)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var p: = u * 2.0
	var w: = p * 12.0
	var cut_y: = feet.y - hpx * 0.5
	var y: float
	var a: = 1.0
	if _t < DROP:
		y = cut_y - (1.0 - _out(_t / DROP)) * (hpx * 3.2)
	elif _t < DROP + HOLD:
		y = cut_y
	else:
		var q: = (_t - DROP - HOLD) / 0.3
		y = cut_y - _out(q) * hpx * 1.2
		a = 1.0 - clampf(q, 0.0, 1.0)
	if a > 0.0:
		_blade(Vector2(feet.x, y), w, hpx, p, a)
	if _t >= DROP:
		var d: = _t - DROP
		var f: = 1.0 - clampf(d / 0.22, 0.0, 1.0)
		if f > 0.0:
			draw_rect(Rect2(feet.x - w * 0.8, cut_y - u, w * 1.6, u * 2.0), Color(1, 1, 1, f))
			draw_rect(Rect2(feet.x - w * 0.55, cut_y - u * 3.0, w * 1.1, u * 6.0), Color(1, 1, 1, f * 0.35))
		for i in 12:
			var q2: = clampf(d / 0.4, 0.0, 1.0)
			var dir: = -1.0 if i % 2 == 0 else 1.0
			var at: = Vector2(feet.x + dir * w * (0.2 + 0.7 * q2 * (0.4 + 0.6 * fposmod(float(i) * 0.37, 1.0))), cut_y - q2 * (1.0 - q2) * hpx * 0.9 * fposmod(float(i) * 0.61, 1.0))
			draw_rect(Rect2(at.round(), Vector2(u * 2.0, u * 2.0)), Color(LIGHT, 1.0 - q2))



func _blade(at: Vector2, w: float, hpx: float, p: float, a: float) -> void :
	var x: = roundf(at.x - w * 0.5)
	var h: = hpx * 2.6
	var bottom: = at.y
	draw_rect(Rect2(x - p, bottom - h, p, h), Color(FRAME, a))
	draw_rect(Rect2(x + w, bottom - h, p, h), Color(FRAME, a))
	var pts: = PackedVector2Array([Vector2(x, bottom - h), Vector2(x + w, bottom - h), Vector2(x + w, bottom - p * 3.0), Vector2(x, bottom + p * 3.0)])
	draw_colored_polygon(pts, Color(STEEL, a))
	draw_rect(Rect2(x + p, bottom - h, p * 2.0, h - p * 3.0), Color(LIGHT, a * 0.55))
	draw_rect(Rect2(x + w - p * 2.0, bottom - h, p * 2.0, h - p * 2.0), Color(DARK, a))
	draw_line(Vector2(x, bottom + p * 3.0), Vector2(x + w, bottom - p * 3.0), Color(1, 1, 1, a), maxf(u_line(p), 2.0))
	draw_rect(Rect2(x - p, bottom - h, w + p * 2.0, p * 2.0), Color(FRAME, a))


static func u_line(p: float) -> float:
	return p * 0.7
