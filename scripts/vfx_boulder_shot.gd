extends Control





const TEX: = preload("res://assets/vfx/pmd/brown_boulder.png")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0

var user: Node3D
var target: Node3D
var k: = 0
var flight: = 0.36
var _age: = 0.0
var _from: = Vector3.ZERO


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_boulder_shot")
	_from = _horn()


func _horn() -> Vector3:
	var h: float = user.look_height()
	return user.sprite.global_position + user.aim_dir() * h * 0.5 + Vector3.UP * h * 0.55


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _age > flight or not is_instance_valid(user) or not is_instance_valid(target):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(target):
		return
	var feet: Vector3 = user.sprite.global_position
	var hpx: = maxf(absf(cam.unproject_position(feet + Vector3.UP * user.look_height()).y - cam.unproject_position(feet).y) * ART_BOOST, ART_MIN_PX)
	var a: = cam.unproject_position(_from)
	var spot: = Vector2(((k % 2) - 0.5) * hpx * 0.1, ((k % 3) - 1) * hpx * 0.12)
	var z: = cam.unproject_position(target.global_position + Vector3.UP * target.look_height() * 0.45) + spot
	var p: = clampf(_age / flight, 0.0, 1.0)
	for g in range(3, 0, -1):
		var q: = maxf(0.0, p - float(g) * 0.05)
		_boulder(_pt(a, z, q, hpx), hpx * 0.55, 0.28 * (1.0 - float(g) / 4.0), _age - float(g) * 0.04)
	_boulder(_pt(a, z, p, hpx), hpx * 0.7, 1.0, _age)


func _pt(a: Vector2, z: Vector2, q: float, hpx: float) -> Vector2:
	return a.lerp(z, q) - Vector2(0, sin(PI * q) * hpx * 0.55)


func _boulder(at: Vector2, size: float, alpha: float, t: float) -> void :
	var frame: = int(maxf(t, 0.0) / 0.11) % 2
	var s: = roundf(size / 4.0) * 4.0
	draw_texture_rect_region(TEX, Rect2((at - Vector2(s, s) * 0.5).round(), Vector2(s, s)), 
		Rect2(frame * 32, 0, 32, 32), Color(1, 1, 1, alpha))
