extends Node3D






const SHADER: = preload("res://shaders/hyper_plasma.gdshader")
const AHEAD_M: = 0.28
const TOWARD_CAM: = 0.14
const SPHERE_R: = 0.17
const IMPACT_R: = 0.9
const PIXEL_M: = 0.04

var art: Control
var _sphere: MeshInstance3D
var _beam: MeshInstance3D
var _impact: MeshInstance3D
var _beam_mesh: = ImmediateMesh.new()
var _mats: Array[ShaderMaterial] = []
var _seed: = randf() * 40.0


func _mat(mode: int) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("pixel_m", PIXEL_M)
	m.set_shader_parameter("seed", _seed)


	var pal: Dictionary = art.cfg.get("palette", {}) if is_instance_valid(art) else {}
	for k in pal:
		var col: = Color(String(pal[k]))
		m.set_shader_parameter("col_" + String(k), Vector3(col.r, col.g, col.b))
	_mats.append(m)
	return m


func _ready() -> void :
	var quad: = QuadMesh.new()
	_sphere = MeshInstance3D.new()
	_sphere.mesh = quad
	_sphere.material_override = _mat(0)
	_sphere.visible = false
	add_child(_sphere)
	_beam = MeshInstance3D.new()
	_beam.mesh = _beam_mesh
	_beam.material_override = _mat(1)
	_beam.top_level = true
	add_child(_beam)
	_impact = MeshInstance3D.new()
	_impact.mesh = QuadMesh.new()
	_impact.material_override = _mat(2)
	_impact.visible = false
	add_child(_impact)



static func mouth_world(user: Node3D, aim: Vector3, cam: Camera3D) -> Vector3:
	var h: float = user.look_height()
	var base: Vector3 = user.sprite.global_position
	var fwd: = Vector3(aim.x, 0.0, aim.z)
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.RIGHT
	var mp: Array = preload("res://scripts/dex.gd").mouth_px(user.species)
	if mp.size() < 2 or cam == null:
		return base + fwd * h * 0.5 + Vector3.UP * h * 0.5
	var right: = cam.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var side: = signf(fwd.dot(right))
	if is_zero_approx(side):
		side = 1.0
	var px: float = user.sprite.pixel_size * absf(user.sprite.scale.y)
	return base + right * side * float(mp[0]) * px + Vector3.UP * float(mp[1]) * px


func _process(_delta: float) -> void :
	if not is_instance_valid(art) or not is_instance_valid(art.user) or art.user.sprite == null:
		queue_free()
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var user: Node3D = art.user
	var toward: = cam.global_basis.z * TOWARD_CAM
	var h: float = user.look_height()
	var aim3: Vector3 = art.aim if art._fl >= 0.0 else user.aim_dir()
	aim3.y = 0.0
	aim3 = aim3.normalized() if aim3.length_squared() > 0.0001 else Vector3.RIGHT
	var mouth: Vector3 = mouth_world(user, aim3, cam) + aim3 * AHEAD_M * maxf(h, 0.6) + toward
	var t: float = art._t
	var fl: float = art._fl
	var windup: float = maxf(art.windup, 0.05)
	var charge: = clampf(t / windup, 0.0, 1.0) if fl < 0.0 else 1.0

	var end_hold: float = art.dur + art.RETRACT
	var sphere_fade: = 1.0
	if fl > end_hold:
		sphere_fade = clampf(1.0 - (fl - end_hold) / 0.18, 0.0, 1.0)
	_sphere.visible = sphere_fade > 0.0
	var sr: = SPHERE_R * maxf(h, 0.6) * 1.0
	(_sphere.mesh as QuadMesh).size = Vector2(sr * 4.0, sr * 4.0)
	_sphere.global_position = mouth
	_sphere.global_basis = cam.global_basis
	var sm: ShaderMaterial = _mats[0]
	sm.set_shader_parameter("size_m", Vector2(sr * 4.0, sr * 4.0))
	sm.set_shader_parameter("t", t)
	sm.set_shader_parameter("charge", charge)
	sm.set_shader_parameter("streaks", 1.0 if fl < 0.0 else clampf(1.0 - fl / 0.2, 0.0, 1.0))
	sm.set_shader_parameter("fade", sphere_fade)

	_beam_mesh.clear_surfaces()
	_beam.visible = fl >= 0.0
	_impact.visible = false
	if fl < 0.0:
		return
	var end: Vector3 = art._foe_centre() + toward * 0.7
	var axis: = end - mouth
	var len: = maxf(axis.length(), 0.2)
	var ax: = axis / len
	var travel: float = maxf(art.travel, 0.05)
	var head: float = art._front_t()
	var tail: = clampf((fl - art.dur) / art.RETRACT, 0.0, 1.0) if fl > art.dur else 0.0
	var bw: = 0.4 * maxf(h, 0.6)
	if head > tail + 0.002:
		var view: = cam.global_position - mouth

		var fan: = maxf(float(art.cfg.get("fan", 1.0)), 1.0)
		var root_w: = 1.0 if fan <= 1.0 else float(art.cfg.get("fan_root", 0.35))
		var side: = ax.cross(view).normalized() * (bw * 1.45 * fan * 0.5)
		var bm: ShaderMaterial = _mats[1]
		bm.set_shader_parameter("size_m", Vector2(len, bw * 1.45 * fan))
		bm.set_shader_parameter("fan", fan)
		bm.set_shader_parameter("fan_root", root_w)
		bm.set_shader_parameter("t", fl)
		bm.set_shader_parameter("head", head)
		bm.set_shader_parameter("tail", tail)
		bm.set_shader_parameter("beam_w", bw)
		_beam_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 2:
			var p: = mouth + ax * len * float(i)
			_beam_mesh.surface_set_uv(Vector2(float(i), 0.0))
			_beam_mesh.surface_add_vertex(p + side)
			_beam_mesh.surface_set_uv(Vector2(float(i), 1.0))
			_beam_mesh.surface_add_vertex(p - side)
		_beam_mesh.surface_end()

	var age: = fl - travel
	if age >= 0.0 and age < 1.2 and art.clash_point.is_finite() == false:
		_impact.visible = true
		var ir: = IMPACT_R * clampf(maxf(h, 0.6), 0.6, 2.0) * float(art.cfg.get("impact_scale", 1.0))
		(_impact.mesh as QuadMesh).size = Vector2(ir * 2.0, ir * 2.0)
		_impact.global_position = end
		_impact.global_basis = cam.global_basis
		var im: ShaderMaterial = _mats[2]
		im.set_shader_parameter("size_m", Vector2(ir * 2.0, ir * 2.0))
		im.set_shader_parameter("age", age)
		im.set_shader_parameter("fade", clampf(1.0 - (age - 0.7) / 0.5, 0.0, 1.0))
