extends Node3D




const STRIP: = preload("res://assets/textures/interior/lava_anim.png")
const FRAMES: = 8
const SHADER: = "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;\nuniform sampler2D strip : source_color, filter_nearest, repeat_enable;\nuniform float tile_m = 1.2;\nuniform float fps = 5.0;\nuniform float glow = 1.15;\nvarying vec2 wxz;\nvoid vertex() { wxz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }\nvoid fragment() {\n\tfloat f = floor(TIME * fps);\n\tf = mod(f, 8.0);\n\tvec2 uv = fract(wxz / tile_m);\n\tvec3 c = texture(strip, vec2((uv.x + f) / 8.0, uv.y)).rgb;\n\tALBEDO = c * glow;\n}"















@export var size: = Vector2(4.0, 4.0):
	set(v):
		size = v
		_rebuild()
@export var tile_m: = 1.2
@export var fps: = 5.0


func _ready() -> void :
	_rebuild()


func _rebuild() -> void :
	if not is_inside_tree():
		return
	for c in get_children():
		c.queue_free()
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	SpikeLog.mark("shader_new:lava_plane")
	var sh: Shader = preload("res://scripts/perf/shader_cache.gd").of(SHADER)
	var mat: = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("strip", STRIP)
	mat.set_shader_parameter("tile_m", tile_m)
	mat.set_shader_parameter("fps", fps)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
