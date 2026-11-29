extends Node3D







const SHADER: = preload("res://shaders/hyper_plasma.gdshader")
const PALETTE: = {"hot": "#ffffff", "warm": "#ffd8fb", "mid": "#ff8ce8", "edge": "#d04ad8", "glow": "#ff9cf0", "spark": "#fff0fe"}
const POP_S: = 0.45

var shot: Node3D
var h: = 1.0
var _bubble: MeshInstance3D
var _disc: MeshInstance3D
var _pop: MeshInstance3D
var _t: = 0.0
var _pop_t: = -1.0
var _seed: = randf() * 40.0
var cfg: Dictionary = {}
var _trail: Array = []
var _satellites: Array[MeshInstance3D] = []
var _hist: Array = []


func _mat(mode: int, size: float) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("pixel_m", 0.035)
	m.set_shader_parameter("seed", _seed)
	m.set_shader_parameter("turb", float(cfg.get("turb", 1.0)))
	m.set_shader_parameter("size_m", Vector2(size, size))
	var pal: Dictionary = cfg.get("palette", PALETTE)
	for k in pal:
		var c: = Color(String(pal[k]))
		m.set_shader_parameter("col_" + String(k), Vector3(c.r, c.g, c.b))
	return m


func _quad(mode: int, size: float) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var q: = QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	mi.material_override = _mat(mode, size)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.top_level = true
	return mi


func _ready() -> void :
	add_to_group("psy_bubble")
	var s: = float(cfg.get("size", 1.7)) * h
	_bubble = _quad(0, s)
	(_bubble.material_override as ShaderMaterial).set_shader_parameter("charge", 1.0)
	(_bubble.material_override as ShaderMaterial).set_shader_parameter("streaks", 0.0)
	for i in int(cfg.get("trail", 0)):
		var tq: = _quad(0, s * (0.8 - 0.15 * i))
		(tq.material_override as ShaderMaterial).set_shader_parameter("charge", 1.0)
		(tq.material_override as ShaderMaterial).set_shader_parameter("streaks", 0.0)
		(tq.material_override as ShaderMaterial).set_shader_parameter("fade", 0.85 - 0.2 * i)
		_trail.append(tq)
	for i in int(cfg.get("satellites", 0)):
		var satellite: = _quad(0, s * 0.45)
		(satellite.material_override as ShaderMaterial).set_shader_parameter("streaks", 0.0)
		_satellites.append(satellite)
	if bool(cfg.get("disc", true)):
		_disc = _quad(2, 0.9 * h)
	if is_instance_valid(shot):
		_bubble.global_position = shot.global_position
		if _disc != null:
			_disc.global_position = shot.global_position
		for tq in _trail + _satellites:
			tq.global_position = shot.global_position


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	var cam: = get_viewport().get_camera_3d()
	var toward: = cam.global_basis.z * 0.15 if cam != null else Vector3.ZERO
	for mi in [_bubble, _disc, _pop] + _trail + _satellites:
		if is_instance_valid(mi) and cam != null:
			mi.global_basis = cam.global_basis

	if is_instance_valid(_disc):
		var dm: ShaderMaterial = _disc.material_override
		dm.set_shader_parameter("age", _t * 2.0)
		dm.set_shader_parameter("fade", clampf(1.0 - _t / 0.3, 0.0, 1.0))
		if _t > 0.3:
			_disc.queue_free()
	if _pop_t < 0.0:
		if is_instance_valid(shot) and is_instance_valid(_bubble):
			_bubble.global_position = shot.global_position + toward
			_hist.push_front(_bubble.global_position)
			if _hist.size() > 24:
				_hist.pop_back()
			for i in _trail.size():
				var k: = mini((i + 1) * 3, _hist.size() - 1)
				(_trail[i] as MeshInstance3D).global_position = _hist[k]
				((_trail[i] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("t", _t + float(i))
			for i in _satellites.size():
				var angle: = _t * 7.0 + TAU * float(i) / float(_satellites.size())
				var right: = cam.global_basis.x if cam != null else Vector3.RIGHT
				var up: = cam.global_basis.y if cam != null else Vector3.UP
				_satellites[i].global_position = _bubble.global_position + (right * cos(angle) + up * sin(angle)) * 0.38 * h
				(_satellites[i].material_override as ShaderMaterial).set_shader_parameter("t", _t + float(i))
			var bm: ShaderMaterial = _bubble.material_override
			bm.set_shader_parameter("t", _t)
			bm.set_shader_parameter("charge", 0.9 + 0.1 * sin(_t * 30.0))
		elif not is_instance_valid(shot):
			finish(true)
	else:
		var age: = _t - _pop_t
		if is_instance_valid(_pop):
			var pm: ShaderMaterial = _pop.material_override
			pm.set_shader_parameter("age", age * 1.4)
			pm.set_shader_parameter("fade", clampf(1.0 - (age - 0.25) / 0.2, 0.0, 1.0))
		if age > POP_S:
			queue_free()



func finish(_pop_it: = true) -> void :
	if _pop_t >= 0.0:
		return
	_pop_t = _t
	var at: = _bubble.global_position if is_instance_valid(_bubble) else global_position
	if is_instance_valid(_bubble):
		_bubble.queue_free()
	for tq in _trail + _satellites:
		if is_instance_valid(tq):
			tq.queue_free()
	_trail.clear()
	_satellites.clear()
	_pop = _quad(2, float(cfg.get("pop", 1.3)) * h)
	_pop.global_position = at
