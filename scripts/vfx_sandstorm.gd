extends Control





var arena: = Rect2()
var ground_y: = 0.0
var life: = 10.0
var _age: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("sandstorm_fx")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _age > life + 1.0 or (b != null and not b.in_battle):
		queue_free()
		return
	queue_redraw()


static func _h(a: float, b: float) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


func _on() -> float:
	return smoothstep(0.0, 0.6, _age) * (1.0 - smoothstep(life - 0.8, life, _age))


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	var on: = _on()
	if cam == null or on <= 0.01:
		return
	var vs: = get_viewport_rect().size
	var k: = vs.x / 900.0
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.745, 0.55, 0.235, 0.22 * on))

	if arena.size.x > 0.0:
		for i in 12:
			var gx: = arena.position.x + fposmod(_h(i, 1.0) * arena.size.x + _age * 4.0 * (0.7 + _h(i, 2.0) * 0.6), arena.size.x)
			var gz: = arena.position.y + _h(i, 3.0) * arena.size.y
			var w: = Vector3(gx, ground_y + 0.05, gz)
			if cam.is_position_behind(w):
				continue
			var p: = cam.unproject_position(w)
			var mpx: = absf(p.y - cam.unproject_position(w + Vector3.UP).y)
			_ellipse(p, mpx * (0.6 + _h(i, 4.0) * 0.4), mpx * 0.2, Color(0.79, 0.64, 0.42, 0.35 * on))

	for i in 70:
		var y: = 50.0 * k + _h(i, 5.0) * (vs.y - 60.0 * k)
		var sp: = 900.0 * k * (0.7 + _h(i, 6.0) * 0.6)
		var x: = fposmod(_h(i, 7.0) * vs.x * 1.4 + _age * sp, vs.x * 1.4) - vs.x * 0.2
		var len: = 60.0 * k * (0.6 + _h(i, 8.0))
		var col: = Color("e2c088") if i % 3 != 0 else Color("c79a55")
		col.a = 0.8 * on * (0.4 + 0.6 * _h(i, 9.0))
		draw_line(Vector2(x, y), Vector2(x - len, y - len * 0.08), col, maxf(1.0, (1.0 + _h(i, 10.0) * 2.0) * k), true)

	for i in 90:
		var y: = 60.0 * k + _h(i, 11.0) * (vs.y - 70.0 * k) + sin(_age * 6.0 + i) * 4.0 * k
		var sp: = 700.0 * k * (0.8 + _h(i, 12.0) * 0.5)
		var x: = fposmod(_h(i, 13.0) * vs.x * 1.3 + _age * sp, vs.x * 1.3) - vs.x * 0.15
		var g: = maxf(2.0, 3.0 * k)
		var gc: = Color("d9b57a") if i % 2 == 0 else Color("a07840")
		gc.a = 0.9 * on
		draw_rect(Rect2(x, y, g, g), gc, true)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void :
	var pts: = PackedVector2Array()
	for i in 24:
		var a: = TAU * float(i) / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
