extends Control




const LIFE: = 0.95
const GROW: = 0.38

var at: Vector3
var body_h: = 1.0
var radius_m: = 4.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_blast")


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(at):
		return
	var feet: = cam.unproject_position(at)
	var hpx: = absf(cam.unproject_position(at + Vector3.UP * body_h).y - feet.y)
	var rpx: = absf(cam.unproject_position(at + cam.global_basis.x * radius_m).x - feet.x)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var c: = feet - Vector2(0, hpx * 0.5)
	var grow: = 1.0 - pow(1.0 - clampf(_t / GROW, 0.0, 1.0), 3.0)
	var a: = 1.0 - clampf((_t - 0.33) / 0.55, 0.0, 1.0)
	var r: = roundf(rpx * 0.75 * grow / (u * 2.0)) * u * 2.0
	var y: = - r
	while y <= r:
		var w: = sqrt(maxf(0.0, r * r - y * y))
		draw_rect(Rect2((c + Vector2( - w, y * 0.9)).round(), Vector2(w * 2.0, u * 2.0)), Color(1, 1, 1, a))
		y += u * 2.0
	for ring in [[1.5, Color("fff7d0")], [1.1, Color("ffd870")]]:
		for k in 28:
			var an: = float(k) / 28.0 * TAU
			var p: = c + Vector2(cos(an) * rpx * 0.75 * grow * ring[0], feet.y - c.y + sin(an) * rpx * 0.75 * grow * ring[0] * 0.5)
			draw_rect(Rect2(p.round(), Vector2(u * 3.0, u * 3.0)), Color(ring[1], a))
	var p2: = 1.0 - pow(1.0 - clampf(_t / 0.7, 0.0, 1.0), 3.0)
	for i in 22:
		var an: = _rnd(float(i + 11)) * TAU
		var sp: = (90.0 + _rnd(float(i)) * 150.0) / 150.0 * rpx * 0.9
		var pos: = c + Vector2(cos(an) * sp * p2, sin(an) * sp * p2 * 0.7 + p2 * p2 * hpx * 0.4)
		draw_rect(Rect2(pos.round(), Vector2(u * 2.0, u * 2.0)), Color("fff2b0" if i % 2 == 0 else "ffb060", 1.0 - clampf(_t / LIFE, 0.0, 1.0)))
