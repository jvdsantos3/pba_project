@tool
extends Node3D






const MAX_LIGHTS: = 16
const RING_COUNT: = 8
const ARC_COUNT: = 6
const RING_RANGE: = 5.5
const ARC_RANGE: = 4.0
const PYLON_RANGE: = 3.0
const WARM: = Color("ffd400")
const RING_BASE: = 2.0
const FLICKER_HZ: = 25.0

var center: = Vector3.ZERO
var arena: = Vector2(15.0, 10.0)
var pylons: Array = []

var ring_on: = false
var pylons_on: = false
var debug_on: = true

var _lights: Array = []
var _ring_d: Array = []
var _reveal: = 0.0
var _reveal_rate: = 1.0
var _fade: = 1.0
var _fade_rate: = 0.0
var _flicker_t: = 0.0
var _jit: Array = []
var _arc_from: Array = []
var _arc_to: Array = []
var _arc_t: = 0.0
var _arc_dur: = 0.7
var _touch_at: = Vector3.ZERO
var _touch_t: = 0.0


func _ready() -> void :
	if Engine.is_editor_hint():
		return


func setup(c: Vector3, size: Vector2, pylon_points: Array = []) -> void :
	center = c
	arena = size
	pylons = pylon_points.duplicate()



func ensure() -> void :
	if not _lights.is_empty():
		return
	_ring_d.clear()
	_jit.clear()
	var per: = 2.0 * (arena.x + arena.y)
	var start: = arena.x * 0.5
	for i in RING_COUNT:
		var u: = start + float(i) * per / RING_COUNT
		var d: = minf(absf(u - start), per - absf(u - start))
		_ring_d.append(d)
		_jit.append(1.0)
	for i in RING_COUNT + ARC_COUNT:
		var l: = OmniLight3D.new()
		l.name = "RingLight%d" % i if i < RING_COUNT else "FxLight%d" % i
		l.light_color = WARM
		l.omni_range = RING_RANGE if i < RING_COUNT else ARC_RANGE
		l.shadow_enabled = false
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		_lights.append(l)
	_place_ring_lights()


func clear() -> void :
	for l in _lights:
		if is_instance_valid(l):
			l.queue_free()
	_lights.clear()
	_ring_d.clear()
	_jit.clear()
	ring_on = false
	pylons_on = false
	_reveal = 0.0
	_fade = 1.0
	_fade_rate = 0.0
	_arc_t = 0.0
	_touch_t = 0.0



func stop() -> void :
	clear()


func light_count() -> int:
	return _lights.size()


func ring_light_count() -> int:
	var n: = 0
	for l in _lights:
		if String(l.name).begins_with("RingLight"):
			n += 1
	return n


func ignite(secs: = 1.0) -> void :
	ensure()
	ring_on = true
	_reveal = 0.0
	_reveal_rate = 1.0 / maxf(secs, 0.01)
	_fade = 1.0
	_fade_rate = 0.0


func pylon_flare() -> void :
	ensure()
	pylons_on = true
	for i in mini(4, pylons.size()):
		var l: OmniLight3D = _lights[RING_COUNT + i]
		l.omni_range = PYLON_RANGE
		l.position = _local(pylons[i])


func show_arcs(from: Array, to: Array, secs: = 0.7) -> void :
	ensure()
	_arc_from = from.duplicate()
	_arc_to = to.duplicate()
	_arc_t = secs
	_arc_dur = maxf(secs, 0.01)


func extinguish(secs: = 0.8) -> void :
	_fade_rate = 1.0 / maxf(secs, 0.01)


func touch(at: Vector3) -> void :
	ensure()
	_touch_at = at
	_touch_t = 0.3


func set_enabled(on: bool) -> void :
	debug_on = on
	if not on:
		for l in _lights:
			l.light_energy = 0.0
			l.visible = false


func _process(delta: float) -> void :
	if _lights.is_empty():
		return
	_flicker_t += delta
	if _flicker_t >= 1.0 / FLICKER_HZ:
		_flicker_t = 0.0
		for i in _jit.size():
			_jit[i] = randf_range(0.78, 1.22)
	if ring_on and _reveal < 1.0:
		_reveal = minf(1.0, _reveal + delta * _reveal_rate)
	if _fade_rate > 0.0:
		_fade = maxf(0.0, _fade - delta * _fade_rate)
		if _fade <= 0.0:
			ring_on = false
			pylons_on = false
	if _arc_t > 0.0:
		_arc_t = maxf(0.0, _arc_t - delta)
	if _touch_t > 0.0:
		_touch_t = maxf(0.0, _touch_t - delta)
	_apply()


func _apply() -> void :
	if not debug_on:
		return
	var per: = 2.0 * (arena.x + arena.y)
	var half: = per * 0.5
	for i in RING_COUNT:
		var l: OmniLight3D = _lights[i]
		var on: bool = ring_on and _fade > 0.0 and _ring_d[i] <= _reveal * half + 0.01
		if on:
			var head: = _reveal * half
			var boost: = 1.0
			if _reveal < 1.0 and absf(head - _ring_d[i]) < 1.8:
				boost = 1.55
			l.light_energy = RING_BASE * float(_jit[i]) * _fade * boost
			l.visible = true
		else:
			l.light_energy = 0.0
			l.visible = false

	for i in ARC_COUNT:
		var l: OmniLight3D = _lights[RING_COUNT + i]
		if i < 4 and pylons_on:
			var pulse: = 0.65 + 0.55 * (0.5 + 0.5 * sin(_reveal * TAU * 2.0 + i))
			l.light_energy = 1.6 * pulse * _fade
			l.visible = true
			continue
		if _arc_t > 0.0 and i < _arc_from.size():
			var f: = 1.0 - _arc_t / _arc_dur
			l.position = _local((_arc_from[i] as Vector3).lerp(_arc_to[i], f))
			l.light_energy = 2.4 * float(_jit[i]) * clampf(_arc_t / 0.2, 0.0, 1.0)
			l.visible = true
		elif i == 4 and _touch_t > 0.0:
			l.position = _local(_touch_at + Vector3.UP * 0.5)
			l.omni_range = 4.0
			l.light_energy = 3.5 * (_touch_t / 0.3)
			l.visible = true
		else:
			l.light_energy = 0.0
			l.visible = false


func _local(p: Vector3) -> Vector3:
	return p - global_position if is_inside_tree() else p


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


func _place_ring_lights() -> void :
	var per: = 2.0 * (arena.x + arena.y)
	var start: = arena.x * 0.5
	for i in RING_COUNT:
		var l: OmniLight3D = _lights[i]
		l.position = _local(_pt(start + float(i) * per / RING_COUNT))
		l.omni_range = RING_RANGE
		l.light_color = WARM
