extends Control




const FLY: = 0.65
const LIFE: = 1.5
const LEAF: = [Color("7ecb5a"), Color("9be070"), Color("3f8f3a")]

var user: Node3D
var foe: Node3D
var body_h: = 1.0
var foe_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_tickle")


func _exit_tree() -> void :
	if is_instance_valid(foe) and "fx_deform" in foe:
		foe.fx_deform = Vector2.ONE


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user) or not is_instance_valid(foe):
		queue_free()
		return
	if _t > FLY and "fx_deform" in foe:
		var k: = 1.0 - clampf((_t - FLY - 0.6) / 0.25, 0.0, 1.0)
		foe.fx_deform = Vector2(1.0 + sin(_t * 26.0) * 0.07 * k, 1.0 - absf(sin(_t * 13.0)) * 0.05 * k)
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or not is_instance_valid(foe) or cam.is_position_behind(foe.global_position):
		return
	var uf: = cam.unproject_position(user.global_position)
	var ff: = cam.unproject_position(foe.global_position)
	var hpx: = absf(cam.unproject_position(foe.global_position + Vector3.UP * foe_h).y - ff.y)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var a: = 1.0 - clampf((_t - FLY - 0.6) / 0.25, 0.0, 1.0)
	var g: = clampf(_t / FLY, 0.0, 1.0)
	var from: = uf - Vector2(0, hpx * 0.6)
	var to: = ff - Vector2(0, hpx * 0.55)
	for i in 26:
		var lag: = clampf(g * 1.15 - float(i) * 0.012, 0.0, 1.0)
		var ang: = _t * 5.5 + float(i)
		var pos: Vector2
		if lag >= 1.0:
			pos = to + Vector2(cos(ang) * hpx * 0.55, sin(ang) * hpx * 0.4)
		else:
			pos = from.lerp(to, lag) + Vector2(cos(ang) * hpx * 0.12 * sin(lag * 3.0), - sin(lag * PI) * hpx * 0.45)
		var s: = u * (3.0 if i % 3 == 0 else 2.0)
		draw_rect(Rect2((pos / u).round() * u, Vector2(s, s)), Color(LEAF[i % 3], a))
