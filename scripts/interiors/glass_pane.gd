extends Node3D




@export var size: = Vector2(4.0, 3.0)
@export var yaw: = 0.0
@export var tint: = Color(0.78, 0.93, 1.0, 0.1)


func _ready() -> void :
	var q: = QuadMesh.new()
	q.size = size
	q.center_offset = Vector3(0.0, size.y * 0.5, 0.0)
	var mi: = MeshInstance3D.new()
	mi.mesh = q
	var m: = StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = tint
	m.roughness = 0.08
	m.metallic_specular = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation_degrees.y = yaw
	add_child(mi)
