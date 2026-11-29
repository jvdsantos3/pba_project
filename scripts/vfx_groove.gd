extends Node3D




const SHADER: = preload("res://shaders/hyper_groove.gdshader")
const DEFAULTS: = {"width": 0.4, "jag": 1.0, "cracks": 0.6, "cool": 2.0, "stay": 5.0, "glow": 1.0, "pixel_m": 0.045, "impact_r": 0.7, "fan": 1.0, "fan_root": 1.0}

var _mat: ShaderMaterial
var _age: = 0.0
var _stay: = 5.0



func setup(from: Vector3, to: Vector3, travel: float, cfg: = {}) -> void :
	var c: = DEFAULTS.duplicate()
	for k in c:
		if cfg.has(k):
			c[k] = float(cfg[k])
	_stay = float(c.stay)
	var flat: = to - from
	flat.y = 0.0
	var dist: = flat.length()
	var dir: = flat / maxf(dist, 0.001)
	var length: = maxf(dist - 0.9, 1.0)
	var quad_len: = length + 2.6
	var quad_w: = maxf(float(c.width) * 7.0 * maxf(float(c.fan), 1.0), 1.2)
	var mesh: = QuadMesh.new()
	mesh.size = Vector2(quad_len, quad_w)
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("length_m", length)
	_mat.set_shader_parameter("quad_len", quad_len)
	_mat.set_shader_parameter("quad_w", quad_w)
	_mat.set_shader_parameter("width_m", float(c.width))
	_mat.set_shader_parameter("jag", float(c.jag))
	_mat.set_shader_parameter("cracks", float(c.cracks))
	_mat.set_shader_parameter("cool_s", float(c.cool))
	_mat.set_shader_parameter("stay_s", float(c.stay))
	_mat.set_shader_parameter("glow", float(c.glow))
	_mat.set_shader_parameter("pixel_m", float(c.pixel_m))
	_mat.set_shader_parameter("travel_s", maxf(travel, 0.05))
	_mat.set_shader_parameter("impact_u", length + 0.45)
	_mat.set_shader_parameter("impact_r", float(c.impact_r))
	_mat.set_shader_parameter("fan", float(c.fan))
	_mat.set_shader_parameter("fan_root", float(c.fan_root))
	_mat.set_shader_parameter("seed", randf() * 50.0)
	mi.material_override = _mat
	add_child(mi)


	var start: = from + dir * 0.45
	var mid: = start + dir * (quad_len * 0.5 - 0.3)
	global_position = Vector3(mid.x, from.y + 0.02, mid.z)
	global_basis = Basis(dir, Vector3.UP, dir.cross(Vector3.UP))
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _mat != null:
		_mat.set_shader_parameter("age_s", _age)
	if _age > _stay + 1.4:
		queue_free()
