extends Node3D





const SHADER: = preload("res://shaders/hyper_plasma.gdshader")
const FIRE: = {"hot": "#fff4b0", "warm": "#ffc23a", "mid": "#f2721c", "edge": "#b8261a", "glow": "#ff8a2a", "spark": "#fff0b0"}
const EVERY: = 0.045
const MAX: = 40

var art: Control
var _puffs: Array = []
var _spawn: = 0.0
var _seed: = randf() * 40.0


func _new_puff() -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	var m: = ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("mode", 0)
	m.set_shader_parameter("pixel_m", 0.04)
	m.set_shader_parameter("charge", 1.0)
	m.set_shader_parameter("streaks", 0.0)
	m.set_shader_parameter("seed", _seed + randf() * 20.0)
	var pal: Dictionary = art.cfg.get("palette", FIRE) if is_instance_valid(art) else FIRE
	for k in pal:
		var c: = Color(String(pal[k]))
		m.set_shader_parameter("col_" + String(k), Vector3(c.r, c.g, c.b))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	add_child(mi)
	return mi


func _process(delta: float) -> void :
	if not is_instance_valid(art) or not is_instance_valid(art.user) or art.user.sprite == null:
		queue_free()
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var user: Node3D = art.user
	var fl: float = art._fl
	var lh: float = user.look_height()
	var h: float = maxf(lh if lh <= 1.0 else pow(lh, 0.2), 0.6)
	var aim3: Vector3 = art.aim if fl >= 0.0 else user.aim_dir()
	aim3.y = 0.0
	aim3 = aim3.normalized() if aim3.length_squared() > 0.0001 else Vector3.RIGHT
	var mouth: Vector3 = preload("res://scripts/vfx_hyper_beam.gd").mouth_world(user, aim3, cam) + aim3 * 0.2 * h
	var end: Vector3 = art._foe_centre()
	var d: float = delta * (float(user.combat.battle_speed()) if user.combat != null else 1.0)
	var flight: float = maxf(float(art.travel), 0.12)
	var life: = flight + 0.25

	if fl >= 0.0 and fl < float(art.dur):
		_spawn -= d
		while _spawn <= 0.0 and _puffs.size() < MAX:
			_spawn += EVERY
			_puffs.append({"mi": _new_puff(), "age": 0.0, "j": Vector2(randf() - 0.5, randf() - 0.5)})
	var view: = cam.global_position - mouth
	var axis: = end - mouth
	var side: = axis.cross(view).normalized()
	var up: = side.cross(axis).normalized()
	for p in _puffs.duplicate():
		p.age = float(p.age) + d
		var mi: MeshInstance3D = p.mi
		var u: = clampf(float(p.age) / flight, 0.0, 1.0)
		if float(p.age) > life or not is_instance_valid(mi):
			if is_instance_valid(mi):
				mi.queue_free()
			_puffs.erase(p)
			continue
		var j: Vector2 = p.j
		var spread: = (0.08 + 0.55 * u) * h
		var pos: = mouth + axis * u + side * j.x * spread + up * (j.y * spread * 0.6 + 0.12 * h * u * u)
		var size: = (0.5 + 2.6 * u) * h
		(mi.mesh as QuadMesh).size = Vector2(size, size)
		mi.global_position = pos + cam.global_basis.z * 0.1
		mi.global_basis = cam.global_basis
		var m: ShaderMaterial = mi.material_override
		m.set_shader_parameter("size_m", Vector2(size, size))
		m.set_shader_parameter("t", float(p.age) * 2.0)
		m.set_shader_parameter("fade", 1.0 - smoothstep(flight, life, float(p.age)))
	if fl > float(art.dur) and _puffs.is_empty():
		queue_free()
