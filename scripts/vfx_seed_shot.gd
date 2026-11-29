extends Control




const SEED: = preload("res://assets/vfx/pmd/seed_rse.png")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0

var user: Node3D
var target: Node3D
var flight: = 0.13
var _age: = 0.0
var _from: = Vector3.ZERO
var _to: = Vector3.ZERO


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_seed_shot")
	_from = _mouth()
	_to = _foe_centre()


func _mouth() -> Vector3:
	var h: float = user.look_height()
	return user.sprite.global_position + user.aim_dir() * h * 0.5 + Vector3.UP * h * 0.5


func _foe_centre() -> Vector3:
	var flat: Vector3 = user.aim_dir()
	return target.global_position - flat * target.look_height() * 0.1 + Vector3.UP * target.look_height() * 0.5


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if is_instance_valid(target):
		_to = _foe_centre()
	if _age > flight or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var feet: Vector3 = user.sprite.global_position
	var hpx: = maxf(absf(cam.unproject_position(feet + Vector3.UP * user.look_height()).y - cam.unproject_position(feet).y) * ART_BOOST, ART_MIN_PX)
	var p: = _age / flight
	var a: = cam.unproject_position(_from)
	var z: = cam.unproject_position(_to)
	for i in range(3, 0, -1):
		_seed(a.lerp(z, maxf(0.0, p - 0.05 * i)), hpx * 0.22 * (1.0 - i * 0.18), 0.0, 0.5 - i * 0.12)
	_seed(a.lerp(z, p), hpx * 0.3, p * 8.0, 1.0)


func _seed(at: Vector2, sz: float, rot: float, alpha: float) -> void :
	draw_set_transform(at, rot, Vector2.ONE)
	draw_texture_rect(SEED, Rect2(Vector2( - sz, - sz) * 0.5, Vector2(sz, sz)), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
