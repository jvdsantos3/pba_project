extends Control



const BEATS: = [0.0, 0.35, 0.7, 1.05]
const BEAT_LIFE: = 0.42

var user: Node3D
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_drum")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > BEATS[BEATS.size() - 1] + BEAT_LIFE or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


func _ring(centre: Vector2, r: float, u: float, col: Color) -> void :
	for i in 28:
		var an: = float(i) / 28.0 * TAU
		var at: = centre + Vector2(cos(an) * r, sin(an) * r * 0.5)
		draw_rect(Rect2(at.round() - Vector2(u, u) * 0.5, Vector2(u, u)), col)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or cam.is_position_behind(user.global_position):
		return
	var feet: = cam.unproject_position(user.global_position)
	var hpx: = absf(cam.unproject_position(user.global_position + Vector3.UP * body_h).y - feet.y)
	var u: = maxf(2.0, roundf(hpx / 24.0))
	var belly: = Vector2(feet.x, feet.y - hpx * 0.35)
	for b in BEATS:
		var d: float = _t - b
		if d < 0.0 or d > BEAT_LIFE:
			continue
		var k: = d / BEAT_LIFE
		_ring(belly, hpx * (0.15 + 0.7 * k), u, Color(1.0, 0.72, 0.44, 1.0 - k))
		_ring(belly, hpx * (0.06 + 0.4 * k), u, Color(1.0, 0.95, 0.88, (1.0 - k) * 0.8))
