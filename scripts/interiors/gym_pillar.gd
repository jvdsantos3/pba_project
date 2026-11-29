extends Node3D

@export var yaw: = 0.0
func _clip(poly: Array) -> Array:
	var result: Array = []
	for i in poly.size():
		var a: Dictionary = poly[i]; var b: Dictionary = poly[(i + 1) % poly.size()]
		var inside: bool = a.p.x <= - 0.205
		if inside: result.append(a)
		if inside != (b.p.x <= - 0.205):
			var t: float = ( - 0.205 - a.p.x) / (b.p.x - a.p.x)
			result.append({"p": a.p.lerp(b.p, t), "n": a.n.lerp(b.n, t).normalized(), "uv": a.uv.lerp(b.uv, t)})
	return result
func _ready() -> void :
	rotation_degrees.y = yaw
	var source: = load("res://assets/models/viridian_gym_kit/viridian-gym-wall-window.glb").instantiate() as Node3D
	for mesh in source.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var st: = SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var count: = 0
			for i in range(0, indices.size() if not indices.is_empty() else vertices.size(), 3):
				var poly: Array = []
				for j in 3:
					var k: int = indices[i + j] if not indices.is_empty() else i + j
					poly.append({"p": vertices[k], "n": normals[k], "uv": uvs[k]})
				poly = _clip(poly)
				for j in range(1, poly.size() - 1):
					for v in [poly[0], poly[j], poly[j + 1]]:
						st.set_normal(v.n);st.set_uv(v.uv);st.add_vertex(v.p + Vector3(0.28, 0, 0));count += 1
			if count > 0:
				var node: = MeshInstance3D.new();node.mesh = st.commit()
				node.material_override = mesh.mesh.surface_get_material(surface)
				node.scale = Vector3(5.35, 5.11, 3.7);add_child(node)
	source.free()
