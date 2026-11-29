extends Control





const LiveWire: = preload("res://scripts/vfx_live_wire.gd")
const YEL: = LiveWire.YEL
const YEL2: = LiveWire.YEL2
const WHT: = LiveWire.WHT
const REROLL: = 0.04
const STROKE_H: = 35.0

var center: = Vector3.ZERO
var arena: = Vector2(15.0, 10.0)
var active: = false
var _reveal: = 0.0
var _reveal_rate: = 1.0
var _fade: = 1.0
var _fade_rate: = 0.0
var _t: = 0.0
var _touches: Array = []
var _arcs: Array = []
var _arc_t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func setup(c: Vector3, size: Vector2) -> void :
	center = c
	arena = size


func ignite(secs: = 1.0) -> void :
	active = true
	_reveal = 0.0
	_reveal_rate = 1.0 / maxf(secs, 0.01)
	_fade = 1.0
	_fade_rate = 0.0
	_t = 0.0
	_touches.clear()


func extinguish(secs: = 0.8) -> void :
	active = true
	_fade_rate = 1.0 / maxf(secs, 0.01)


func reset() -> void :
	active = false
	_reveal = 0.0
	_fade = 1.0
	_fade_rate = 0.0
	_touches.clear()
	queue_redraw()



func touch(at: Vector3) -> void :
	if not active:
		return
	_touches.append({"p": at, "t": 0.0})



func show_arcs(from: Array, to: Array, secs: = 0.95) -> void :
	_arcs.clear()
	for i in mini(from.size(), to.size()):
		_arcs.append({"a": from[i], "b": to[i], "k": i})
	_arc_t = secs


func _process(delta: float) -> void :
	if not active and _arc_t <= 0.0:
		return
	_t += delta
	if _arc_t > 0.0:
		_arc_t = maxf(0.0, _arc_t - delta)
		if _arc_t <= 0.0:
			_arcs.clear()
	if active:
		_reveal = minf(1.0, _reveal + delta * _reveal_rate)
	if _fade_rate > 0.0:
		_fade = maxf(0.0, _fade - delta * _fade_rate)
		if _fade <= 0.0:
			active = false
	for i in range(_touches.size() - 1, -1, -1):
		_touches[i].t += delta
		if _touches[i].t > 0.36:
			_touches.remove_at(i)
	queue_redraw()


func _pt(u: float) -> Vector3:
	var hx: = arena.x * 0.5
	var hz: = arena.y * 0.5
	var pts: = [Vector3( - hx, 0.0, - hz), Vector3(hx, 0.0, - hz), 
		Vector3(hx, 0.0, hz), Vector3( - hx, 0.0, hz)]
	var per: = 2.0 * (arena.x + arena.y)
	u = fposmod(u, per)
	var walked: = 0.0
	for i in 4:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % 4]
		var leg: = (b - a).length()
		if u <= walked + leg:
			return center + a.lerp(b, (u - walked) / leg) + Vector3.UP * 0.5
		walked += leg
	return center + (pts[0] as Vector3) + Vector3.UP * 0.5


func _screen(p: Vector3) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(p)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	if _arc_t > 0.0:
		var aa: = clampf(_arc_t / 0.28, 0.0, 1.0)
		for arc in _arcs:
			var pts: = PackedVector2Array()
			var n: = 10
			var a3: Vector3 = arc["a"]
			var b3: Vector3 = arc["b"]
			for i in n + 1:
				pts.append(_screen(a3.lerp(b3, float(i) / n)))
			_wire(pts, aa, false, 4.0)
	if not active or _fade <= 0.001:
		return
	var per: = 2.0 * (arena.x + arena.y)
	var start: = arena.x * 0.5
	var span: = _reveal * per * 0.5
	var pulse: = pow(0.5 + 0.5 * cos(TAU * _t / 2.0), 6.0)
	var a: = _fade * (0.8 + 0.2 * pulse)
	if span > 0.05:
		for sign in [-1.0, 1.0]:
			var pts: = PackedVector2Array()
			var n: = maxi(2, int(span / 0.18))
			for i in n + 1:
				pts.append(_screen(_pt(start + sign * span * float(i) / n)))
			_wire(pts, a)
			if _reveal < 1.0:
				_head(pts[pts.size() - 1], a)
	if _reveal >= 1.0 and pulse > 0.25:
		_crackle(per, start, a * pulse)
	for h in _touches:
		_touch_flash(h.p, 1.0 - h.t / 0.36)



