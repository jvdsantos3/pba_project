extends Node3D




const SHADER: = preload("res://shaders/quake_ground.gdshader")
const TRAVEL: = 0.6
const STAY: = 4.0
const CRACKS: = 0.7

var _mat: ShaderMaterial
var _age: = 0.0


func setup(at: Vector3, reach: float) -> void :
	var size: = reach * 2.0 + 0.4
	var mesh: = QuadMesh.new()
	mesh.size = Vector2(size, size)
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("radius_m", reach)
	_mat.set_shader_parameter("quad_size", size)
	_mat.set_shader_parameter("travel_s", TRAVEL)
	_mat.set_shader_parameter("stay_s", STAY)
	_mat.set_shader_parameter("cracks", CRACKS)
	_mat.set_shader_parameter("seed", randf() * 50.0)
	mi.material_override = _mat
	add_child(mi)
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	global_position = Vector3(at.x, at.y + 0.02, at.z)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _mat != null:
		_mat.set_shader_parameter("age_s", _age)
	if _age > STAY + 1.2:
		queue_free()
