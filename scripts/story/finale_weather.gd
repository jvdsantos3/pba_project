extends Control


var terrain: Node3D
var bird: Node3D
var casting: = false
var progress: = 1.0
var time: = 0.0
var warnings: Array[Dictionary] = []
var _cam: Camera3D
var _cloud: GradientTexture2D

func _ready() -> void :
	var gradient: = Gradient.new()
	gradient.colors = PackedColorArray([Color(0.045, 0.065, 0.11, 0.74), Color(0.055, 0.075, 0.12, 0.42), Color(0.055, 0.075, 0.12, 0)])
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_cloud = GradientTexture2D.new()
	_cloud.gradient = gradient
	_cloud.width = 128
	_cloud.height = 128
	_cloud.fill = GradientTexture2D.FILL_RADIAL
	_cloud.fill_from = Vector2(0.5, 0.5)
	_cloud.fill_to = Vector2(1.0, 0.5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void :
	time += delta
	for w in warnings:
		w.age += delta
	warnings = warnings.filter( func(w): return w.age < 1.5)
	queue_redraw()

func _p(x: float, z: float, y: = 0.12) -> Vector2:
	var o: Vector3 = terrain.origin if is_instance_valid(terrain) else Vector3.ZERO
	return _cam.unproject_position(Vector3(x + o.x, y + o.y, z + o.z))

func _random(n: float) -> float:
	return fposmod(sin(n * 127.1 + 311.7) * 43758.5453, 1.0)

func _passed(x: float, z: float) -> float:
	return clampf((x - (13.0 - 26.0 * progress)) / 2.2 - absf(z) / 14.0, 0, 1)

func _line(points: PackedVector2Array, color: Color, width: = 1.0) -> void :
	if points.size() > 1:
		draw_polyline(points, color, maxf(1.0, width), true)

func _bolt(a: Vector2, b: Vector2, seed_value: float, width: = 2.0) -> void :
	var points: = PackedVector2Array([a])
	for j in range(1, 9):
		points.append(a.lerp(b, j / 9.0) + Vector2((_random(seed_value + j) - 0.5) * 25.0 * _scale(), 0))
	points.append(b)
	_line(points, Color("ffc94088"), width * _scale() + 4)
	_line(points, Color("ffe675"), width * _scale())
	_line(points, Color("fff9d8"), 1)

func _scale() -> float:
	return _p(1, 0).distance_to(_p(0, 0)) / 19.0

func _patch(x: float, z: float, radius: float, color: Color, edge: = false) -> void :
	var points: = PackedVector2Array()
	for j in 33:
		var angle: = j / 32.0 * TAU
		points.append(_p(x + cos(angle) * radius, z + sin(angle) * radius))
	if edge:
		_line(points, color, 1.5 * _scale())
	else:
		draw_colored_polygon(points, color)

func _draw() -> void :
	_cam = get_viewport().get_camera_3d()
	if _cam == null or not is_instance_valid(terrain) or terrain.kind == "":
		return
	var s: = _scale()
	match terrain.kind:
		"ice":
			for x in range(-11, 11):
				for z in range(-7, 7):
					var age: = _passed(x, z)
					if age <= 0:
						continue

					if _random(x * 27 + z) > 0.46:
						_line([_p(x, z + 0.1), _p(x + 0.4, z + 0.45), _p(x + 0.2, z + 0.9)], Color(0.82, 0.98, 1, age * 0.54), s)
						_line([_p(x + 0.4, z + 0.45), _p(x + 0.85, z + 0.35)], Color(0.82, 0.98, 1, age * 0.35), s)
			for j in 17:
				var x: = _random(j + 80) * 22 - 11
				var z: = _random(j + 90) * 14 - 7
				if _passed(x, z) <= 0:
					continue
				var p: = _p(x, z)
				var h: = (9 + _random(j) * 10) * s
				draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 0) * s, p + Vector2(0, - h), p + Vector2(5, -2) * s]), Color("bdf6ff99"))
				_line([p + Vector2(0, - h), p + Vector2(0, -2) * s], Color("edffff"), s)
		"thunder":
			_storm(s)
		"fire":
			for j in 46:
				var x: = 11 - j * 0.49
				var z: = sin((x + 11) / 22 * PI) * 1.8
				if _passed(x, z) > 0:
					_patch(x, z, 0.6, Color("170c0866"))
					if j % 2 == 0:
						_flame(_p(x, z), (12 + sin(time * 12 + j) * 6) * s, j, s)
			for zone in terrain.zones:
				var p: Vector3 = zone.center
				if _passed(p.x, p.z) <= 0:
					continue
				_patch(p.x, p.z, 1.9, Color("170e0bbb") if zone.active else Color("ffc65a33"))
				_patch(p.x, p.z, 1.9, Color("ff9d4bbb"), true)
				if zone.active or terrain.cinematic or zone.age < 1.2:
					for j in 42:
						var angle: = _random(j + p.x * 20) * TAU
						var radius: = sqrt(_random(j + p.z * 51)) * 1.2
						var at: = _p(p.x + cos(angle) * radius, p.z + sin(angle) * radius)
						_flame(at, (10 + 14 * pow(sin(time * 11 + j), 2)) * s, j, s)
	if casting and is_instance_valid(bird):
		_cast(s)

