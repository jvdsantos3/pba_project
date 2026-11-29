extends Control






const PmdFx: = preload("res://scripts/vfx_pmd.gd")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const SHATTER_AFTER: = 0.65
const SHATTER_LIFE: = 0.7

var user: Node3D
var cfg: = {}
var windup: = 0.3
var _t: = 0.0
var _hit: Texture2D
var _pieces: Texture2D


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_icicle")
	_hit = load("res://assets/vfx/pmd/ice_shard_hit.png")
	_pieces = load("res://assets/vfx/pmd/ice_shard_pieces.png")


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _count() -> int:
	return int(cfg.get("count", 3))


func _launch(k: int) -> float:
	return windup + k * float(cfg.get("interval", 0.16))


func _land(k: int) -> float:
	return _launch(k) + float(cfg.get("flight", 0.11))


func _process(delta: float) -> void :
	if not is_instance_valid(user):
		queue_free()
		return
	_t += delta * user.combat.battle_speed()
	var shatter_end: = _land(0) + SHATTER_AFTER + SHATTER_LIFE
	if _t > shatter_end + 0.1:
		queue_free()
		return

	if user.combat.prepare_t <= 0.0 and _t < windup * 0.8:
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	var foe = user.opponent
	if cam == null or user.sprite == null or not is_instance_valid(foe):
		return
	var feet: Vector3 = user.sprite.global_position
	var h: = maxf(absf(cam.unproject_position(feet + Vector3.UP * user.look_height()).y - cam.unproject_position(feet).y) * ART_BOOST, ART_MIN_PX)
	var fwd: Vector3 = user.aim_dir()
	var mouth: = cam.unproject_position(feet + fwd * user.look_height() * 0.5 + Vector3.UP * user.look_height() * 0.5)
	var fxc: = cam.unproject_position(foe.global_position + Vector3.UP * foe.look_height() * 0.5)
	var dv: = fxc - mouth
	var ux: = dv.normalized() if dv.length() > 1.0 else Vector2.RIGHT
	var nx: = Vector2( - ux.y, ux.x)
	var ang: = ux.angle()
	var length: = h * 0.95
	var width: = h * 0.22
	var shattered: = _t >= _land(0) + SHATTER_AFTER
	if not shattered:
		for k in _count():
			var off: = (k - (_count() - 1) * 0.5) * h * 0.2
			var start: = mouth - ux * h * 0.1 + nx * off * 1.6 + Vector2(0, - h * 0.25 - (h * 0.1 if k == 1 else 0.0))
			var lodged: = fxc - ux * length * 0.78 + nx * off * 0.6 + Vector2(0, off * 0.15)
			var t0: = _launch(k)
			if _t < t0:
				var g: = clampf((_t - (t0 - 0.3)) / 0.3, 0.0, 1.0)
				if g > 0.0:
					_spike(start, length * g, width * g, ang, 1.0, g)
					_star(start, h * 0.1 * g, g)
			else:
				var q: = clampf((_t - t0) / float(cfg.get("flight", 0.11)), 0.0, 1.0)
				var p: = start.lerp(lodged, q)
				if q < 1.0:
					for i in range(1, 4):
						draw_circle(p - ux * h * 0.12 * i, maxf(1.5, h * 0.04), Color(0.875, 0.965, 1.0, 0.5 - i * 0.12))
				_spike(p, length, width, ang, 1.0, 0.7 if q < 1.0 else 0.0)
	else:
		var e: = _t - (_land(0) + SHATTER_AFTER)
		if e < SHATTER_LIFE:
			_sheet_hit(fxc, h * 1.9, int(e * 34.0))
			for i in 12:
				var an: = - PI * 0.5 + (_rnd(i + 2.0) - 0.5) * 3.2
				var v: = (1.4 + _rnd(i + 8.0) * 2.0) * h
				_piece(fxc + Vector2(cos(an) * v * e, sin(an) * v * e + 3.5 * h * e * e), h * 0.24, (i * 2) % 15, e * 9.0, 1.0 - e / 0.7)
			for i in 8:
				_star(fxc + Vector2((_rnd(i) - 0.5) * h * 1.3, (_rnd(i + 9.0) - 0.5) * h * 1.3), h * 0.1, 1.0 - e / 0.7)



func _spike(p: Vector2, l: float, w: float, ang: float, a: float, glow: float) -> void :
	if l < 1.0:
		return
	var b: = w * 0.5
	var rot: = func(x: float, y: float) -> Vector2: return p + Vector2(x, y).rotated(ang)
	if glow > 0.0:
		draw_colored_polygon(PackedVector2Array([rot.call( - b * 1.5, 0), rot.call(l * 0.3, - b * 1.9), rot.call(l * 1.12, 0), rot.call(l * 0.3, b * 1.9)]), 
			Color(0.627, 0.902, 1.0, glow * 0.35))
	var body: = PackedVector2Array([rot.call(0, - b), rot.call(l * 0.7, - b * 0.7), rot.call(l, 0), rot.call(l * 0.7, b * 0.7), rot.call(0, b)])
	draw_colored_polygon(body, Color("2f78b8", a))
	draw_colored_polygon(PackedVector2Array([rot.call(0, - b * 0.85), rot.call(l * 0.7, - b * 0.6), rot.call(l, 0), rot.call(0, 0)]), Color("8fd8ff", a))
	draw_colored_polygon(PackedVector2Array([rot.call(l * 0.08, - b * 0.5), rot.call(l * 0.62, - b * 0.45), rot.call(l * 0.94, - b * 0.02), rot.call(l * 0.1, - b * 0.1)]), Color("e6fbff", a))
	var edge: = PackedVector2Array(body)
	edge.append(body[0])
	draw_polyline(edge, Color("1c4f80", a), maxf(1.0, w * 0.07), true)


func _star(c: Vector2, r: float, a: float) -> void :
	if r < 0.5:
		return
	var pts: = PackedVector2Array()
	for i in 8:
		var an: = i * PI / 4.0
		pts.append(c + Vector2(cos(an), sin(an)) * (r * 0.28 if i % 2 == 1 else r))
	draw_colored_polygon(pts, Color(1, 1, 1, a))


func _sheet_hit(c: Vector2, size: float, frame: int) -> void :
	var e: Dictionary = PmdFx.entry("ice_shard_hit")
	if e.is_empty() or frame < 0 or frame >= int(e.frames):
		return
	var fs: = Vector2(float(e.frame[0]), float(e.frame[1]))
	draw_texture_rect_region(_hit, Rect2(c - Vector2(size, size) * 0.5, Vector2(size, size)), Rect2(Vector2(frame * fs.x, 0), fs), Color(1, 1, 1, 1))


func _piece(c: Vector2, size: float, frame: int, rot: float, a: float) -> void :
	draw_set_transform(c, rot, Vector2.ONE)
	draw_texture_rect_region(_pieces, Rect2(Vector2( - size, - size) * 0.5, Vector2(size, size)), Rect2(Vector2(frame * 16, 0), Vector2(16, 16)), Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
