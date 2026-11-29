extends Node3D

@export_enum("Aerodactyl", "Kabutops") var fossil: = 0

func _ready() -> void :
	var atlas = preload("res://assets/models/museum_kit/fossil_atlas.png")
	var mesh: = MeshInstance3D.new()
	var quad: = QuadMesh.new()
	quad.size = Vector2(3.65, 0.64)
	mesh.mesh = quad
	var material: = StandardMaterial3D.new()
	material.albedo_texture = atlas
	material.uv1_scale = Vector3(54.0 / atlas.get_width(), 16.0 / atlas.get_height(), 1)
	material.uv1_offset = Vector3(64.0 / atlas.get_width(), (264.0 if fossil == 0 else 312.0) / atlas.get_height(), 0)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.roughness = 0.8
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = material
	add_child(mesh)
