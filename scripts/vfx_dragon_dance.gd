extends Control



const LIFE: = 1.9
const SAWTOOTH: = 0.05

var user: Node3D
var body_h: = 1.0
var _t: = 0.0
var _next_ghost: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_dragon_dance")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user):
		queue_free()
		return
	if _t >= _next_ghost and _t < 1.7:
		_next_ghost = _t + SAWTOOTH
		var vfx: = get_node("/root/Vfx")
		vfx.style_a_afterimage(user.sprite, user.sprite.global_position, 1 + int(_t * 20.0) % 3, {"ghost_tint": Color(0.62, 0.88, 1.0), "ghost_alpha": 0.5, "ghosts": 4}, 0.0, 0.25)
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or cam.is_position_behind(user.global_position):
		return
	var feet: = cam.unproject_position(user.global_position)
	var hpx: = absf(cam.unproject_position(user.global_position + Vector3.UP * body_h).y - feet.y)
	var u: = maxf(2.0, roundf(hpx / 24.0))
	var a: = clampf((_t - 0.2) / 0.3, 0.0, 1.0) * (1.0 - clampf((_t - 1.6) / 0.3, 0.0, 1.0))
	if a <= 0.0:
		return
	for i in 26:
		var k: = float(i) / 26.0
		var x: = feet.x + sin(k * PI * 3.0 + _t * 3.0) * hpx * 0.3
		var y: = feet.y - hpx * 0.1 - k * hpx * 1.05
		var col: = Color("9fe0ff") if i % 2 == 1 else Color(1, 1, 1)
		col.a = a * (1.0 - k * 0.4)
		draw_rect(Rect2(Vector2(x, y).round() - Vector2(u, u) * 0.5, Vector2(u, u) * 1.5), col)
