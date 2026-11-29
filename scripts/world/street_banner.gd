extends RefCounted


const CLOTH: = {"cerulean": Color(0.16, 0.42, 0.8), "indigo": Color(0.7, 0.13, 0.15), 
	"vermilion": Color(0.88, 0.27, 0.12), "celadon": Color(0.4, 0.74, 0.58), "lavender": Color(0.4, 0.3, 0.58)}


static func place(lamp: Node3D, colour: = "") -> MeshInstance3D:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 10:
		for x in 6:
			for v in [Vector2(x, y), Vector2(x + 1, y), Vector2(x + 1, y + 1), 
					Vector2(x, y), Vector2(x + 1, y + 1), Vector2(x, y + 1)]:
				var uv: Vector2 = v / Vector2(6, 10)
				var notch: = 0.035 * (1.0 - absf(uv.x * 2.0 - 1.0)) * pow(uv.y, 8.0)
				st.set_normal(Vector3(0, 0, 1))
				st.set_uv(uv)
				st.add_vertex(Vector3((uv.x - 0.5) * 0.13, - uv.y * 0.31 + notch, 0))
	var mesh: = MeshInstance3D.new()
	mesh.name = "AnimatedBanner"
	mesh.mesh = st.commit()
	mesh.position = Vector3(0.045, 0.665, 0.003)
	var mat: = ShaderMaterial.new()
	mat.shader = preload("res://shaders/street_banner.gdshader")
	mat.set_shader_parameter("phase", fposmod(lamp.global_position.x + lamp.global_position.z, 6.28))
	if CLOTH.has(colour):
		mat.set_shader_parameter("cloth", CLOTH[colour])
	mesh.material_override = mat
	lamp.add_child(mesh)
	return mesh
