extends Control






const DROP: = 0.1
const HOLD: = 0.26
const LIFE: = 0.9
const SOLE: = Color("3a2a18")
const BODY: = Color("7a6a5a")
const LIGHT: = Color("a89a88")
const TOP: = Color("5a4a3a")
const DIRT: = Color("a67a44")
const CRACK: = Color("120c06")

var foe: Node3D

var cfg: = {}
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_hoof")


func _exit_tree() -> void :
	if is_instance_valid(foe) and "fx_deform" in foe:
		foe.fx_deform = Vector2.ONE


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


static func _out(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)



static func squash(t: float) -> float:
	if t < DROP:
		return 0.0
	return 1.0 - clampf((t - DROP - HOLD) / 0.2, 0.0, 1.0) if t > DROP + HOLD else 1.0


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(foe):
		queue_free()
		return
	if "fx_deform" in foe:
		var k: = squash(_t) * _out((_t - DROP) / 0.06)
		foe.fx_deform = Vector2(1.0 + 0.45 * k, 1.0 - 0.5 * k)
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(foe) or cam.is_position_behind(foe.global_position):
		return
	var feet: = cam.unproject_position(foe.global_position) + Vector2(0, 2)
	var hpx: = absf(cam.unproject_position(foe.global_position + Vector3.UP * body_h).y - feet.y)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var p: = u * 2.0
	var w: = p * 16.0

	var y: float
	var a: = 1.0
	if _t < DROP:
		y = feet.y - hpx * 0.5 - (1.0 - _out(_t / DROP)) * hpx * 2.6
	elif _t < DROP + HOLD:
		y = feet.y - hpx * 0.5
	else:
		var q: = (_t - DROP - HOLD) / 0.26
		y = feet.y - hpx * 0.5 - _out(q) * hpx * 0.7
		a = 1.0 - clampf(q, 0.0, 1.0)
	if a > 0.0:
		if bool(cfg.get("claw", false)):
			_claw(Vector2(feet.x, y), w, p, a)
		else:
			_hoof(Vector2(feet.x, y), w, p, a)
	if _t >= DROP:
		var d: = _t - DROP
		_cracks(feet + Vector2(0, 2), hpx, u, d / 0.24, 1.0 - clampf((d - 0.5) / 0.4, 0.0, 1.0))
		_dirt(feet, hpx, u, d / 0.52)


func _hoof(at: Vector2, w: float, p: float, a: float) -> void :
	var x: = roundf(at.x - w * 0.5)
	var y: = roundf(at.y)
	draw_rect(Rect2(x, y - p, w, p), Color(SOLE, a))
	draw_rect(Rect2(x + p, y - p * 5.0, w - 2.0 * p, p * 4.0), Color(BODY, a))
	draw_rect(Rect2(x + p, y - p * 5.0, w - 2.0 * p, p), Color(LIGHT, a))
	draw_rect(Rect2(x + p, y - p * 5.0, p, p * 4.0), Color(LIGHT, a))
	for i in range(1, 3):
		draw_rect(Rect2(x + roundf(w * i / 3.0) - p * 0.5, y - p * 3.0, p, p * 3.0), Color(SOLE, a))
	draw_rect(Rect2(x + p * 2.0, y - p * 9.0, w - 4.0 * p, p * 4.0), Color(TOP, a))


func _claw(at: Vector2, w: float, p: float, a: float) -> void :
	var shell: = Color("d8503c")
	var light: = Color("f08c6c")
	var dark: = Color("7a2418")
	var x: = roundf(at.x - w * 0.5)
	var y: = roundf(at.y)
	var arm: = w * 0.46
	draw_rect(Rect2(x + w * 0.5 - arm * 0.5, y - p * 15.0, arm, p * 6.0), Color(shell, a))
	draw_rect(Rect2(x + w * 0.5 - arm * 0.5, y - p * 15.0, p, p * 6.0), Color(light, a))
	draw_rect(Rect2(x, y - p * 9.0, w, p * 4.0), Color(shell, a))
	draw_rect(Rect2(x, y - p * 9.0, w, p), Color(light, a))
	draw_rect(Rect2(x, y - p * 5.0, w * 0.4, p * 5.0), Color(shell, a))
	draw_rect(Rect2(x + w * 0.6, y - p * 5.0, w * 0.4, p * 5.0), Color(shell, a))
	draw_rect(Rect2(x, y - p * 5.0, p, p * 5.0), Color(light, a))
	draw_rect(Rect2(x + w - p, y - p * 5.0, p, p * 5.0), Color(dark, a))
	draw_rect(Rect2(x + w * 0.4, y - p * 5.0, w * 0.2, p * 4.0), Color(dark, a * 0.7))
	draw_rect(Rect2(x, y - p, w * 0.4, p), Color(dark, a))
	draw_rect(Rect2(x + w * 0.6, y - p, w * 0.4, p), Color(dark, a))


func _cracks(c: Vector2, hpx: float, u: float, q: float, a: float) -> void :
	if a <= 0.0:
		return
	for i in 7:
		var ang: = float(i) / 7.0 * TAU + 0.3
		var length: = (0.3 + 0.35 * _rnd(float(i))) * hpx * _out(q)
		var px: = c.x
		var py: = c.y
		for k in 5:
			var nx: = px + cos(ang) * length / 5.0 + (_rnd(float(i * 9 + k)) - 0.5) * u * 3.0
			var ny: = py + sin(ang) * length / 5.0 * 0.3
			draw_rect(Rect2(roundf(minf(px, nx)), roundf(minf(py, ny)), maxf(u, absf(nx - px)), u), Color(CRACK, a))
			px = nx
			py = ny


func _dirt(c: Vector2, hpx: float, u: float, q: float) -> void :
	if q < 0.0 or q > 1.0:
		return
	var r: = hpx * (0.2 + 0.7 * _out(q))
	for i in 14:
		var ang: = float(i) / 14.0 * TAU
		var s: = u * (3.0 if i % 2 == 0 else 2.0)
		var at: = Vector2(c.x + cos(ang) * r, c.y + sin(ang) * r * 0.28 - q * hpx * 0.18 - float(i % 3) * u)
		draw_rect(Rect2(at.round(), Vector2(s, s)), Color(DIRT, 1.0 - q))
