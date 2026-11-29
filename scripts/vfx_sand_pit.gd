extends Control







const PmdFx: = preload("res://scripts/vfx_pmd.gd")
const SAND: = preload("res://assets/vfx/pmd/sand_tomb_sand.png")
const SAND_W: = preload("res://assets/vfx/pmd/sand_tomb_sand_white.png")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const RACE: = 0.32
const OPEN: = 0.32

var user: Node3D
var anchor: = Vector3.ZERO
var body_h: = 1.0
var dur: = 4.0
var tick: = 0.5
var radius: = 2.2
var _age: = 0.0
var _foe: Node3D = null
var state: Dictionary = {}
var _closing: = false


func _ready() -> void :
	_age = RACE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_sand_pit")
	if is_instance_valid(user):
		_foe = user.opponent


func _exit_tree() -> void :
	if is_instance_valid(_foe):
		_foe.sink = 0.0


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)


func _growth() -> float:
	return _ease((_age - RACE) / OPEN) * (1.0 - _ease((_age - dur) / OPEN))


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if not _closing and bool(state.get("released", false)) and _age < dur:
		_closing = true
		dur = _age
	if is_instance_valid(_foe):
		var d: Vector3 = _foe.global_position - anchor
		d.y = 0.0
		_foe.sink = 0.3 * _growth() if d.length() <= radius else 0.0
	if _age > dur + OPEN + 0.5 or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(anchor):
		return
	var c: = cam.unproject_position(anchor) + Vector2(0, 3)
	var hpx: = maxf(absf(cam.unproject_position(anchor + Vector3.UP * body_h).y - (c.y - 3.0)) * ART_BOOST, ART_MIN_PX)
	if _age < RACE and is_instance_valid(user):
		var from: = cam.unproject_position(user.global_position)
		var head: = clampf(_age / RACE, 0.0, 1.0)
		for i in 14:
			var q: = head - i * 0.04
			if q < 0.0:
				continue
			var p: = from.lerp(c, q) + Vector2(hpx * 0.25, sin(i * 2.0 + _age * 30.0) * hpx * 0.03)
			draw_circle(p, maxf(1.5, hpx * (0.07 - i * 0.003)), Color(Color("d8b060") if i % 2 == 1 else Color("f0dca0"), 0.8 * (1.0 - i / 14.0)))
	var g: = _growth()
	if g > 0.0:
		_ellipse(c, hpx * (0.5 + 0.35 * g), hpx * 0.17 * (1.0 + 0.5 * g), Color("8a6a3a", g))
		_ellipse(c, hpx * 0.42 * g, hpx * 0.13 * g, Color("4a3216", g))
		_ellipse(c, hpx * 0.28 * g, hpx * 0.085 * g, Color("1e140a", g))
		for k in 4:
			var r: = hpx * (0.3 + 0.14 * k)
			var spin: = _age * 8.0 * (1.0 if k % 2 == 1 else -1.0) + k
			var pts: = PackedVector2Array()
			for i in 13:
				var a: = spin + 1.7 * i / 12.0
				pts.append(c + Vector2(cos(a) * r, sin(a) * r * 0.32))
			draw_polyline(pts, Color(Color("d8b060") if k % 2 == 1 else Color("f0dca0"), g), maxf(1.5, hpx / 26.0), true)
		for i in 30:
			var q: = fposmod(_age * 1.6 * (0.6 + _rnd(i)) + _rnd(i + 3.0), 1.0)
			var an: = _rnd(i + 7.0) * TAU + q * 3.0
			var rr: = hpx * (0.85 - 0.6 * q)
			draw_circle(c + Vector2(cos(an) * rr, sin(an) * rr * 0.32 - hpx * 0.15 * (1.0 - q)), maxf(1.5, hpx * 0.045), 
				Color(Color("d8b060") if i % 2 == 0 else Color("f0dca0"), g * (1.0 - q * 0.3)))

	var fc: = cam.unproject_position(anchor + Vector3.UP * body_h * 0.4)
	var n: = int(dur / tick)
	for k in n:
		var e: = _age - RACE - tick * k
		if e < 0.0 or e >= 0.4:
			continue
		var tex: Texture2D = SAND_W if k % 2 == 1 else SAND
		var f: = int(e * 12.0)
		if f < 5:
			draw_texture_rect_region(tex, Rect2(fc + Vector2(0, hpx * 0.1) - Vector2.ONE * hpx * 0.75, Vector2.ONE * hpx * 1.5), 
				Rect2(Vector2(f * 32, 0), Vector2(32, 32)), Color(1, 1, 1, 0.9))


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void :
	if rx < 0.5 or ry < 0.5:
		return
	var pts: = PackedVector2Array()
	for i in 33:
		var a: = TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
