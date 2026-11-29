extends Control















const TEX: = preload("res://assets/vfx/pmd/aqua_tail_wave.png")
const FRAME: = 48
const FRAMES: = 7
const FPS: = 22.0
const PREP_SHARE: = 0.4
const WAVE_AFTER: = 0.03
const SPLASH_LIFE: = 0.95

var combat: RefCounted = null
var body: Node3D = null
var body_h: = 1.0
var _post: = -1.0
var _travel_t: = 0.0
var _wave_r: = 0.0
var _wave_on: = false
var _prep_gen: = -1
var _started: = false
var _idle: = 0.0
var _leap_seen: = false
var _takeoff: = Vector3.ZERO
var _takeoff_t: = -1.0
var _land: = Vector3.ZERO
var _land_t: = -1.0


func _ready() -> void :
	_prep_gen = int(combat.prepare_gen) if combat != null else -1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("style_a_aqua_wave")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	if not is_instance_valid(combat) or not is_instance_valid(body):
		queue_free()
		return
	if _post >= 0.0:
		_post += delta
	if _takeoff_t >= 0.0:
		_takeoff_t += delta
	if _land_t >= 0.0:
		_land_t += delta
	if _leap_seen and _land_t < 0.0 and _post >= 0.0 and not combat.is_leaping():
		_land = body.global_position
		_land_t = 0.0
	if _post < 0.0:
		if combat.prepare_t > 0.0 and String(combat.prepare_id) == "aqua_tail":
			var e: = 1.0 - float(combat.prepare_t) / maxf(float(combat.prepare_total), 0.001)
			_wave_r = PREP_SHARE * clampf((e - 0.3) / 0.7, 0.0, 1.0)
			_wave_on = e >= 0.3
		elif combat.is_leaping():
			_started = true
			if not _leap_seen:
				_leap_seen = true
				_takeoff = body.global_position
				_takeoff_t = 0.0
			_travel_t += delta
			_wave_r = PREP_SHARE + (1.0 - PREP_SHARE) * clampf(float(combat.get("_leap_u")), 0.0, 1.0)
			_wave_on = true
			if bool(combat.get("_leap_hit")):
				_post = 0.0
		elif combat.has_method("water_leap_busy") and combat.water_leap_busy():
			_started = true
			_wave_on = true
		elif float(combat.dash_t) > 0.0:
			_started = true
			_travel_t += delta
			var total: = maxf(float(combat.dash_total), 0.001)
			_wave_r = PREP_SHARE + (1.0 - PREP_SHARE) * clampf(1.0 - float(combat.dash_t) / total, 0.0, 1.0)
			_wave_on = true
			if bool(combat.get("_dash_hit")):
				_post = 0.0
		else:
			if _started:
				queue_free()
				return
			if combat.prepare_gen != _prep_gen:
				queue_free()
				return

			_idle += delta
			if _idle > 2.0:
				queue_free()
				return
	queue_redraw()
	var t0: float = _takeoff_t if _takeoff_t >= 0.0 else -1.0
	var t1: float = _land_t if _land_t >= 0.0 else -1.0
	var splashes_done: = (t0 < 0.0 or t0 > SPLASH_LIFE) and (t1 < 0.0 or t1 > SPLASH_LIFE)
	if _post > WAVE_AFTER and splashes_done:
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var origin: = _origin()
	var hpx: = absf(cam.unproject_position(origin - Vector3(0, body_h * 0.5, 0)).y
		- cam.unproject_position(origin + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return
	if _post < WAVE_AFTER and _wave_on:
		_wave(cam, origin, hpx)
	if _travel_t > 0.0 and _post < 0.0 and combat.surface() != Water.Surface.GROUND:
		_wake(cam, origin, hpx)
	if _takeoff_t >= 0.0:
		_wsplash(cam, _takeoff, hpx, _takeoff_t, 1.0)
	if _land_t >= 0.0:
		_wsplash(cam, _land, hpx, _land_t, 1.3)



func _origin() -> Vector3:
	var s = body.get("sprite")
	return s.global_position if s is Node3D else body.global_position



func _wave(cam: Camera3D, origin: Vector3, hpx: float) -> void :
	var at: = origin + Vector3(0, body_h * 0.6, 0)
	var p: = cam.unproject_position(at)
	var s: = wave_size_px(hpx, _wave_r)
	var f: = int(_wave_r * 0.2 * FPS) % FRAMES
	draw_texture_rect_region(TEX, Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), 
		Rect2(f * FRAME, 0, FRAME, FRAME), Color(1, 1, 1, 0.95))




func _wake(cam: Camera3D, origin: Vector3, hpx: float) -> void :
	var dir: Vector3 = body.facing
	if dir.length_squared() > 0.0001:
		dir = Vector3(dir.x, 0.0, dir.z).normalized()
	draw_wake(self, cam, origin, dir, hpx, _travel_t, body_h)


static func draw_wake(cv: CanvasItem, cam: Camera3D, origin: Vector3, dir: Vector3, hpx: float, 
		travel_s: float, body_h: float) -> void :
	for i in 4:
		var q: = wake_phase(travel_s, i)
		var at: = origin - dir * (body_h * (0.3 + 0.18 * float(i))) + Vector3(0, 0.02, 0)
		var c: = cam.unproject_position(at)
		var pts: = PackedVector2Array()
		var rad: = wake_px(hpx, q)
		var rx: = rad.x
		var ry: = rad.y
		for k in 33:
			var ang: = TAU * float(k) / 32.0
			pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
		cv.draw_polyline(pts, Color(1, 1, 1, 0.7 * (1.0 - q)), maxf(1.5, 2.0 * hpx / 76.0), true)





func _wsplash(cam: Camera3D, at: Vector3, hpx: float, age: float, k: float) -> void :
	draw_wsplash(self, cam, at, hpx, age, k)


static func draw_wsplash(cv: CanvasItem, cam: Camera3D, at: Vector3, hpx: float, age: float, k: float) -> void :
	if age > SPLASH_LIFE:
		return
	var p: = cam.unproject_position(at)
	var base: = p + Vector2(0, 2.0 * hpx / 76.0)
	for r in 2:
		var q: = clampf((age - float(r) * 0.11) / 0.7, 0.0, 1.0)
		if q <= 0.0 or q >= 1.0:
			continue
		var pts: = PackedVector2Array()
		var rx: = (0.18 + 0.92 * (1.0 - pow(1.0 - q, 3.0))) * hpx * k
		var ry: = (0.04 + 0.12 * (1.0 - pow(1.0 - q, 3.0))) * hpx * k
		for i in 33:
			var ang: = TAU * float(i) / 32.0
			pts.append(base + Vector2(cos(ang) * rx, sin(ang) * ry))
		cv.draw_polyline(pts, Color(1, 1, 1, 0.9 * (1.0 - q)), maxf(1.5, (3.0 * (1.0 - q) + 1.0) * hpx / 76.0), true)
	if age < 0.32:
		var q: = age / 0.32
		var hg: = 0.6 * hpx * k * sin(PI * minf(1.0, q * 1.1))
		var col: = Color(0.92, 0.97, 1.0, 0.85 * (1.0 - q * 0.8))
		cv.draw_colored_polygon(PackedVector2Array([
			base + Vector2(-9.0 * hpx / 76.0 * k, 0), 
			base + Vector2(-5.0 * hpx / 76.0 * k, - hg), 
			base + Vector2(5.0 * hpx / 76.0 * k, - hg), 
			base + Vector2(9.0 * hpx / 76.0 * k, 0)]), col)
		for i in 9:
			var an: = - PI / 2.0 + (float(i) - 4.0) * 0.32
			var v: = (0.92 + 0.53 * _rand(float(i) + 3.0)) * hpx * k * q
			var sz: = maxf(2.0, 4.0 * hpx / 76.0)
			cv.draw_rect(Rect2(base + droplet_offset(an, v, q, k, hg, hpx), 
				Vector2(sz * 0.8, sz * 0.8)), Color(0.92, 0.97, 1.0, 1.0 - q * 0.7))



static func _rand(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)




static func wave_size_px(hpx: float, r: float) -> float:
	return (0.8 + 0.5 * r) * hpx




static func wake_phase(travel_s: float, i: int) -> float:
	return fmod(travel_s * 4.0 + float(i) * 0.25, 1.0)



static func wake_px(hpx: float, q: float) -> Vector2:
	return Vector2((0.1 + 0.3 * q) * hpx, (0.03 + 0.06 * q) * hpx)





static func droplet_offset(an: float, v: float, q: float, k: float, hg: float, hpx: float) -> Vector2:
	return Vector2(cos(an) * v, - sin( - an) * v * 0.9 + (120.0 / 76.0) * hpx * q * q * k - hg * 0.2)
