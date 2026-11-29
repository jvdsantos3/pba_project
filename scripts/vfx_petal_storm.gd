extends Control







const PmdFx: = preload("res://scripts/vfx_pmd.gd")
const FLOWERS: = preload("res://assets/vfx/pmd/petal_dance_front.png")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const OUT: = 0.32

var user: Node3D
var radius: = 8.0
var dur: = 1.8
var _age: = 0.0
var _entry: Dictionary


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_petal_storm")
	_entry = PmdFx.entry("petal_dance_front")


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void :
	if not is_instance_valid(user):
		queue_free()
		return
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _age > dur + OUT:
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or user.sprite == null:
		return
	var c: Vector3 = user.sprite.global_position
	var h: float = user.look_height()
	var hpx: = maxf(absf(cam.unproject_position(c + Vector3.UP * h).y - cam.unproject_position(c).y) * ART_BOOST, ART_MIN_PX)
	var a: = clampf(_age / 0.24, 0.0, 1.0) if _age < dur else 1.0 - clampf((_age - dur) / OUT, 0.0, 1.0)
	if a <= 0.0:
		return
	_ring(cam, c, hpx, a)
	var fl: = _age
	for i in 96:
		var hh: = fposmod(fl * 0.35 + i * 0.0179 + 1.0, 1.0)
		var ang: = fl * 5.5 + i * 2.399
		var rr: = radius * (0.12 + 0.88 * sqrt(_rnd(i + 3.0))) * (0.72 + 0.28 * sin(fl * 1.2 + i))
		var w: = c + Vector3(cos(ang) * rr, hh * h * 2.0 * (rr / radius), sin(ang) * rr)
		if cam.is_position_behind(w):
			continue
		_petal(cam.unproject_position(w), hpx * 0.14 * (0.6 + 0.6 * _rnd(i + 7.0)), ang * 1.3, 
			a * (0.55 + 0.45 * rr / radius), Color("ff9ac8") if i % 3 != 0 else Color("ffd0e6"))
	if not _entry.is_empty():
		var fs: = Vector2(float(_entry.frame[0]), float(_entry.frame[1]))
		for k in 5:
			var f: = int(fl * float(_entry.fps) + k * 10.0) % int(_entry.frames)
			var w2: = c + Vector3((_rnd(k + 11.0) - 0.5) * radius * 1.1, h * 0.6, (_rnd(k + 21.0) - 0.5) * radius * 1.1)
			if cam.is_position_behind(w2):
				continue
			var sz: = hpx * 0.75
			draw_texture_rect_region(FLOWERS, Rect2(cam.unproject_position(w2) - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), 
				Rect2(Vector2(f * fs.x, 0), fs), Color(1, 1, 1, 0.45 * a))
	var foe = user.opponent
	if is_instance_valid(foe) and foe.alive() and _age < dur:
		var d: Vector3 = foe.global_position - c
		d.y = 0.0
		if d.length() <= radius:
			var fc: = cam.unproject_position(foe.global_position + Vector3.UP * foe.look_height() * 0.5)
			var fh: = maxf(absf(cam.unproject_position(foe.global_position + Vector3.UP * foe.look_height()).y - cam.unproject_position(foe.global_position).y) * ART_BOOST, ART_MIN_PX)
			for i in 10:
				var an: = fl * 20.0 * 0.001 * 50.0 + i * 0.8
				_petal(fc + Vector2(cos(an) * fh * 0.42, sin(an) * fh * 0.34), fh * 0.13, an, minf(1.0, a + 0.2), Color.WHITE)



func _ring(cam: Camera3D, c: Vector3, hpx: float, a: float) -> void :
	var pts: = PackedVector2Array()
	for i in 65:
		var an: = TAU * i / 64.0
		var w: = c + Vector3(cos(an), 0.0, sin(an)) * radius
		if cam.is_position_behind(w):
			return
		pts.append(cam.unproject_position(w))
	draw_colored_polygon(pts, Color(1.0, 0.604, 0.784, 0.12 * a))
	for i in range(0, 64, 2):
		draw_line(pts[i], pts[i + 1], Color(1.0, 0.686, 0.831, 0.75 * a), maxf(2.0, hpx * 0.05))


func _petal(p: Vector2, sz: float, rot: float, a: float, col: Color) -> void :
	_ell(p, sz * 0.62, sz * 0.34, rot, Color("8a2a5a", a))
	_ell(p, sz * 0.5, sz * 0.25, rot, Color(col, a))
	_ell(p + Vector2( - sz * 0.1, - sz * 0.06).rotated(rot), sz * 0.26, sz * 0.1, rot, Color("ffe0ee", a))


func _ell(c: Vector2, rx: float, ry: float, rot: float, col: Color) -> void :
	var poly: = PackedVector2Array()
	for i in 10:
		var t: = TAU * i / 10.0
		poly.append(c + Vector2(cos(t) * rx, sin(t) * ry).rotated(rot))
	draw_colored_polygon(poly, col)