func _flame(p: Vector2, h: float, j: float, s: float) -> void :
	var sway: = sin(time * 9 + j) * 4 * s
	var w: = maxf(4 * s, h * 0.2)
	draw_colored_polygon(PackedVector2Array([p + Vector2( - w, 0), p + Vector2( - w * 0.55, - h * 0.5), p + Vector2(sway, - h), p + Vector2(w, -3 * s)]), Color("ef4e20cc"))
	draw_colored_polygon(PackedVector2Array([p + Vector2( - w * 0.5, 0), p + Vector2(sway * 0.4, - h * 0.75), p + Vector2(w * 0.6, -2 * s)]), Color("ffc45ae6"))
	_line([p, p + Vector2(s, - h * 0.25)], Color("fff5c3"), 1.3 * s)
	var rise: = fposmod(time * 20 + j * 7, 38) * s
	draw_rect(Rect2(p + Vector2(sin(j) * rise * 0.2, - rise), Vector2.ONE * maxf(1, 2 * s)), Color("ffbb61aa"))

func _storm(s: float) -> void :

	var strength: = clampf(progress * 1.5, 0, 1)
	for j in 16:
		var x: = fposmod(j * 1.7 + time * 0.1, 30) - 15
		var p: = _p(x, - terrain.half.y, 7.5 + _random(j + 900))
		var extent: = Vector2(150, 100) * s
		draw_texture_rect(_cloud, Rect2(p - extent * 0.5, extent), false, Color(1, 1, 1, strength))
	var hx: float = terrain.half.x + 1.5
	var hz: float = terrain.half.y + 1.5
	var left: = _p( - hx, 0).x
	var right: = _p(hx, 0).x
	var top: = _p(0, - hz, 7).y
	var bottom: = _p(0, hz).y
	for j in 95:
		var x: = lerpf(left, right, fposmod(_random(j + 1200) - time * 0.17, 1))
		var y: = lerpf(top, bottom, fposmod(_random(j + 1300) + time * 0.6, 1))
		_line([Vector2(x, y), Vector2(x - 6 * s, y + 15 * s)], Color(0.67, 0.79, 0.88, 0.17 * strength), 1)

	for j in 3:
		var cycle: = fposmod(time - 0.65 + j * 0.41, 1.25)
		if cycle < 0.27:
			var seed_value: = floorf((time - 0.65 + j * 0.41) / 1.25)
			var x: float = (_random(seed_value * 7 + j + 1500) * 2 - 1) * (terrain.half.x - 0.5)
			var z: float = (_random(seed_value + j + 1700) * 2 - 1) * (terrain.half.y - 0.5)
			var at: = _p(x, z)
			_bolt(_p(x + 1, z, 8), at, seed_value + j * 47, 3)
			_bolt(_p(x + 1, z, 8), _p(x - 1.5, z), seed_value + 22, 1)
	for w in warnings:
		var at: Vector3 = w.at
		if w.age < 1.2:
			_patch(at.x, at.z, 1.6, Color("ed50352a"))
			_patch(at.x, at.z, 1.6, Color("ff735f"), true)
			_patch(at.x, at.z, 1.6 * w.age / 1.2, Color("ed664044"))
		else:
			_bolt(_p(at.x + 0.8, at.z, 14), _p(at.x, at.z), floorf(time * 20), 4)

func _cast(s: float) -> void :
	var pos: = bird.global_position
	var mouth: = _cam.unproject_position(bird.sprite.global_position + bird.sprite.global_basis.y.normalized() * bird.look_height() * 0.45 - _cam.global_basis.x * 0.3)
	var impact: = _p(pos.x - 1.1 + sin(time * 8) * 0.6, pos.z + sin(time * 6) * 1.5)
	var pulse: = 0.72 + 0.28 * sin(time * 28)
	if terrain.kind == "ice":
		for j in 18:
			var u: = j / 18.0
			if fposmod(time * 3.4 - u, 1) > 0.68:
				continue
			var a: = mouth.lerp(impact, u) + Vector2(sin(u * 9 - time * 22) * 7 * u * s, 0)
			var b: = mouth.lerp(impact, u + 0.045) + Vector2(sin((u + 0.045) * 9 - time * 22) * 7 * u * s, 0)
			_line([a, b], Color("60d5ff88"), (4 + u * 6) * pulse * s)
			_line([a, b], Color("e0fcff"), 1.3 * s)
		for j in 24:
			var u: = fposmod(time * 2.1 + j / 24.0, 1)
			var at: = mouth.lerp(impact, u) + Vector2(sin(j * 9 + time * 13) * u * 15 * s, 0)
			var r: = (1 + u * 3) * s
			draw_colored_polygon(PackedVector2Array([at + Vector2( - r, 0), at + Vector2(0, -2 * r), at + Vector2(r, 0), at + Vector2(0, r)]), Color("9aeaffbb"))
	elif terrain.kind == "fire":

		for j in range(47, -1, -1):
			var u: = fposmod(time * 2 + j / 48.0, 1)
			var phase: = j * 2.4 + time * 17
			var at: = mouth.lerp(impact, u) + Vector2(sin(phase) * u * (8 + u * 9) * s, 0)
			var r: = (3 + u * 17) * pulse * s
			draw_set_transform(at, sin(phase) * 0.6)
			draw_colored_polygon(PackedVector2Array([Vector2( - r * 0.7, r * 0.5), Vector2( - r, - r * 0.2), Vector2(sin(phase) * r * 0.5, - r * 2), Vector2(r * 0.8, - r * 0.4), Vector2(r * 0.6, r * 0.5)]), Color("e94822cc") if u > 0.65 else Color("ff9525ee"))
			draw_colored_polygon(PackedVector2Array([Vector2( - r * 0.4, r * 0.3), Vector2(0, - r * 1.2), Vector2(r * 0.5, r * 0.3)]), Color("fff8d4") if u < 0.3 else Color("ffd268ee"))
			draw_set_transform(Vector2.ZERO)
		_flame(impact, 45 * s, 0, s)
	else:
		_bolt(impact + Vector2(25, -150) * s, impact, floorf(time * 12), 5)
		_bolt(impact + Vector2(25, -150) * s, impact + Vector2(-45, 3) * s, floorf(time * 12) + 22, 2)
