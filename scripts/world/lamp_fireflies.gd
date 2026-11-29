extends MultiMeshInstance3D

const COUNT: = 14
const RADIUS: = 0.9
const SPEED: = 1.1
const SHADER: = preload("res://shaders/lamp_fireflies.gdshader")
@export var require_lamp: = true
@export var radius: = RADIUS
@export var count: = COUNT
@export var zone_id: = ""
var _night: = 0.0
var _weather_node: Node
var _strength: = -1.0

func _ready() -> void :
	add_to_group("fireflies")
	add_to_group("lamp_fireflies" if require_lamp else "natural_fireflies")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 45.0
	visibility_range_end_margin = 5.0
	var quad: = QuadMesh.new()
	quad.size = Vector2(0.25, 0.25)
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = count

	var rng: = RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	mm.custom_aabb = AABB(Vector3( - radius - 0.4, -0.4, - radius - 0.4), Vector3((radius + 0.4) * 2, 0.8, (radius + 0.4) * 2))
	multimesh = mm
	var mat: = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("radius", radius)
	mat.set_shader_parameter("speed", SPEED)
	material_override = mat
	var tod: = get_tree().get_first_node_in_group("time_of_day")
	if tod != null:
		_night = float(tod.fireflies_mult())
	_apply()

func set_period_mult(value: float) -> void :
	_night = value
	_apply()

func _process(_delta: float) -> void :
	_apply()

func _apply() -> void :
	if material_override == null:
		return
	var strength: = _night
	var settings: = get_node_or_null("/root/Settings")
	if settings != null and not settings.is_high():
		strength = 0.0
	var lamp: = get_parent() as OmniLight3D
	if require_lamp and (lamp == null or not lamp.visible or lamp.light_energy <= 0.001):
		strength = 0.0
	if not zone_id.is_empty():
		var streamer: = get_tree().get_first_node_in_group("zone_streamer")
		if streamer != null and streamer.active != zone_id:
			strength = 0.0
	if not is_instance_valid(_weather_node):
		_weather_node = get_tree().get_first_node_in_group("weather")
	if _weather_node != null:
		var cover: Dictionary = _weather_node.camera_cover()
		strength *= clampf(1.0 - maxf(float(cover.get("wet", 0.0)), float(cover.get("snow", 0.0))), 0.0, 1.0)
	if not is_equal_approx(strength, _strength):
		_strength = strength
		visible = strength > 0.01
		material_override.set_shader_parameter("strength", strength)
