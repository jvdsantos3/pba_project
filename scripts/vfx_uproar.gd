extends Control





const LIFE: = 0.7
const CORE: = Color("fff6c8")
const MID: = Color("ffe9a0")
const NOTES: = [Color("ffe35a"), Color("ff9ac8"), Color("9ad8ff")]

var user: Node3D
var body_h: = 1.0
var seed_i: = 0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_uproar")


func _exit_tree() -> void :
	if is_instance_valid(user) and "fx_deform" in user:
		user.fx_deform = Vector2.ONE


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user):
		queue_free()
		return
	if "fx_deform" in user:
		var k: = sin(clampf(_t / 0.2, 0.0, 1.0) * PI)
		user.fx_deform = Vector2(1.0 - 0.08 * k, 1.0 + 0.12 * k)
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or cam.is_position_behind(user.global_position):
		return
	var feet: = cam.unproject_position(user.global_position)
	var hpx: = absf(cam.unproject_position(user.global_position + Vector3.UP * body_h).y - feet.y)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var c: = feet - Vector2(0, hpx * 0.66)
	var a: = 1.0 - clampf(_t / LIFE, 0.0, 1.0)
	var r0: = hpx * 0.45 + _t * hpx * 3.2
	for k in 2:
		var r: = r0 - float(k) * hpx * 0.2
		if r > 0.0:
			_arc(c, r, 0.0, PI * 1.7, u, Color(CORE if k == 0 else MID, a * (1.0 if k == 0 else 0.7)))
	_arc(c, r0, PI, PI * 0.5, u, Color(CORE, a * 0.6))
	for n in 5:
		var ang: = _rnd(float(seed_i * 7 + n)) * TAU
		var dist: = hpx * (0.5 + 1.6 * _t / LIFE * (0.7 + 0.5 * _rnd(float(n + 3))))
		_note((c + Vector2(cos(ang), sin(ang) * 0.8) * dist).round(), u, Color(NOTES[n % 3], a))


func _arc(c: Vector2, r: float, dir: float, span: float, u: float, col: Color) -> void :
	var n: = maxi(8, int(r * span / (u * 2.0)))
	var step: = u * 2.0
	for i in n + 1:
		var ang: = dir - span * 0.5 + span * float(i) / float(n)
		var p: = Vector2(cos(ang) * r, sin(ang) * r * 0.8)
		draw_rect(Rect2(((c + p) / step).round() * step, Vector2(step, step)), col)


func _note(at: Vector2, u: float, col: Color) -> void :
	draw_rect(Rect2(at, Vector2(u * 3.0, u * 2.0)), col)
	draw_rect(Rect2(at + Vector2(u * 2.0, - u * 6.0), Vector2(u, u * 6.0)), col)
	draw_rect(Rect2(at + Vector2(u * 2.0, - u * 6.0), Vector2(u * 4.0, u * 1.5)), col)
