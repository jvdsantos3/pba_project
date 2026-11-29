extends Control






const PmdFx: = preload("res://scripts/vfx_pmd.gd")
const ERUP: = preload("res://assets/vfx/pmd/earth_power_eruption.png")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const CHARGE: = 0.4

var user: Node3D
var anchor: = Vector3.ZERO
var body_h: = 1.0
var windup: = 0.3
var _age: = 0.0
var _hit: = -1.0
var _entry: Dictionary


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_fissure")
	_entry = PmdFx.entry("earth_power_eruption")


func strike(_foes: Array) -> void :
	if _hit < 0.0:
		_hit = 0.0


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_age += d
	if _hit >= 0.0:
		_hit += d
		if _hit > 3.0:
			queue_free()
			return
	elif _age > windup + 1.5 or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or cam.is_position_behind(anchor):
		return
	var feet: = cam.unproject_position(anchor)
	var hpx: = maxf(absf(cam.unproject_position(anchor + Vector3.UP * body_h).y - feet.y) * ART_BOOST, ART_MIN_PX)
	var from3: Vector3 = user.global_position
	var from: = cam.unproject_position(from3)
	var struck: = _hit >= 0.0
	var hit: = maxf(_hit, 0.0)
	var fade: = 1.0 - clampf((hit - 1.5) / 1.2, 0.0, 1.0) if struck else 1.0
	var g: = clampf(_age / (windup * CHARGE), 0.0, 1.0)
	if not struck and _age < windup * CHARGE + 0.05:
		for i in 10:
			var q: = fposmod(_age * 3.0 + i * 0.1, 1.0)
			draw_circle(from + Vector2((_rnd(i) - 0.5) * hpx * 0.6, - q * hpx * 0.5), maxf(1.5, hpx * 0.035), 
				Color(Color("ffe27a") if i % 2 == 0 else Color("d8b060"), 0.8 * g * (1.0 - q)))
		_ring(from, hpx * (0.2 + 0.3 * g), 0.5 * g, Color("ffe27a"), hpx / 20.0)
	var race: = clampf((_age - windup * CHARGE) / maxf(windup * (1.0 - CHARGE), 0.01), 0.0, 1.0) if not struck else 1.0
	if race > 0.0 and fade > 0.0:
		_crack_line(from, feet + Vector2(0, 3), hpx, race, fade, 1.0 - clampf(hit / 1.8, 0.0, 1.0) * 0.6)
	if not struck:
		return
	var k: = _ease(hit / 0.16)
	_ellipse(feet + Vector2(0, 3), hpx * 1.05, hpx * 0.3, Color(0.078, 0.063, 0.039, 0.55 * k * fade))
	for i in 7:
		var ang: = float(i) / 7.0 * TAU + _rnd(i) * 0.4
		var l: = hpx * (0.7 + 0.7 * _rnd(i + 3.0)) * k
		_crack(feet + Vector2(0, 3), l, ang, 5, i * 9, fade, maxf(1.5, hpx / 24.0), 1.0 - clampf(hit / 1.2, 0.0, 1.0))
	if hit < 0.7:
		var al: = 1.0 - hit / 0.7
		var w: = hpx * (1.0 - hit / 0.9)
		var top: = feet.y - hpx * 2.4
		var col_top: = Color(1.0, 0.863, 0.392, 0.0)
		var col_mid: = Color(1.0, 0.902, 0.51, 0.5 * al)
		var col_bot: = Color(1.0, 1.0, 0.9, 0.9 * al)
		draw_polygon(PackedVector2Array([Vector2(feet.x - w * 0.5, top), Vector2(feet.x + w * 0.5, top), 
			Vector2(feet.x + w * 0.5, feet.y - hpx * 1.2), Vector2(feet.x - w * 0.5, feet.y - hpx * 1.2)]), 
			PackedColorArray([col_top, col_top, col_mid, col_mid]))
		draw_polygon(PackedVector2Array([Vector2(feet.x - w * 0.5, feet.y - hpx * 1.2), Vector2(feet.x + w * 0.5, feet.y - hpx * 1.2), 
			Vector2(feet.x + w * 0.5, feet.y), Vector2(feet.x - w * 0.5, feet.y)]), 
			PackedColorArray([col_mid, col_mid, col_bot, col_bot]))
	if not _entry.is_empty():
		for i in 5:
			var e: = hit - i * 0.045
			if e < 0.0:
				continue
			var f: = int(e * float(_entry.fps))
			if hit < 0.62:
				f = f % int(_entry.frames)
			if f >= int(_entry.frames):
				continue
			var sz: = hpx * (1.7 + 0.5 * (1.0 if i == 2 else 0.0))
			var at: = feet + Vector2((i - 2) * hpx * 0.3, - hpx * 0.35)
			draw_texture_rect_region(ERUP, Rect2(at - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), Rect2(Vector2(f * 40, 0), Vector2(40, 40)), Color(1, 1, 1, 0.95))
	var t2: = hit
	if t2 < 0.95:
		for i in 14:
			var an: = - PI * 0.5 + (_rnd(i + 2.0) - 0.5) * 2.2
			var v: = (4.2 * 0.6 + _rnd(i + 3.0) * 4.2 * 0.7) * hpx
			var p: = feet + Vector2(cos(an) * v * t2 * 1.2, sin(an) * v * t2 + 4.2 * hpx * t2 * t2)
			var sz: = maxf(2.0, hpx * (0.07 + 0.08 * _rnd(i + 1.0)))
			var a: = 1.0 - t2 / 0.95
			draw_rect(Rect2(p - Vector2(sz, sz) * 0.55, Vector2(sz, sz) * 1.1), Color("3a2a18", a))
			draw_rect(Rect2(p - Vector2(sz, sz) * 0.45, Vector2(sz, sz) * 0.9), Color("7a5a36", a))


