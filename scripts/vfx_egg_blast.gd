extends Control




const LIFE: = 0.6
const FIRE: = 0.33
const SHELL: = [Color("fff6e0"), Color("e8d4a8")]
const YOLK: = [Color("ffd84a"), Color("fff0a0")]

var foe: Node3D
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_egg_blast")


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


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
	var c: = feet - Vector2(0, hpx * 0.5)
	if _t < FIRE:
		var q: = _t / FIRE
		var r: = hpx * (0.2 + 0.6 * q)
		for k in 14:
			var an: = float(k) / 14.0 * TAU
			var col: = Color(1.0, 0.59 + 0.24 * q, 0.24, 1.0 - q)
			draw_rect(Rect2((c + Vector2(cos(an) * r, sin(an) * r * 0.8)).round(), Vector2(u * 3.0, u * 3.0)), col)
	for i in 12:
		var an: = - PI * (0.05 + 0.9 * _rnd(float(i)))
		var v: = (0.7 + 1.1 * _rnd(float(i + 40))) * hpx
		var pos: = c + Vector2(cos(an), sin(an)) * v * _t + Vector2(0, hpx * 3.4 * _t * _t)
		var col: Color = SHELL[i % 2] if i % 3 != 0 else YOLK[i % 2]
		draw_rect(Rect2(pos.round(), Vector2(u * 2.0, u * 2.0)), Color(col, 1.0 - _t / LIFE))
