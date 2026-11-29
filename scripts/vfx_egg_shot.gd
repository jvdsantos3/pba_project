extends Control





const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const ROWS: = [[2, 4], [1, 6], [0, 8], [0, 8], [0, 8], [1, 6], [2, 4]]

var user: Node3D
var target: Node3D
var k: = 0
var flight: = 0.23
var _age: = 0.0
var _from: = Vector3.ZERO



static func draw_egg(ci: CanvasItem, c: Vector2, u: float, rot: float, a: float) -> void :
	ci.draw_set_transform(c.round(), rot, Vector2.ONE)
	for i in ROWS.size():
		var r: Array = ROWS[i]
		ci.draw_rect(Rect2(Vector2((r[0] - 4) * u, (i - 3.5) * u), Vector2(r[1] * u, u)), Color("fff6e0" if i < 2 else "f4e2c0", a))
	ci.draw_rect(Rect2(Vector2(-2.0 * u, -0.5 * u), Vector2(u, u)), Color("d8a070", a))
	ci.draw_rect(Rect2(Vector2(u, u), Vector2(u, u)), Color("d8a070", a))
	ci.draw_rect(Rect2(Vector2(-3.0 * u, 1.5 * u), Vector2(2.0 * u, u)), Color("8a6a48", a))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_egg_shot")
	_from = user.sprite.global_position + user.aim_dir() * user.look_height() * 0.4 + Vector3.UP * user.look_height() * 0.5\
	+ Vector3(0, ((k % 3) - 1) * user.look_height() * 0.12, 0)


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
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var a: = cam.unproject_position(_from)
	var spot: = Vector2(((k % 2) - 0.5) * hpx * 0.1, ((k % 3) - 1) * hpx * 0.1)
	var z: = cam.unproject_position(target.global_position + Vector3.UP * target.look_height() * 0.45) + spot
	var p: = clampf(_age / flight, 0.0, 1.0)
	for g in range(3, 0, -1):
		var q: = maxf(0.0, p - float(g) * 0.07)
		draw_egg(self, a.lerp(z, q), u * 0.8, _age * 14.0, 0.35 * (1.0 - float(g) / 4.0))
	draw_egg(self, a.lerp(z, p), u, _age * 14.0, 1.0)
