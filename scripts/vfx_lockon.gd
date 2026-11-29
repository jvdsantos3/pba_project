extends Control



const CLOSE: = 0.5

var user: Node3D
var target: Node3D
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_lockon")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if not is_instance_valid(target) or not is_instance_valid(user) or user.combat.lock_target != target or user.combat.lock_t <= 0.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(target) or cam.is_position_behind(target.global_position):
		return
	var feet: = cam.unproject_position(target.global_position)
	var hpx: = absf(cam.unproject_position(target.global_position + Vector3.UP * body_h).y - feet.y)
	var u: = maxf(2.0, roundf(hpx / 28.0))
	var c: = Vector2(feet.x, feet.y - hpx * 0.5)
	var k: = clampf(_t / CLOSE, 0.0, 1.0)
	var r: = hpx * lerpf(1.6, 0.62, 1.0 - pow(1.0 - k, 3.0))
	var pulse: = 1.0 if k < 1.0 else 0.65 + 0.35 * absf(sin((_t - CLOSE) * 6.0))
	var col: = Color(1.0, 0.27, 0.22, pulse)
	for i in 36:
		var an: = float(i) / 36.0 * TAU
		draw_rect(Rect2((c + Vector2(cos(an), sin(an)) * r).round() - Vector2(u, u) * 0.5, Vector2(u, u)), col)

	var gap: = hpx * 0.12
	for sgn in [-1.0, 1.0]:
		var x0: float = r * 1.18 if sgn > 0.0 else - r * 1.18
		draw_rect(Rect2(c + Vector2(minf(x0, sgn * gap), - u * 0.5), Vector2(absf(x0) - gap, u)).abs(), col)
		draw_rect(Rect2(c + Vector2( - u * 0.5, minf(x0, sgn * gap)), Vector2(u, absf(x0) - gap)).abs(), col)
	draw_rect(Rect2(c - Vector2(u, u) * 0.5, Vector2(u, u)), Color(col.r, col.g, col.b, pulse * 0.8))
