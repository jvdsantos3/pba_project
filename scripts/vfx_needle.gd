extends Control





const TEX: = preload("res://assets/vfx/pmd/pin_missile.png")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const LODGE: = 0.52
const LODGE_FADE: = 0.18

var user: Node3D
var target: Node3D
var art: = "needle"
var size_mul: = 1.0
var k: = 0
var flight: = 0.3
var _age: = 0.0
var _from: = Vector3.ZERO


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_needle")
	_from = _mouth()


func _mouth() -> Vector3:
	var h: float = user.look_height()
	return user.sprite.global_position + user.aim_dir() * h * 0.5 + Vector3.UP * h * 0.5


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	var life: = flight + 0.12 if art == "bone" else flight + LODGE + LODGE_FADE
	if _age > life or not is_instance_valid(user) or not is_instance_valid(target):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(target):
		return
	var feet: Vector3 = user.sprite.global_position
	var hpx: = maxf(absf(cam.unproject_position(feet + Vector3.UP * user.look_height()).y - cam.unproject_position(feet).y) * ART_BOOST, ART_MIN_PX)
	var len: = hpx * 0.62 * size_mul
	var off: = Vector2((k - 1) * hpx * 0.06, (k - 1) * hpx * 0.2)
	var a: = cam.unproject_position(_from) + Vector2(0, (k - 1) * hpx * 0.12)
	var foe: = cam.unproject_position(target.global_position + Vector3.UP * target.look_height() * 0.5)
	var z: = foe + off
	var ang: = (z - a).angle()
	if art == "bone":
		_draw_bone(a, z, hpx)
		return
	if _age < flight:
		var p: = _age / flight
		for i in range(3, 0, -1):
			_needle(a.lerp(z, maxf(0.0, p - i * 0.05)), ang, len * (1.0 - i * 0.15), 0.35 - i * 0.08, 0)
		_needle(a.lerp(z, p), ang, len, 1.0, int(_age / 0.06) % 2)
	else:
		var q: = clampf((_age - flight - LODGE) / LODGE_FADE, 0.0, 1.0)
		_needle(z - Vector2(cos(ang), sin(ang)) * len * 0.25, ang, len, 1.0 - q, 0)




func _draw_bone(a: Vector2, z: Vector2, hpx: float) -> void :
	var u: = maxf(2.0, roundf(hpx * size_mul / 24.0))
	if _age >= flight:
		var q: = clampf((_age - flight) / 0.12, 0.0, 1.0)
		for i in 5:
			var an: = float(i) / 5.0 * TAU + 0.5
			var at: = z + Vector2(cos(an), sin(an)) * u * 5.0 * q
			draw_rect(Rect2(at.round() - Vector2(u, u) * 0.5, Vector2(u, u)), Color("f4ecd0", 1.0 - q))
		return
	var p: = _age / flight
	var c: = a.lerp(z, p) + Vector2(0.0, - sin(p * PI) * hpx * 0.25)
	var spin: = _age * 22.0 + float(k) * 1.3
	draw_set_transform(c, spin, Vector2.ONE)
	var bone: = Color("f4ecd0")
	var shade: = Color("c8b890")
	draw_rect(Rect2( - u * 4.0, - u * 0.8, u * 8.0, u * 1.6), bone)
	for side in [-1.0, 1.0]:
		draw_rect(Rect2(side * u * 4.0 - u * 1.2, - u * 1.9, u * 2.4, u * 1.6), bone)
		draw_rect(Rect2(side * u * 4.0 - u * 1.2, u * 0.3, u * 2.4, u * 1.6), bone)
		draw_rect(Rect2(side * u * 4.0 - u * 1.2, u * 1.4, u * 2.4, u * 0.5), shade)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _needle(at: Vector2, ang: float, size: float, alpha: float, frame: int) -> void :
	if alpha <= 0.0:
		return
	var flip: = cos(ang) < 0.0
	var a2: = atan2(sin(ang), - cos(ang)) if flip else ang
	var deg: = rad_to_deg(a2)
	var row: = 0
	var best: = 1000000000.0
	var rows: = [-90.0, -45.0, 0.0, 45.0, 90.0]
	for i in 5:
		var d: = absf(float(rows[i]) - deg)
		if d < best:
			best = d
			row = i
	draw_set_transform(at, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	draw_texture_rect_region(TEX, Rect2(Vector2( - size, - size) * 0.5, Vector2(size, size)), Rect2(frame * 24, row * 24, 24, 24), Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
