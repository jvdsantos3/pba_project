extends Node



















const MAX_LIVE: = 6
const GLOW: = Color("ffd400")
const CORE: = Color("fff6a8")
const MAX_RANGE: = 8.0
const MIN_RANGE: = 1.0


var quality: = -1
var ambient_override: = -1.0

var enabled: = true

var _slots: Array = []
var _t: = 0.0
var _scene: = 0
var _rng: = 0


func _ready() -> void :
	set_process(true)


func _process(delta: float) -> void :
	step(delta)



func step(delta: float) -> void :
	_t += delta
	_watch_scene()
	if is_inside_tree():
		var battle: = get_node_or_null("/root/Battle")
		if battle != null and not bool(battle.in_battle):
			_battle_ended()
	for s in _slots:
		if not s.active:
			continue
		var light: OmniLight3D = s.light
		if not is_instance_valid(light):
			s.active = false
			continue
		s.t += delta
		if s.follow != null:
			if is_instance_valid(s.follow):
				_place(light, (s.follow as Node3D).global_position + s.offset)
			else:
				_release(s, 0.08)
				continue
		if s.released:
			s.rt += delta
			var f: = 1.0 - clampf(s.rt / maxf(s.rdur, 0.001), 0.0, 1.0)
			light.light_energy = s.renergy * f
			if s.rt >= s.rdur:
				_deactivate(s)
			continue
		var total: float = float(s.attack) + float(s.hold) + float(s.decay)
		if s.t >= total:
			_deactivate(s)
			continue
		light.light_energy = s.peak * s.scale * _shape(s)
	queue_redraw_never()



func _shape(s: Dictionary) -> float:
	var env: = 0.0
	if float(s.t) < float(s.attack):
		env = s.t / maxf(s.attack, 0.001)
	elif float(s.t) < float(s.attack) + float(s.hold):
		env = 1.0
	else:
		env = 1.0 - clampf((float(s.t) - float(s.attack) - float(s.hold)) / maxf(float(s.decay), 0.001), 0.0, 1.0)
	if s.flicker:
		var ph: float = floorf(_t * float(s.flicker_hz)) + float(s.seed)
		_rng = int(ph) * 1103515245 + s.seed
		var j: = _hash01(_rng)
		env *= 1.0 - float(s.flicker_amp) + 2.0 * float(s.flicker_amp) * j
	if s.strobe_hz > 0.0:
		env *= 1.0 if fmod(float(s.t) * float(s.strobe_hz), 1.0) < float(s.strobe_duty) else 0.0
	if s.pulse_hz > 0.0:
		env *= 0.72 + 0.28 * (0.5 + 0.5 * sin(float(s.t) * float(s.pulse_hz) * TAU))
	return maxf(env, 0.0)



func _place(light: OmniLight3D, p: Vector3) -> void :
	if is_inside_tree():
		light.global_position = p
	else:
		light.position = p


static func _hash01(n: int) -> float:
	var v: = sin(float(n) * 12.9898 + 78.233) * 43758.5453
	return v - floor(v)




static func ambient_scale(energy: float, sun: = 0.0) -> float:
	var lit: = clampf(energy * 0.55 + maxf(sun, 0.0) * 0.8, 0.0, 2.5)
	return clampf(1.6 - 1.4 * lit, 0.12, 1.35)




func cast_light(at, opts: = {}) -> int:
	if not _allowed():
		return -1
	var slot: = _acquire()
	if slot.is_empty():
		return -1
	var light: OmniLight3D = slot.light
	var col: Color = opts.get("color", GLOW)
	var rng: = _hash01(int(_t * 1000.0) + slot.index * 977)
	slot.active = true
	slot.released = false
	slot.rt = 0.0
	slot.t = 0.0
	slot.seed = int(rng * 10000.0)
	slot.peak = maxf(float(opts.get("energy", 1.6)), 0.0)
	slot.range = clampf(float(opts.get("range", 4.0)), MIN_RANGE, MAX_RANGE)
	slot.attack = maxf(float(opts.get("attack", 0.05)), 0.0)
	slot.hold = maxf(float(opts.get("hold", 0.12)), 0.0)
	slot.decay = maxf(float(opts.get("decay", 0.3)), 0.0)
	slot.flicker = bool(opts.get("flicker", false))
	slot.flicker_amp = clampf(float(opts.get("flicker_amp", 0.16)), 0.0, 0.5)
	slot.flicker_hz = clampf(float(opts.get("flicker_hz", 24.0)), 20.0, 30.0)
	slot.strobe_hz = maxf(float(opts.get("strobe_hz", 0.0)), 0.0)
	slot.strobe_duty = clampf(float(opts.get("strobe_duty", 0.5)), 0.05, 0.95)
	slot.pulse_hz = maxf(float(opts.get("pulse_hz", 0.0)), 0.0)
	slot.scale = _ambient_scale_now()
	slot.follow = null
	slot.offset = opts.get("offset", Vector3.ZERO)
	if at is Node3D:
		slot.follow = at
		_place(light, (at as Node3D).global_position + slot.offset)
	else:
		_place(light, at + slot.offset)
	light.light_color = col
	light.omni_range = slot.range
	light.light_energy = 0.0
	light.visible = true
	light.shadow_enabled = false
	return slot.index