func _crack_line(from: Vector2, to: Vector2, h: float, race: float, fade: float, glow: float) -> void :
	var n: = 18
	var pts: = PackedVector2Array()
	for i in n + 1:
		var q: = float(i) / n
		var jit: = (_rnd(i * 7.0 + 3.0) - 0.5) * h * 0.22 * sin(PI * q)
		pts.append(from.lerp(to, q) + Vector2(0, jit * 0.6))
	var head: = int(n * race)
	if head < 1:
		return
	var run: = PackedVector2Array()
	for i in head + 1:
		run.append(pts[i])
	draw_polyline(run, Color(1.0, 0.55, 0.12, 0.35 * fade), h * 0.22 * (0.7 + 0.3 * glow), true)
	draw_polyline(run, Color(1.0, 0.604, 0.157, fade), h * 0.1 * (0.7 + 0.3 * glow), true)
	draw_polyline(run, Color(1.0, 0.949, 0.627, fade), h * 0.045 * (0.7 + 0.3 * glow), true)
	for i in range(0, head, 2):
		var q: = fposmod(_age * 2.0 + i * 0.13, 1.0)
		draw_circle(pts[i] + Vector2(0, - h * 0.04 - q * h * 0.3), maxf(1.0, h * 0.03), Color(1.0, 0.886, 0.478, 0.8 * fade * (1.0 - q)))


func _crack(p: Vector2, length: float, ang: float, n: int, seed: int, alpha: float, width: float, glow: float) -> void :
	var pts: = PackedVector2Array([p])
	for i in range(1, n + 1):
		var d: = length * i / n
		var j: = (_rnd(seed + i * 7.0) - 0.5) * length * 0.28
		pts.append(p + Vector2(cos(ang) * d - sin(ang) * j, (sin(ang) * d + cos(ang) * j) * 0.3))
	if glow > 0.0:
		draw_polyline(pts, Color(1.0, 0.667, 0.078, 0.7 * glow * alpha), width * 2.6, true)
	draw_polyline(pts, Color("8a6a3a", alpha), width + 1.5, true)
	draw_polyline(pts, Color("120c06", alpha), width, true)
	if glow > 0.0:
		draw_polyline(pts, Color(1.0, 0.94, 0.55, glow * alpha), maxf(1.0, width * 0.45), true)


func _ring(c: Vector2, r: float, a: float, col: Color, w: float) -> void :
	var pts: = PackedVector2Array()
	for i in 33:
		var an: = TAU * i / 32.0
		pts.append(c + Vector2(cos(an) * r, sin(an) * r * 0.3))
	draw_polyline(pts, Color(col, a), maxf(1.0, w), true)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void :
	var pts: = PackedVector2Array()
	for i in 33:
		var an: = TAU * i / 32.0
		pts.append(c + Vector2(cos(an) * rx, sin(an) * ry))
	draw_colored_polygon(pts, col)
