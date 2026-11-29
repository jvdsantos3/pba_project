extends Control





var arena: = Rect2()
var ground_y: = 0.0
var life: = 10.0
var _age: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("hail_fx")


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _age > life + 1.6 or (b != null and not b.in_battle):
		queue_free()
		return
	queue_redraw()


static func _h(a: float, b: float) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


func _on() -> float:
	return smoothstep(0.0, 0.6, _age) * (1.0 - smoothstep(life - 0.8, life, _age))


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or arena.size.x <= 0.0:
		return
	var on: = _on()
	var vs: = get_viewport_rect().size

	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.157, 0.188, 0.274, 0.28 * on))

	for i in 14:
		var cx: = fposmod(float(i) * 97.0 / 760.0 * vs.x + _age * 14.0 * vs.x / 760.0, vs.x + 200.0) - 100.0
		var cy: = (20.0 + _h(i, 3.0) * 50.0) * vs.y / 400.0
		var rx: = (80.0 + _h(i, 4.0) * 60.0) * vs.x / 760.0
		_ellipse(Vector2(cx, cy), rx, 26.0 * vs.y / 400.0, Color(0.275, 0.306, 0.392, 0.55 * on))

	var frost: = smoothstep(0.0, 6.0, _age) * (1.0 - smoothstep(life, life + 1.5, _age))
	if frost > 0.0:
		for i in 220:
			var w: = Vector3(arena.position.x + _h(i, 1.0) * arena.size.x, ground_y + 0.02, arena.position.y + _h(i, 2.0) * arena.size.y)
			if cam.is_position_behind(w):
				continue
			var p: = cam.unproject_position(w)
			draw_circle(p, 2.0 + _h(i, 6.0) * 2.0, Color(0.92, 0.97, 1.0, 0.5 * frost * _h(i, 5.0)))
	if on <= 0.01:
		return

	var hpx: = 0.0
	for i in 90:
		var per: = 0.55 + _h(i, 1.0) * 0.35
		var ph: = _h(i, 2.0) * per
		var cyc: = floorf((_age + ph) / per)
		var q: = fposmod(_age + ph, per) / per
		var born: = cyc * per - ph
		if born < 0.0 or born > life - 0.3:
			continue
		var gx: = arena.position.x + _h(i, cyc + 7.0) * arena.size.x
		var gz: = arena.position.y + _h(i, cyc + 11.0) * arena.size.y
		var ground: = Vector3(gx, ground_y, gz)
		if cam.is_position_behind(ground):
			continue
		var gp: = cam.unproject_position(ground)
		if hpx <= 0.0:
			hpx = absf(gp.y - cam.unproject_position(ground + Vector3.UP).y)
		var r: = maxf(2.0, (0.03 + _h(i, 3.0) * 0.025) * hpx)
		if q < 0.78:
			var u: = q / 0.78
			var drift: = (1.0 - u) * 1.6
			var sky: = cam.unproject_position(Vector3(gx - drift, ground_y + (1.0 - u) * 4.2, gz))
			_ellipse(gp, r * 1.2, r * 0.45, Color(0, 0, 0, 0.18 * u))
			var back: = cam.unproject_position(Vector3(gx - drift - 0.35, ground_y + (1.0 - u) * 4.2 + 0.5, gz))
			draw_line(back, sky, Color(0.86, 0.94, 1.0, 0.5 * on), maxf(1.0, r * 0.4), true)
			_stone(sky, r, on)
		else:
			var u2: = (q - 0.78) / 0.22
			_stone(gp + Vector2(0, - sin(u2 * PI) * r * 3.0), r * (1.0 - u2 * 0.6), (1.0 - u2) * on)
			for s in 2:
				var dx: = (1.0 if s == 1 else -1.0) * u2 * r * 4.0
				draw_circle(gp + Vector2(dx, - sin(u2 * PI) * r * 2.5), maxf(1.0, r * 0.35), Color(0.9, 0.97, 1.0, (1.0 - u2) * on))


func _stone(p: Vector2, r: float, a: float) -> void :
	draw_circle(p, r + 1.5, Color(0.31, 0.51, 0.71, 0.9 * a))
	draw_circle(p, r, Color(0.88, 0.96, 1.0, a))
	draw_circle(p - Vector2(r, r) * 0.35, maxf(1.0, r * 0.35), Color(1, 1, 1, a))


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void :
	var pts: = PackedVector2Array()
	for i in 24:
		var a: = TAU * float(i) / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
