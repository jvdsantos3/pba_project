extends Node


const SHADER: = preload("res://shaders/stat_down.gdshader")
const DURATION: = 0.65

const WET_FADE: = 0.8

var wet_until: = 0.0

var wet_only: = false

var mud: = false
var up: = false
var body: Node3D
var age: = 0.0
var material: ShaderMaterial
var _previous: Material


func _ready() -> void :
	_previous = body.sprite.material_overlay
	material = ShaderMaterial.new()
	material.shader = SHADER
	body.sprite.material_overlay = material
	add_to_group("wet_aura" if wet_only or age >= DURATION else ("stat_up_arrows" if up else "stat_down_arrows"))
	_sync()


func _process(delta: float) -> void :
	if not is_instance_valid(body) or body.sprite == null:
		queue_free()
		return
	if wet_only:
		_sync()
		if wet_until + WET_FADE <= Time.get_unix_time_from_system():
			queue_free()
		return
	if not body.alive():
		queue_free()
		return
	age += delta * body.combat.battle_speed()
	var dry: = wet_until <= 0.0 or wet_until + WET_FADE <= Time.get_unix_time_from_system()
	if age >= DURATION and dry:
		queue_free()
		return
	_sync()


func _sync() -> void :
	var wet_left: = wet_until - Time.get_unix_time_from_system()
	material.set_shader_parameter("wet_strength", (0.34 if mud else 0.18) * clampf(wet_left / WET_FADE, 0.0, 1.0))
	material.set_shader_parameter("wet_color", Color("6b4a2a") if mud else Color("6bc4ed"))
	material.set_shader_parameter("wet_highlight", Color("b98a52") if mud else Color("e0f9ff"))
	material.set_shader_parameter("direction", -1.0 if up else 1.0)
	material.set_shader_parameter("base_color", Color("cf3849") if up else Color("3263d9"))
	material.set_shader_parameter("arrow_color", Color("ffc2ad") if up else Color("9bdcff"))
	var spr: Sprite3D = body.sprite
	if spr.texture == null:
		return
	var grid: = Vector2(spr.hframes, spr.vframes)
	var frame: = Vector2(spr.frame_coords) / grid
	var px: = Vector2(spr.texture.get_width(), spr.texture.get_height()) / grid
	material.set_shader_parameter("mask_tex", spr.texture)
	material.set_shader_parameter("frame_uv", Vector4(frame.x, frame.y, 1.0 / grid.x, 1.0 / grid.y))
	material.set_shader_parameter("frame_px", px)
	material.set_shader_parameter("anchor_px", spr.offset)
	if body.has_method("look_height"):
		material.set_shader_parameter("visible_px", body.look_height() / maxf(spr.pixel_size, 0.0001))
	else:
		material.set_shader_parameter("visible_px", spr.texture.get_height() / grid.y)
	if not wet_only:
		var cam: = get_viewport().get_camera_3d()
		if cam != null:
			var head: Vector3 = spr.global_position + Vector3.UP * body.look_height() * spr.scale.y
			var h: = absf(cam.unproject_position(head).y - cam.unproject_position(spr.global_position).y)
			material.set_shader_parameter("half_stroke", maxf(0.025, 1.0 / maxf(h, 1.0)))
	material.set_shader_parameter("billboard_mode", int(spr.billboard))
	material.set_shader_parameter("age", age)
	var fade: = clampf(minf(age / 0.055, (DURATION - age) / (DURATION * 0.23)), 0.0, 1.0)
	material.set_shader_parameter("opacity", 0.0 if wet_only else (fade * 0.88 if spr.shaded else 0.0))


func _exit_tree() -> void :
	if is_instance_valid(body) and body.sprite != null and body.sprite.material_overlay == material:
		body.sprite.material_overlay = _previous