func move_light(h: int, at) -> void :
	var s: = _slot(h)
	if s.is_empty() or not s.active:
		return
	if at is Node3D:
		s.follow = at
		if is_instance_valid(at):
			_place(s.light, (at as Node3D).global_position + s.offset)
	else:
		s.follow = null
		_place(s.light, at + s.offset)


func set_light_energy(h: int, e: float) -> void :
	var s: = _slot(h)
	if s.is_empty() or not s.active:
		return
	s.peak = maxf(e, 0.0)


func release_light(h: int, fade: = 0.1) -> void :
	var s: = _slot(h)
	if s.is_empty() or not s.active:
		return
	_release(s, fade)



func line_light(a: Vector3, b: Vector3, count: int, opts: = {}) -> Array:
	var out: Array = []
	var n: = clampi(count, 1, MAX_LIVE)
	for i in n:
		var q: = 0.5 if n == 1 else float(i) / float(n - 1)
		var p: Vector3 = a.lerp(b, q)
		out.append(cast_light(p, opts))
	return out


func active_count() -> int:
	var n: = 0
	for s in _slots:
		if s.active:
			n += 1
	return n


func light_node_count() -> int:
	return _slots.size()


func clear() -> void :
	for s in _slots:
		_deactivate(s)




func _allowed() -> bool:
	if not enabled:
		return false
	var q: = quality
	if q < 0:
		var settings: = get_node_or_null("/root/Settings")
		q = int(settings.quality) if settings != null else 1
	return q >= 1


func _ambient_scale_now() -> float:
	if ambient_override >= 0.0:
		return ambient_scale(ambient_override, 0.0)
	var env: = _find_env()
	var sun: = _find_sun()
	return ambient_scale(
		float(env.ambient_light_energy) if env != null else 0.15, 
		float((sun as Light3D).light_energy) if sun != null else 0.0)


func _find_env() -> Environment:
	var tree: = _tree()
	if tree == null:
		return null
	var scene: = tree.current_scene
	var roots: Array = [scene] if scene != null else [tree.root]
	for r in roots:
		for n in (r as Node).find_children("*", "WorldEnvironment", true, false):
			var we: = n as WorldEnvironment
			if we.environment != null:
				return we.environment
	return null


func _find_sun() -> Node:
	var tree: = _tree()
	if tree == null:
		return null
	var scene: = tree.current_scene
	if scene == null:
		return null
	for n in scene.find_children("*", "DirectionalLight3D", true, false):
		return n
	return null


func _tree() -> SceneTree:
	return get_tree() if is_inside_tree() else null



func _watch_scene() -> void :
	var tree: = _tree()
	if tree == null:
		return
	var id: = tree.current_scene.get_instance_id() if tree.current_scene != null else 0
	if _scene != 0 and id != _scene:
		clear()
	_scene = id



func _acquire() -> Dictionary:
	for s in _slots:
		if not s.active:
			return s
	if _slots.size() < MAX_LIVE:
		var light: = OmniLight3D.new()
		light.name = "MoveLight%d" % _slots.size()
		light.shadow_enabled = false
		light.visible = false
		light.light_energy = 0.0
		add_child(light)
		var s: = {
			"index": _slots.size(), "light": light, "active": false, "released": false, 
			"t": 0.0, "rt": 0.0, "rdur": 0.1, "renergy": 0.0, "seed": 0, 
			"peak": 1.0, "range": 4.0, "attack": 0.05, "hold": 0.12, "decay": 0.3, 
			"flicker": false, "flicker_amp": 0.16, "flicker_hz": 24.0, 
			"strobe_hz": 0.0, "strobe_duty": 0.5, "pulse_hz": 0.0, 
			"scale": 1.0, "follow": null, "offset": Vector3.ZERO, 
		}
		_slots.append(s)
		return s
	var oldest: Dictionary = {}
	for s in _slots:
		if oldest.is_empty() or s.t > oldest.t:
			oldest = s
	if not oldest.is_empty():
		oldest.active = false
		return oldest
	return {}


func _slot(h: int) -> Dictionary:
	if h < 0 or h >= _slots.size():
		return {}
	return _slots[h]



func _battle_ended() -> void :
	for s in _slots:
		if s.active and not s.released:
			_release(s, 0.12)


func _release(s: Dictionary, fade: float) -> void :
	if fade <= 0.001:
		_deactivate(s)
		return
	var light: OmniLight3D = s.light
	s.released = true
	s.rt = 0.0
	s.rdur = fade
	s.renergy = light.light_energy if is_instance_valid(light) else 0.0


func _deactivate(s: Dictionary) -> void :
	s.active = false
	s.released = false
	s.follow = null
	var light: OmniLight3D = s.get("light")
	if is_instance_valid(light):
		light.light_energy = 0.0
		light.visible = false



func queue_redraw_never() -> void :
	pass
