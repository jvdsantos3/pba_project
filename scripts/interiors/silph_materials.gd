extends Node

const SHADER: = preload("res://shaders/silph_structure.gdshader")
const OLD_SURFACE: = preload("res://shaders/interior_surface.gdshader")
const FLOOR: = preload("res://shaders/silph_floor.gdshader")

static func make(color: Color, kind: int) -> ShaderMaterial:
	var material: = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("base_color", color)
	material.set_shader_parameter("surface_kind", kind)
	return material

static func bind_bounds(mesh: MeshInstance3D) -> void :
	if mesh.material_override is ShaderMaterial and mesh.material_override.shader == SHADER:
		mesh.set_instance_shader_parameter("half_extents", mesh.mesh.get_aabb().size * 0.5)

func _ready() -> void :
	var steel: = make(Color(0.16, 0.23, 0.28), 0)
	var paint: = make(Color(0.56, 0.64, 0.65), 2)
	var floor_mat: = ShaderMaterial.new()
	floor_mat.shader = FLOOR
	for mesh: MeshInstance3D in get_parent().find_children("*", "MeshInstance3D", true, false):
		var material: Material = mesh.material_override
		var texture: Texture2D
		var tint: = Color.WHITE
		if material is ShaderMaterial and material.shader == OLD_SURFACE:
			texture = material.get_shader_parameter("albedo_tex")
			tint = material.get_shader_parameter("tint")
			if texture == null and mesh.get_parent().name != "_Generated":
				continue
		elif material is StandardMaterial3D:
			texture = material.albedo_texture
			if texture == null:
				continue
		else:
			continue
		var file: = texture.resource_path.get_file() if texture != null else ""
		if file == "floor_lab.png":
			mesh.material_override = floor_mat
		elif file == "wall_steel.png":

			mesh.material_override = make(Color(0.48, 0.17, 0.2), 0) if tint.r > tint.g * 1.5 else steel
		elif file == "wall_lab.png":
			mesh.material_override = paint
		elif file == "" and material is ShaderMaterial:
			mesh.material_override = steel
		bind_bounds(mesh)
