extends GPUParticles3D
















@export var box: = Vector3(20.0, 4.0, 20.0)

var _rig: Node3D
var _pm: ParticleProcessMaterial
var _weather_node: Node
var _streamer: Node

var _night: = 0.0
var _cover: = 0.0



static func at_lamps(data: Dictionary) -> bool:
	var mode: = String(data.get("look", {}).get("fireflies", ""))
	if not mode.is_empty():
		return mode == "lamps"
	var id: = String(data.get("id", ""))
	return id.ends_with("_town") or id.ends_with("_city")


func _ready() -> void :
	add_to_group("fireflies")
	amount = 140
	lifetime = 6.0
	preprocess = 6.0
	local_coords = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB( - box, box * 2.0)
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box * 0.5
	pm.gravity = Vector3(0, 0.02, 0)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.25
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	_pm = pm
	process_material = pm
	var q: = QuadMesh.new()
	q.size = Vector2(0.15, 0.15)
	var m: = ShaderMaterial.new()
	m.shader = load("res://shaders/firefly.gdshader")
	m.set_shader_parameter("glow_tex", _glow_texture())
	q.material = m
	draw_pass_1 = q

	var tod: = get_tree().get_first_node_in_group("time_of_day")
	if tod and tod.has_method("fireflies_mult"):
		_night = float(tod.fireflies_mult())
	_apply()



func set_period_mult(m: float) -> void :
	_night = m
	_apply()


func _process(_d: float) -> void :
	if not is_instance_valid(_rig):
		_rig = get_tree().get_first_node_in_group("camera_rig") as Node3D
	if _rig:
		global_position = _rig.global_position + Vector3(0, 1.0, 0)
	_apply()



func _apply() -> void :
	var c: = _weather()
	if c != null:
		var cover: Dictionary = c.camera_cover()
		_cover = maxf(float(cover.get("wet", 0.0)), float(cover.get("snow", 0.0)))
	var ratio: = _night * clampf(1.0 - _cover, 0.0, 1.0)

	if not is_instance_valid(_streamer):
		_streamer = get_tree().get_first_node_in_group("zone_streamer")
	if _streamer != null and (at_lamps(_streamer.zones.get(_streamer.active, {})) or String(_streamer.zones.get(_streamer.active, {}).get("look", {}).get("fireflies", "")) == "natural"):
		ratio = 0.0
	if not _high():
		ratio = 0.0
	amount_ratio = clampf(ratio, 0.0, 1.0)
	emitting = amount_ratio > 0.01


func _weather() -> Node:
	if not is_instance_valid(_weather_node):
		_weather_node = get_tree().get_first_node_in_group("weather")
	return _weather_node



func _glow_texture() -> ImageTexture:
	var n: = 32
	var img: = Image.create(n, n, false, Image.FORMAT_RF)
	var c: = (n - 1) * 0.5
	for y in n:
		for x in n:
			var d: = clampf(Vector2(x - c, y - c).length() / c, 0.0, 1.0)
			img.set_pixel(x, y, Color(pow(1.0 - d, 1.2), 0.0, 0.0))
	return ImageTexture.create_from_image(img)



func _high() -> bool:
	var s: = get_node_or_null("/root/Settings")
	return s == null or s.is_high()
