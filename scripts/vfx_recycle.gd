extends Control



const GIVE_AT: = 0.9
const LIFE: = 1.7
const GREEN: = Color("5ad05a")
const GREEN_LIGHT: = Color("b8f0a8")
const BERRY: = Color("e0405a")
const LEAF: = Color("5ad05a")

var user: Node3D
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_recycle")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or user.get("sprite") == null or cam.is_position_behind(user.global_position):
		return
	var base: Vector3 = user.sprite.global_position
	var feet: = cam.unproject_position(base)
	var hpx: = maxf(absf(cam.unproject_position(base + Vector3.UP * user.look_height()).y - feet.y), 36.0)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var c: = feet + Vector2(0, - hpx * 0.5)
	if _t < GIVE_AT:
		var q: = _t / GIVE_AT
		var r: = hpx * (0.75 - 0.25 * q)
		var a: = clampf(minf(q * 5.0, (1.0 - q) * 5.0 + 0.4), 0.0, 1.0)
		for i in 3:
			var an: = q * TAU * 1.6 + float(i) * TAU / 3.0
			_arrow(c + Vector2(cos(an), sin(an) * 0.45) * r, an + PI * 0.5, u, a)
	var gt: = _t - GIVE_AT
	if gt >= -0.2 and gt < 0.8:
		var k: = clampf((gt + 0.2) / 0.5, 0.0, 1.0)
		var settle: = clampf(gt / 0.3, 0.0, 1.0)
		var at: = feet + Vector2(0, - hpx * 1.15 - (1.0 - k) * hpx * 0.6 + sin(settle * PI) * 0.0)
		var a2: = 1.0 - clampf((gt - 0.35) / 0.45, 0.0, 1.0)
		_berry(at.round(), u, a2)
		if gt > 0.0 and gt < 0.3:
			for i in 6:
				var an: = float(i) / 6.0 * TAU
				var sp: = at + Vector2(cos(an), sin(an)) * u * 6.0 * gt / 0.3
				draw_rect(Rect2(sp.round(), Vector2(u, u)), Color(GREEN_LIGHT, 1.0 - gt / 0.3))


func _arrow(at: Vector2, ang: float, u: float, a: float) -> void :
	draw_set_transform(at.round(), ang, Vector2.ONE)
	draw_rect(Rect2( - u * 3.0, - u * 0.6, u * 4.0, u * 1.2), Color(GREEN, a))
	draw_colored_polygon(PackedVector2Array([Vector2(u * 1.0, - u * 2.0), Vector2(u * 4.0, 0), Vector2(u * 1.0, u * 2.0)]), Color(GREEN_LIGHT, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _berry(p: Vector2, u: float, a: float) -> void :
	draw_rect(Rect2(p - Vector2(u * 3.0, u * 3.0), Vector2(u * 6.0, u * 6.0)), Color(BERRY, a))
	draw_rect(Rect2(p + Vector2( - u, - u * 5.0), Vector2(u * 2.0, u * 2.0)), Color(LEAF, a))
	draw_rect(Rect2(p + Vector2( - u, - u * 2.0), Vector2(u * 2.0, u * 2.0)), Color(1, 1, 1, a * 0.7))
