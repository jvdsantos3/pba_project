extends Control

var target: Node3D
var age: = 0.0
var ending: = -1.0
var flash_t: = 0.0
var landed: = true
var anchor: = Vector2.ZERO
var height: = 24.0

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("disable_fx")

func flash() -> void :
	flash_t = 0.5

func _process(delta: float) -> void :
	var battle: = get_node_or_null("/root/Battle")
	var dt: float = delta * (battle.fight_speed() if battle != null else 1.0)
	age += dt
	flash_t = maxf(0.0, flash_t - dt)
	var active: bool = battle != null and battle.in_battle and is_instance_valid(target) and target.alive() and not target.recalling
	active = active and target.combat.disable_t > 0.0 and target.combat.disable_fx == self
	if not active and ending < 0.0:
		ending = 0.0
	if ending >= 0.0:
		ending += dt
		if ending >= 0.55:
			queue_free()
	queue_redraw()

func _px(cam: Camera3D, body: Node3D, up: float) -> Vector2:
	return cam.unproject_position(body.sprite.global_position + Vector3.UP * body.look_height() * up)

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	if is_instance_valid(target) and target.sprite != null:
		if cam.is_position_behind(target.global_position):
			return
		height = maxf(_px(cam, target, 0).distance_to(_px(cam, target, 1)), 24.0)
		anchor = _px(cam, target, 1) + Vector2(0, - height * 0.3)
	var s: = height / 84.0
	if ending >= 0.0:
		_dust(anchor, s, ending / 0.55, Color("bcb0d0"))
		return
	var pulse: = sin((0.5 - flash_t) / 0.5 * PI) if flash_t > 0 else 0.0
	_glow(anchor, (55 + 10 * pulse) * s, Color(0.56, 0.34, 0.86, 0.06 + pulse * 0.08))
	_pin(anchor, s, 0.72)
	_pin(anchor, s, -0.72)
	_glow(anchor, (17 + 10 * pulse) * s, Color(1, 0.88, 0.67, 0.12 + pulse * 0.2))
	draw_circle(anchor, maxf(2, 5 * s), Color("47364f") if age > 0.16 else Color("fff1c8"))
	if pulse > 0:
		for sign in [-1, 1]:
			draw_line(anchor + Vector2(-24, -27 * sign) * s, anchor + Vector2(24, 27 * sign) * s, Color(1, 0.9, 0.75, pulse), maxf(2, 2 * s), true)
		_dust(anchor, s, (0.5 - flash_t) / 0.5, Color("ffd8ae"))
	if age < 0.32:
		_dust(anchor, s, age / 0.32, Color("e3c9ff"))

func _pin(p: Vector2, s: float, angle: float) -> void :
	var shape: = PackedVector2Array([Vector2(0, -42), Vector2(11, -26), Vector2(7, 28), Vector2(0, 42), Vector2(-7, 28), Vector2(-11, -26)])
	var pts: = PackedVector2Array()
	for v in shape:
		pts.append(p + v.rotated(angle) * s)
	draw_colored_polygon(pts, Color("53456e"))
	for j in 6:
		draw_colored_polygon(PackedVector2Array([p, pts[j], pts[(j + 1) % 6]]), [Color("e7d6ff"), Color("a48dd3"), Color("53456e"), Color("373043"), Color("827198"), Color("d0b8ee")][j])
	pts.append(pts[0])
	draw_polyline(pts, Color("e4ceff"), maxf(1.3, 1.5 * s), true)
	for j in 4:
		var ink: = PackedVector2Array()
		for v in [Vector2(-4, -20 + j * 12), Vector2(3, -16 + j * 12), Vector2(-2, -11 + j * 12)]:
			ink.append(p + v.rotated(angle) * s)
		draw_polyline(ink, Color("4b356a"), maxf(1.3, 2 * s), true)

func _glow(p: Vector2, r: float, col: Color) -> void :
	for j in range(5, 0, -1):
		var c: = col
		c.a *= (1 - j / 6.0) * 0.4
		draw_circle(p, r * j / 5.0, c)

func _dust(p: Vector2, s: float, q: float, col: Color) -> void :
	for j in 14:
		var a: = j * 2.399
		var r: = 12 + q * (18 + j * 2)
		var c: = col
		c.a = clampf(1 - q, 0, 1)
		var pos: = p + Vector2(cos(a) * r, sin(a) * r * 0.7 + q * q * 16) * s
		draw_set_transform(pos, a + q * 2, Vector2.ONE)
		draw_rect(Rect2( - Vector2.ONE * maxf(1, 2 * s), Vector2.ONE * maxf(2, (3 if j % 3 else 5) * s)), c)
		draw_set_transform(Vector2.ZERO)
