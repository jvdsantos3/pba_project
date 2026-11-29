extends Control







const PmdFx: = preload("res://scripts/vfx_pmd.gd")
const SMASH: = preload("res://assets/vfx/pmd/rock_smash.png")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const N: = 6
const GAP: = 0.06
const FLIGHT: = 0.3

var user: Node3D
var anchor: = Vector3.ZERO
var body_h: = 1.0
var windup: = 0.3
var cfg: = {}
var _age: = 0.0
var _hit: = -1.0
var _sparked: = {}
var _entry: Dictionary


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_boulders")
	_entry = PmdFx.entry("rock_smash")


func strike(_foes: Array) -> void :
	if _hit < 0.0:
		_hit = 0.0


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_age += d
	if _hit >= 0.0:
		_hit += d
		if _hit > FLIGHT + N * GAP + 1.3:
			queue_free()
			return
	elif _age > windup + 1.5 or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


func _aim() -> Vector3:
	var a: = anchor - user.global_position
	a.y = 0.0
	return a.normalized() if a.length_squared() > 0.0001 else Vector3.RIGHT


func _rest(k: int) -> Vector3:
	var aim: = _aim()
	var perp: = aim.rotated(Vector3.UP, PI * 0.5)
	return anchor + aim * (float(k) - (N - 1) * 0.5) * 0.3 * body_h + perp * (float((k % 3) - 1) * 0.07 * body_h)\
	+ aim * (_rnd(k) - 0.5) * 0.08 * body_h


func _radius(k: int) -> float:
	return body_h * (0.2 + 0.12 * _rnd(k + 3.0))


func _draw() -> void :
	if _hit < 0.0:
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or user.sprite == null:
		return
	var feet: = cam.unproject_position(anchor)
	var hpx: = maxf(absf(cam.unproject_position(anchor + Vector3.UP * body_h).y - feet.y) * ART_BOOST, ART_MIN_PX)
	var aim: = _aim()
	var uh: float = user.look_height()
	var start: Vector3 = user.sprite.global_position + aim * uh * 0.5 + Vector3.UP * uh * 0.5
	for k in N:
		var t: = _hit - k * GAP
		if t < 0.0:
			continue
		var rest: = _rest(k)
		var rw: = _radius(k)
		var rest_c: = rest + Vector3.UP * rw * 0.55
		var rpx: = hpx * (0.2 + 0.12 * _rnd(k + 3.0))
		if t < FLIGHT:
			var q: = t / FLIGHT
			for i in range(3, 0, -1):
				var pp: = maxf(0.0, q - i * 0.04)
				_boulder(cam.unproject_position(start.lerp(rest_c, pp) + Vector3.UP * sin(PI * pp) * body_h * 0.9), 
					rpx * (1.0 - i * 0.18), t * 20.0 + k, k, 0.3 - i * 0.07)
			_boulder(cam.unproject_position(start.lerp(rest_c, q) + Vector3.UP * sin(PI * q) * body_h * 0.9), rpx, t * 20.0 + k, k, 1.0)
			continue
		var e: = t - FLIGHT
		if not _sparked.has(k) and k < N - 1:
			_sparked[k] = true
			var vfx: = get_node_or_null("/root/Vfx")
			if vfx != null:
				vfx.style_a_impact(rest + aim * body_h * 0.5, body_h, aim, 0.35, 0, Color(0, 0, 0, 0), false, Color(0, 0, 0, 0))
		var base: = cam.unproject_position(rest)
		if e < 0.52:
			var hop: = absf(sin(e * 12.0)) * hpx * 0.07 * maxf(0.0, 1.0 - e / 0.4)
			var fade: = 1.0 - clampf((e - 0.3) / 0.22, 0.0, 1.0)
			_boulder(cam.unproject_position(rest_c) - Vector2(0, hop), rpx * (1.0 - clampf((e - 0.3) / 0.22, 0.0, 1.0) * 0.3), k * 0.5, k, fade)
		if not _entry.is_empty():
			var f: = int(e * float(_entry.fps))
			if f < int(_entry.frames):
				var sz: = hpx * 1.15
				draw_texture_rect_region(SMASH, Rect2(base + Vector2(0, - hpx * 0.18) - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), 
					Rect2(Vector2(f * 72, 0), Vector2(72, 72)), Color.WHITE)
		if e < 0.4:
			for i in 3:
				var an: = - PI * 0.5 + (_rnd(k * 13.0 + i) - 0.5) * 2.2
				var v: = (2.4 * 0.6 + _rnd(k * 13.0 + i + 1.0) * 2.4 * 0.7) * hpx
				var p: = base + Vector2(0, - hpx * 0.1) + Vector2(cos(an) * v * e * 1.2, sin(an) * v * e + 4.2 * hpx * e * e)
				var sz2: = maxf(2.0, hpx * (0.07 + 0.08 * _rnd(k * 13.0 + i)))
				draw_rect(Rect2(p - Vector2(sz2, sz2) * 0.5, Vector2(sz2, sz2)), Color("8a7a62", 1.0 - e / 0.4))
	var age_first: = _hit - FLIGHT
	if age_first >= 0.0 and age_first < 1.1:
		var q: = age_first / 1.1
		for i in 7:
			draw_circle(feet + Vector2((i - 3) * hpx * 0.2, - hpx * 0.1 - q * hpx * 0.4), hpx * (0.16 + 0.2 * q), Color(0.788, 0.722, 0.565, 0.5 * (1.0 - q)))



func _boulder(p: Vector2, r: float, rot: float, seed: int, a: float) -> void :
	if a <= 0.01 or r < 1.0:
		return
	var n: = 9
	var pts: = PackedVector2Array()
	var outer: = PackedVector2Array()
	for i in n:
		var an: = float(i) / n * TAU
		var rr: = r * (0.82 + 0.3 * _rnd(seed * 3.0 + i))
		var v: = Vector2(cos(an) * rr, sin(an) * rr * 0.92).rotated(rot)
		pts.append(p + v)
		outer.append(p + v * 1.12)
	draw_colored_polygon(outer, Color("2a2218", a))
	draw_colored_polygon(pts, Color("6f6050", a))
	draw_circle(p + Vector2( - r * 0.3, - r * 0.3), r * 0.5, Color("a49478", a * 0.9))
	draw_circle(p + Vector2( - r * 0.42, - r * 0.42), r * 0.22, Color("d8ccb0", a))
	draw_polyline(PackedVector2Array([p + Vector2(r * 0.1, - r * 0.6).rotated(rot), p + Vector2(r * 0.25, - r * 0.1).rotated(rot), 
		p + Vector2( - r * 0.05, r * 0.3).rotated(rot)]), Color("3a2e20", a), maxf(1.0, r * 0.07), true)
