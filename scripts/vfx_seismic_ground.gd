extends Control

const ROCKS: = preload("res://assets/vfx/pmd/rock_pieces.png")
var anchor: = Vector3.ZERO
var body_h: = 1.0
var age: = 0.0

var scorch: = false

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("style_a_seismic_ground")

func _process(delta: float) -> void :
	age += delta
	queue_redraw()
	if age >= (3.7 if scorch else 3.0):
		queue_free()

func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)

func _rand(n: int) -> float:
	return fposmod(sin(float(n) * 127.1 + 311.7) * 43758.5453, 1.0)

func _ellipse(p: Vector2, rx: float, ry: float, col: Color, width: = -1.0) -> void :
	var pts: = PackedVector2Array()
	for i in 49:
		var a: = TAU * i / 48.0
		pts.append(p + Vector2(cos(a) * rx, sin(a) * ry))
	if width < 0.0:
		draw_colored_polygon(pts, col)
	else:
		draw_polyline(pts, col, width, true)

func _crack(p: Vector2, length: float, ang: float, n: int, seed: int, alpha: float, width: float, glow: = 0.0) -> PackedVector2Array:
	var pts: = PackedVector2Array([p])
	for i in range(1, n + 1):
		var d: = length * i / n
		var j: = (_rand(seed + i * 7) - 0.5) * length * 0.28
		pts.append(p + Vector2(cos(ang) * d - sin(ang) * j, (sin(ang) * d + cos(ang) * j) * 0.3))
	draw_polyline(pts, Color("#8a6a3a") * Color(1, 1, 1, alpha), width + 1.5, true)
	draw_polyline(pts, Color("#1a1008").lerp(Color("ffd83a"), glow) * Color(1, 1, 1, alpha), width, true)
	return pts

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var p: = cam.unproject_position(anchor)
	var h: = absf(cam.unproject_position(anchor + Vector3.UP * body_h).y - p.y)
	var fade: = 1.0 - clampf((age - (2.2 if scorch else 1.8)) / (1.4 if scorch else 1.2), 0.0, 1.0)
	var glow: = (1.0 - clampf(age / 0.7, 0.0, 1.0)) if scorch else 0.0
	var k: = _ease(age / 0.2)
	_ellipse(p, h * 0.62 * k, h * 0.19 * k, Color("#8a6a3a") * Color(1, 1, 1, fade))
	_ellipse(p + Vector2(0, 1), h * 0.46 * k, h * 0.13 * k, Color("#2a1c10") * Color(1, 1, 1, fade))
	_ellipse(p + Vector2(0, 3), h * 0.3 * k, h * 0.07 * k, Color("#4a3520") * Color(1, 1, 1, fade))
	if scorch:
		_ellipse(p + Vector2(0, 1), h * 0.38 * k, h * 0.1 * k, Color(1.0, 0.78, 0.24, 0.55 * glow * fade))
		_ellipse(p + Vector2(0, 1), h * 1.25, h * 0.34, Color(0.04, 0.03, 0.02, 0.55 * fade * minf(1.0, age / 0.25)))
	for i in 9:
		var ang: = - PI + (i + 0.5) * TAU / 9.0 + (_rand(i + 3) - 0.5) * 0.3
		var length: = h * (0.9 + 0.8 * _rand(i + 9)) * k
		var pts: = _crack(p, length, ang, 5, i * 13, fade, maxf(1.5, h / 26.0), glow)
		if i % 2 == 0:
			_crack(pts[3], length * 0.35, ang + 0.8 * (1 if i % 4 else -1), 3, i * 5 + 2, fade, maxf(1.0, h / 36.0), glow)
	for i in 8:
		var ax: = (_rand(i + 1) - 0.5) * 2.0 * h * 1.1
		var v: = (3.2 + _rand(i + 5) * 2.6) * h
		var at: = p + Vector2(ax * _ease(age * 2.2), - v * age + 3.5 * h * age * age)
		if at.y > p.y + 4 or age > 0.9:
			continue
		var sz: = h * (0.11 + 0.1 * _rand(i + 2))
		var a: = 1.0 - clampf((age - 0.55) / 0.35, 0.0, 1.0)
		draw_set_transform(at, age * (_rand(i + 8) * 10 - 5), Vector2.ONE)
		draw_rect(Rect2( - sz * 0.5 - 1, - sz * 0.35 - 1, sz + 2, sz * 0.7 + 2), Color("#4a3520") * Color(1, 1, 1, a))
		draw_rect(Rect2( - sz * 0.5, - sz * 0.35, sz, sz * 0.7), Color("#8a6a3a" if i % 2 else "#7a5a30") * Color(1, 1, 1, a))
		draw_rect(Rect2( - sz * 0.5, - sz * 0.35, sz, sz * 0.18), Color("#a8844c") * Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO)
	for i in 5:
		var d: = age - i * 0.035
		var f: = int(d * 20)
		if d > 0.0 and f < 15:
			var sz: = h * 0.55
			var at: = p + Vector2((i - 2) * h * 0.38, - h * (0.15 + 0.12 * (i % 2)))
			draw_texture_rect_region(ROCKS, Rect2(at - Vector2.ONE * sz * 0.5, Vector2.ONE * sz), Rect2(f * 16, 0, 16, 16))
	if age < 0.7:
		var r: = age / 0.7
		var rad: = h * (0.3 + 1.5 * _ease(r))
		_ellipse(p, rad, rad * 0.28, Color(0.847, 0.8, 0.671, 0.55 * (1 - r)), maxf(2, h / 12 * (1 - r)))
		for i in 7:
			draw_circle(p + Vector2((i - 3) * h * 0.28 * _ease(r + 0.2), - h * 0.1 * sin(PI * r) * (1 + i % 2)), h * (0.1 + 0.1 * r), Color(0.847, 0.8, 0.671, 0.6 * (1 - r)))
