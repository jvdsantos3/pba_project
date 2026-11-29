extends Control




const RISE: = 0.16
const HOLD: = 0.34
const FALL: = 0.28
const LIFE: = 0.95
const WATER: = Color("69c8ff")
const WATER_DARK: = Color("3a88d8")
const WATER_LIGHT: = Color("bfeaff")
const FOAM: = Color("f2fbff")

var foe: Node3D
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_waterfall")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(foe):
		queue_free()
		return
	queue_redraw()


static func _out(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(foe) or cam.is_position_behind(foe.global_position):
		return
	var feet: = cam.unproject_position(foe.global_position) + Vector2(0, 2)
	var hpx: = absf(cam.unproject_position(foe.global_position + Vector3.UP * body_h).y - feet.y)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var w: = hpx * 0.95
	var full: = hpx * 1.9
	var h: float
	var a: = 1.0
	if _t < RISE:
		h = full * _out(_t / RISE)
	elif _t < RISE + HOLD:
		h = full
	else:
		var q: = clampf((_t - RISE - HOLD) / FALL, 0.0, 1.0)
		h = full * (1.0 - q * q)
		a = 1.0 - q * 0.6
	if h > 1.0:
		var x: = roundf(feet.x - w * 0.5)
		var top: = feet.y - h
		draw_rect(Rect2(x, top, w, h), Color(WATER, 0.5 * a))
		draw_rect(Rect2(x, top, u * 2.0, h), Color(WATER_LIGHT, 0.8 * a))
		draw_rect(Rect2(x + w - u * 2.0, top, u * 2.0, h), Color(WATER_DARK, 0.85 * a))
		for i in 9:
			var sx: = x + w * (0.12 + 0.76 * float(i) / 8.0)
			var off: = fposmod(_t * hpx * 3.0 + float(i) * hpx * 0.37, hpx * 0.9)
			var y0: = feet.y - off
			while y0 > top:
				draw_rect(Rect2(roundf(sx), roundf(maxf(y0 - hpx * 0.22, top)), u, minf(hpx * 0.22, y0 - top)), Color(FOAM, 0.65 * a))
				y0 -= hpx * 0.9
		for i in 7:
			var fx: = x + w * float(i) / 6.0
			var fy: = top + sin(_t * 30.0 + float(i) * 1.3) * u * 1.5
			draw_rect(Rect2(roundf(fx) - u * 2.0, roundf(fy) - u * 2.0, u * 4.0, u * 3.0), Color(FOAM, a))
	if _t >= RISE:
		var d: = _t - RISE
		for i in 14:
			var an: = float(i) / 14.0 * TAU
			var sp: = hpx * (0.15 + 0.7 * fposmod(float(i) * 0.37, 1.0)) * _out(d / 0.5)
			var at: = Vector2(feet.x + cos(an) * sp, feet.y - sin(absf(an)) * sp * 0.5 - fposmod(float(i) * 0.61, 1.0) * hpx * 0.8 * _out(d / 0.5) + d * d * hpx * 1.5)
			draw_rect(Rect2(at.round(), Vector2(u * 2.0, u * 2.0)), Color(WATER_LIGHT, clampf(1.0 - d / 0.7, 0.0, 1.0)))
