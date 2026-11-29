extends Node3D

@export var top_size: = Vector2(6, 3.2)
@export var rise: = 0.5
@export var run: = 0.96
@export var yaw: = 0.0
func _ready() -> void :
	rotation_degrees.y = yaw
	var model: = load("res://assets/models/viridian_gym_kit/viridian-gym-stairs.glb").instantiate() as Node3D
	add_child(model)
	if String(name).begins_with("Stage"):
		_natural_stage(model)
		return
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var original: Mesh = node.mesh
		var rebuilt: = ArrayMesh.new()
		for surface in original.get_surface_count():
			var arrays: = original.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in vertices.size():
				var p: = vertices[i]
				var stair: = p.z > 0.301
				var sz: = run / 0.107 if stair else top_size.y / 0.709
				vertices[i] = Vector3(p.x * top_size.x / 0.9796, p.y * rise / 0.15937, 
					top_size.y * 0.5 + (p.z - 0.301) * sz if stair else - top_size.y * 0.5 + (p.z + 0.408) * sz)
				if i < normals.size(): normals[i] = (normals[i] / Vector3(top_size.x / 0.9796, rise / 0.15937, sz)).normalized()
			arrays[Mesh.ARRAY_VERTEX] = vertices
			arrays[Mesh.ARRAY_NORMAL] = normals
			rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			rebuilt.surface_set_material(surface, original.surface_get_material(surface))
		node.mesh = rebuilt

func _natural_stage(model: Node3D) -> void :

	var factor: = rise / 0.15937
	model.scale = Vector3.ONE * factor
	model.position.z = 0.0535 * factor
	var width: = 0.9796 * factor
	var edge: = 0.709 * factor * 0.5
	var mat: = ShaderMaterial.new()
	mat.shader = preload("res://shaders/giovanni_floor.gdshader")
	mat.set_shader_parameter("stone", true)
	mat.set_shader_parameter("block", true)
	for i in 3:
		var step: = MeshInstance3D.new(); var box: = BoxMesh.new()
		var height: = rise * (3 - i) / 4.0
		box.size = Vector3(width, height, run / 3.0 + 0.02)
		step.mesh = box;step.material_override = mat
		step.position = Vector3(0, height * 0.5, edge + run / 3.0 * (i + 0.5))
		add_child(step)
