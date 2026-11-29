extends MeshInstance3D






const MIST_SHADER: = preload("res://shaders/floor_mist.gdshader")

const LAYERS: = [
	{"height": 0.5, "speed": 0.012, "density": 0.35, "uv_scale": 0.5, "seed": 0.0}, 
	{"height": 0.85, "speed": 0.018, "density": 0.22, "uv_scale": 0.36, "seed": 11.3}, 
]

@export var size: = Vector2(43.2, 36.0)

func _ready() -> void :
	mesh = null
	for cfg in LAYERS:
		var plane: = PlaneMesh.new()
		plane.size = size
		var layer: = MeshInstance3D.new()
		layer.mesh = plane
		var m: = ShaderMaterial.new()
		m.shader = MIST_SHADER
		m.set_shader_parameter("density", cfg["density"])
		m.set_shader_parameter("half_size", size * 0.5)
		m.set_shader_parameter("speed", cfg["speed"])
		m.set_shader_parameter("uv_scale", cfg["uv_scale"])
		m.set_shader_parameter("seed", cfg["seed"])
		layer.material_override = m
		layer.position.y = cfg["height"]
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(layer)
