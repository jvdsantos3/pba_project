extends Control




const SPOON: = preload("res://assets/vfx/kinesis_spoon.png")
const BEND: = 0.5
const RING_AT: = 0.5
const RING: = 0.55
const SWAY: = 1.2
const LIFE: = 2.2

var user: Node3D
var target: Node3D
var _t: = 0.0
var _next_ghost: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_kinesis")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user) or not is_instance_valid(target):
		queue_free()
		return
	var sway_t: = _t - (RING_AT + RING)
	if sway_t > 0.0 and sway_t < SWAY and _t >= _next_ghost and target.sprite != null:
		_next_ghost = _t + 0.06
		var side: Vector3 = target.global_basis.x.normalized() if target.global_basis.x.length() > 0.1 else Vector3.RIGHT
		var off: float = sin(sway_t * 22.0) * target.look_height() * 0.22 * (1.0 - sway_t / SWAY)
		get_node("/root/Vfx").style_a_afterimage(target.sprite, target.sprite.global_position + side * off, 2, {"ghost_tint": Color(0.78, 0.6, 1.0), "ghost_alpha": 0.55, "ghosts": 3}, 0.0, 0.3)
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or not is_instance_valid(target):
		return
	var uf: = cam.unproject_position(user.global_position)
	var tf: = cam.unproject_position(target.global_position)
	var uh: = absf(cam.unproject_position(user.global_position + Vector3.UP * user.look_height()).y - uf.y)
	var u: = maxf(2.0, roundf(uh / 24.0))
	var sdir: = signf(tf.x - uf.x)
	var sp: = uf + Vector2(sdir * uh * 0.35, - uh * 0.55)
	var bend: = clampf((_t - 0.1) / BEND, 0.0, 1.0)

	var sc: = maxf(2.0, roundf(uh / 40.0))
	var neck: = 20.0
	var size: = SPOON.get_size()
	var hand: = sp + Vector2(0, uh * 0.1)
	draw_set_transform(hand + Vector2( - size.x * 0.5 * sc, - size.y * sc), 0.0, Vector2(sc, sc))
	draw_texture_rect_region(SPOON, Rect2(0, neck, size.x, size.y - neck), Rect2(0, neck, size.x, size.y - neck))
	draw_set_transform(hand + Vector2(0, - (size.y - neck) * sc), sdir * bend * 1.0, Vector2(sc, sc))
	draw_texture_rect_region(SPOON, Rect2( - size.x * 0.5, - neck, size.x, neck), Rect2(0, 0, size.x, neck))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tip: = hand + Vector2(sdir * bend * sc * 6.0, - size.y * sc * 0.85)
	var fl: = _t - 0.35
	if fl > 0.0 and fl < 0.2:
		draw_rect(Rect2(tip - Vector2(u * 4.0, u * 6.0), Vector2(u * 8.0, u * 8.0)), Color(1, 1, 1, 1.0 - fl / 0.2))
	var rk: = (_t - RING_AT) / RING
	if rk > 0.0 and rk < 1.0:
		var c: = sp.lerp(tf + Vector2(0, - uh * 0.5), rk) + Vector2(0, uh * 0.1)
		for i in 28:
			var an: = float(i) / 28.0 * TAU
			draw_rect(Rect2((c + Vector2(cos(an) * uh * 0.18, sin(an) * uh * 0.36)).round() - Vector2(u, u) * 0.5, Vector2(u, u) * 1.5), Color(0.78, 0.6, 1.0, 1.0 - rk * 0.3))
