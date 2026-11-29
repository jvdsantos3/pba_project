extends Control








const LOCK_FILL: = 0.32


const LOCK_MAX: = 2.0

const MIN_HPX: = 100.0
const CREAM: = Color(1.0, 0.973, 0.878)

var anchor: = Vector3.ZERO
var body_h: = 1.0
var ground_y: = 0.0
var col_a: = Color.WHITE
var col_b: = Color.WHITE
var k: = 1.0
var steam: = true

var _lock_t: = 0.0
var _locking: = false
var _burst_t: = -1.0
var _frozen_anchor: = Vector3.ZERO


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func lock() -> void :
	_locking = true
	_lock_t = 0.0


func burst(at: Vector3, scale: = 1.0) -> void :
	_locking = false
	k = scale
	_burst_t = 0.0
	anchor = at
	_frozen_anchor = at


func _process(delta: float) -> void :
	if _locking:
		_lock_t += delta
		if _lock_t > LOCK_MAX:
			queue_free()
			return
	if _burst_t >= 0.0:
		_burst_t += delta
		if _burst_t > 1.25:
			queue_free()
			return
	queue_redraw()


func _rnd(i: int) -> float:
	return fposmod(sin(float(i) * 127.1 + 311.7) * 43758.5453, 1.0)


func _ring(c: Vector2, hpx: float, t: float, t0: float, dur: float, r1: float, lw: float, col: Color, yk: = 0.8) -> void :
	var q: = (t - t0) / dur
	if q < 0.0 or q > 1.0:
		return
	var e: = 1.0 - pow(1.0 - q, 3.0)
	var r: = lerpf(0.15, r1, e) * hpx * k
	var line: = PackedVector2Array()
	for i in 49:
		var a: = TAU * float(i) / 48.0
		line.append(c + Vector2(cos(a) * r, sin(a) * r * yk))
	draw_polyline(line, Color(col.r, col.g, col.b, (1.0 - q) * 0.95), maxf(lw * (1.0 - q) * (hpx / 109.0), 1.0) + 1.0, true)


func _glow(c: Vector2, r: float, a: float, tint: = Color.WHITE) -> void :
	for i in 7:
		var f: = 1.0 - float(i) / 7.0
		draw_circle(c, r * f, Color(tint.r, tint.g, tint.b, a * (1.0 - f) * 0.5 + 0.05))
	draw_circle(c, r * 0.35, Color(1, 1, 1, minf(a + 0.2, 1.0)))


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var pos: = anchor
	var c: = cam.unproject_position(pos)
	var hpx: = absf(cam.unproject_position(pos - Vector3(0, body_h * 0.5, 0)).y - cam.unproject_position(pos + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return
	hpx = maxf(hpx, MIN_HPX)
	var floor_c: = cam.unproject_position(Vector3(pos.x, ground_y, pos.z))
	if _locking:
		var p: = clampf(_lock_t / LOCK_FILL, 0.0, 1.0)
		var sh: = (1.0 - 0.4 * p) * 3.0 * p * (hpx / 109.0) * 1.6
		var step: = int(_lock_t * 60.0)
		var j: = Vector2((_rnd(step) - 0.5) * sh * 2.0, (_rnd(step + 9) - 0.5) * sh * 2.0)
		var r: = hpx * (0.2 + 0.35 * p)
		_glow(c + j, r, 0.4 + 0.5 * p)
		for i in 18:
			var age: = _lock_t - float(i) * 0.017
			if age < 0.0 or age > 0.26:
				continue
			var dir: = -1.0 if i % 2 else 1.0
			var v: = (3.0 + 2.0 * _rnd(i)) * hpx
			var col: = CREAM if i % 3 else (col_a if i % 2 else col_b)
			col.a = 1.0 - age / 0.26
			var s: = maxf(3.0 * hpx / 109.0, 2.0)
			draw_rect(Rect2(c + Vector2((_rnd(i + 3) - 0.5) * 8.0 + (_rnd(i + 7) - 0.5) * v * age, dir * v * age * 0.9), Vector2(s, s)), col)
		var pt: = fposmod(_lock_t, 0.16) / 0.16
		var pr: = lerpf(0.25, 0.6, pt) * hpx * (1.0 + p)
		var line: = PackedVector2Array()
		for i in 41:
			var a: = TAU * float(i) / 40.0
			line.append(c + Vector2(cos(a) * pr, sin(a) * pr * 0.8))
		draw_polyline(line, Color(1, 1, 1, 0.8 * (1.0 - pt)), 2.0, true)
	if _burst_t < 0.0:
		return
	var t: = _burst_t
	var t_ms: = t * 1000.0
	if t_ms < 140.0:
		var q: = t_ms / 140.0
		var e: = 1.0 - pow(1.0 - q, 3.0)
		draw_circle(c, lerpf(0.4, 1.1, e) * hpx * k, Color(1, 1, 1, 1.0 - q))

	_ring(floor_c, hpx, t, 0.0, 0.76, 2.1, 12.0, Color(1.0, 0.9, 0.7), 0.28)
	_ring(c, hpx, t, 0.0, 0.62, 2.0, 11.0, Color.WHITE)
	_ring(c, hpx, t, 0.09, 0.62, 2.5, 9.0, col_a)
	_ring(c, hpx, t, 0.17, 0.62, 3.0, 8.0, col_b)
	if t_ms < 300.0:
		var q: = t_ms / 300.0
		var len: = hpx * (0.9 + 0.7 * (1.0 - pow(1.0 - q, 3.0))) * k
		for i in 8:
			var a: = float(i) / 8.0 * TAU + 0.2
			var l: = len * (0.6 if i % 2 else 1.0)
			if l < 4.0 or q > 0.97:
				continue
			var d: = Vector2(cos(a), sin(a))
			var n: = Vector2( - d.y, d.x) * 6.0 * (hpx / 109.0)
			draw_colored_polygon(PackedVector2Array([c - n, c + d * l, c + n]), Color(CREAM.r, CREAM.g, CREAM.b, 1.0 - q))
	if t < 0.52:
		var s: = maxf(3.0 * hpx / 109.0, 2.0)
		for i in int(46.0 * k):
			var a: = _rnd(200 + i) * TAU
			var v: = (2.6 + 2.8 * _rnd(250 + i)) * hpx * 1.7 * k
			var col: Color = [Color.WHITE, col_a, col_b, Color(1.0, 0.85, 0.63)][i % 4]
			col.a = clampf(1.0 - t / 0.52, 0.0, 1.0)
			draw_rect(Rect2(c + Vector2(cos(a) * v * t, sin(a) * v * t + 0.5 * 9.0 * hpx * t * t), Vector2(s, s)), col)
	for i in (14 if steam else 0):
		var d: = clampf((t - 0.12 - float(i) * 0.012) / 0.9, 0.0, 1.0)
		if d <= 0.0:
			continue
		var a: = - PI * (0.05 + 0.9 * _rnd(400 + i))
		var v: = (0.25 + 0.55 * _rnd(420 + i)) * hpx * 1.2 * k
		var e: = 1.0 - pow(1.0 - d, 3.0)
		var pr: = (7.0 + 22.0 * _rnd(440 + i)) * (0.4 + d) * 1.2 * k * (hpx / 109.0)
		draw_circle(c + Vector2(cos(a) * v * e, sin(a) * v * e - d * 0.17 * hpx), maxf(pr, 1.0), Color(0.85, 0.85, 0.85, 0.55 * (1.0 - d) * (1.0 - d)))
