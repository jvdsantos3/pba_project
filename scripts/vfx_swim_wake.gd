extends MeshInstance3D

const TEX: = preload("res://assets/vfx/windup/swim_wake.png")
const SHADER: = preload("res://shaders/swim_wake.gdshader")
const Water: = preload("res://scripts/world/water.gd")
var _time: = 0.0
var _mat: ShaderMaterial

func _init() -> void :
	mesh = PlaneMesh.new()
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("source_tex", TEX)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func update_wake(body: Node3D, travel: Vector3, delta: float, surface: int, water_y: float) -> void :
	travel.y = 0.0
	var c = body.combat
	visible = surface != Water.Surface.GROUND and c.swimmer and c.walks() and not c.floats()\
	and c.air_t <= 0.0 and not c.is_leaping() and not c.is_pad_leaping()\
	and c.water_entry_sink() < 0.6\
	and travel.length() / maxf(delta, 0.0001) > 0.2
	if not visible:
		_time = 0.0
		return
	_time = fmod(_time + delta, 0.6)
	_mat.set_shader_parameter("frame", mini(5, int(_time / 0.1)))
	var span: float = maxf(body.look_height(), 0.2) * 1.8
	mesh.size = Vector2.ONE * span
	_mat.set_shader_parameter("span", span)
	var dir: = travel.normalized()
	global_position = Vector3(body.global_position.x, water_y + 0.02, body.global_position.z) - dir * span * 0.15
	global_rotation = Vector3(0.0, atan2( - dir.x, - dir.z), 0.0)
