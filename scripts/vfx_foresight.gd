extends Control

const LENS: = preload("res://assets/vfx/pmd/foresight_glass.png")
var user: Node3D
var target: Node3D
var age: = 0.0
var landed: = false
var scent: = false

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("foresight_fx")

func _process(delta: float) -> void :
	age += delta * get_node("/root/Battle").fight_speed()
	if age >= 2.3 or not is_instance_valid(target) or not target.alive() or target.recalling:
		queue_free()
		return
	queue_redraw()

func _point(cam: Camera3D, body: Node3D, up: float) -> Vector2:
	return cam.unproject_position(body.sprite.global_position + Vector3.UP * body.look_height() * up)

func _height(cam: Camera3D, body: Node3D) -> float:
	return maxf(24.0, _point(cam, body, 0).distance_to(_point(cam, body, 1)))

func _corners(at: Vector2, r: float, h: float, col: Color) -> void :
	var unit: = maxf(2.0, roundf(h / 55.0))
	var len: = maxf(6.0, roundf(h * 12.0 / 110.0))
	for dx in [-1, 1]:
		for dy in [-1, 1]:
			var p: = (at + Vector2(dx, dy) * r).round()
			draw_rect(Rect2(p - Vector2(len if dx > 0 else 0, 0), Vector2(len + unit, unit)), col)
			draw_rect(Rect2(p - Vector2(0, len if dy > 0 else 0), Vector2(unit, len + unit)), col)

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(target) or cam.is_position_behind(target.global_position):
		return
	if scent and age < 0.9 and is_instance_valid(user) and user.alive() and not user.recalling:
		var uh2: = _height(cam, user)
		var from: = _point(cam, target, 0.45)
		var nose: = _point(cam, user, 0.5) + Vector2(uh2 * 0.3, 0)
		var du: = maxf(2.0, roundf(uh2 / 32.0))
		for i in 18:
			var q: = clampf(age / 0.6 - float(i) * 0.03, 0.0, 1.0)
			if q <= 0.0:
				continue
			var wob: = sin(q * 7.0 + float(i)) * uh2 * 0.08 - sin(q * PI) * uh2 * 0.3
			var pt: = from.lerp(nose, q) + Vector2(0, wob)
			draw_rect(Rect2(pt.round(), Vector2.ONE * du * 2.0), Color("a67a44") if i % 2 == 1 else Color("7ecb5a"), true)
	elif not scent and age < 0.35 and is_instance_valid(user) and user.alive() and not user.recalling:
		var uh: = _height(cam, user)
		var size: = uh * 60.0 / 96.0
		var at: = _point(cam, user, 85.0 / 96.0) + Vector2(uh * 28.0 / 96.0, 0)
		draw_texture_rect_region(LENS, Rect2((at - Vector2.ONE * size * 0.5).round(), Vector2.ONE * size), Rect2(0, 0, 24, 24), Color(1, 1, 1, clampf((0.35 - age) / 0.1, 0, 1)))
	var h: = _height(cam, target)
	var at: = _point(cam, target, 51.0 / 110.0)
	var scale: = h / 110.0
	if age < 0.8:
		var p: = clampf(age / 0.5, 0, 1)
		_corners(at, (50 - floorf(p * 7) * 2) * scale, h, Color("a7ded6"))
		var yy: = at.y + (-48 + floorf(p * 20) * 4) * scale
		draw_rect(Rect2(Vector2(at.x - 46 * scale, yy).round(), Vector2(92 * scale, maxf(2, 2 * scale))), Color("f1e7b5"))
		for i in 8:
			draw_rect(Rect2(Vector2(at.x + (-44 + i * 12) * scale, yy - (4 + (i % 3) * 2) * scale).round(), Vector2(maxf(2, 4 * scale), maxf(2, 2 * scale))), Color("86b4ab") if i % 2 else Color("c6e6cd"))
	if landed and target.combat.foresight and age >= 0.5:
		_corners(at, 40 * scale, h, Color("e7dfaa"))