func _wire(pts: PackedVector2Array, a: float, forks: = true, amp: = 1.5) -> void :
	if pts.size() < 2:
		return
	var ph: = floorf(_t / REROLL)
	var first: = PackedVector2Array()
	for k in 3:
		var j: = _jitter(pts, ph * 5.0 + k * 101.0, amp + k * 0.7)
		if k == 0:
			first = j
		_stroke(j, a * (0.55 if k > 0 else 1.0), 0.55 if k > 0 else 1.0)
	if forks:
		_forks(first, ph * 4.0, a, 4)


func _jitter(pts: PackedVector2Array, seed: float, amp: float) -> PackedVector2Array:
	var out: = PackedVector2Array()
	for i in pts.size():
		var p: = pts[i]
		var n: = Vector2.ZERO
		if i == 0:
			n = (pts[1] - p).normalized().orthogonal()
		elif i == pts.size() - 1:
			n = (p - pts[i - 1]).normalized().orthogonal()
		else:
			n = (pts[i + 1] - pts[i - 1]).normalized().orthogonal()

		var edge: = 0.0 if i == 0 or i == pts.size() - 1 else 1.0
		out.append(p + n * (LiveWire._rnd(seed + i * 7.0) - 0.5) * 2.0 * amp * edge)
	return out


func _stroke(pts: PackedVector2Array, a: = 1.0, w: = 1.0) -> void :
	if pts.size() < 2 or a <= 0.01:
		return
	draw_polyline(pts, Color(YEL, a * 0.5), maxf(5.0, STROKE_H * 0.1 * w), true)
	draw_polyline(pts, Color(YEL2, a), maxf(2.5, STROKE_H * 0.045 * w), true)
	draw_polyline(pts, Color(WHT, a), maxf(1.0, STROKE_H * 0.018 * w), true)


func _forks(pts: PackedVector2Array, seed: float, a: float, n: int) -> void :
	if pts.size() < 3:
		return
	for k in n:
		var i: = 1 + int(LiveWire._rnd(seed + k * 9.0) * (pts.size() - 2))
		var p: = pts[i]
		var q: = pts[mini(i + 1, pts.size() - 1)]
		var ang: = (q - p).angle() + (1.0 if LiveWire._rnd(seed + k * 5.0 + 1.0) < 0.5 else -1.0)\
		* (0.6 + LiveWire._rnd(seed + k * 3.0) * 0.5)
		var l: = STROKE_H * (0.16 + LiveWire._rnd(seed + k * 7.0) * 0.16)
		var m: = p + Vector2(cos(ang), sin(ang)) * l * 0.55
		var e: = p + Vector2(cos(ang + 0.35), sin(ang + 0.35)) * l
		_stroke(PackedVector2Array([p, m, e]), a * 0.9, 0.5)


func _head(p: Vector2, a: float) -> void :
	draw_circle(p, 18.0, Color(YEL, 0.16 * a))
	draw_circle(p, 11.0, Color(YEL2, 0.55 * a))
	draw_circle(p, 4.5, Color(WHT, a))
	for k in 5:
		var ang: = LiveWire._rnd(_t * 30.0 + k * 13.0) * TAU
		var l: = 16.0 + LiveWire._rnd(_t * 11.0 + k) * 18.0
		var q: = p + Vector2(cos(ang), sin(ang)) * l
		_stroke(PackedVector2Array([p, p.lerp(q, 0.5), q]), a * 0.8, 0.5)


func _crackle(per: float, start: float, a: float) -> void :
	var ph: = floorf(_t / REROLL)
	for k in 4:
		var u: = start + LiveWire._rnd(ph * 3.0 + k * 17.0) * per
		var p: = _screen(_pt(u))
		var ang: = LiveWire._rnd(ph * 5.0 + k) * TAU
		var q: = p + Vector2(cos(ang), sin(ang)) * (10.0 + LiveWire._rnd(ph + k) * 16.0)
		_stroke(PackedVector2Array([p, p.lerp(q, 0.5) + Vector2(0, -6), q]), a * 0.7, 0.5)


func _touch_flash(at: Vector3, a: float) -> void :
	var p: = _screen(at + Vector3.UP * 0.5)
	for k in 6:
		var ang: = LiveWire._rnd(k * 31.0 + _t * 20.0) * TAU
		var q: = p + Vector2(cos(ang), sin(ang)) * (16.0 + LiveWire._rnd(k + 2.0) * 26.0)
		_stroke(PackedVector2Array([p, p.lerp(q, 0.5) + Vector2(0, -8), q]), a, 0.7)
	draw_circle(p, 20.0, Color(YEL2, 0.25 * a))
