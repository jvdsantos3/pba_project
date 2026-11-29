extends RefCounted







const SHADER: = preload("res://shaders/boulder.gdshader")
const VARIANTS: = 4
const TOP: = 1.18

static var _meshes: Array = []
static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	return _mat


static func variants() -> Array:
	if _meshes.is_empty():
		for v in VARIANTS:
			_meshes.append(_make(v))
	return _meshes


static func _make(v: int) -> ArrayMesh:
	var sphere: = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 14
	sphere.rings = 8
	var arr: = sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var noise: = FastNoiseLite.new()
	noise.seed = 1000 + v
	noise.frequency = 1.1
	for i in verts.size():
		var p: = verts[i]
		p *= 1.0 + noise.get_noise_3dv(p) * 0.28
		p.y *= 0.72
		p.y = maxf(p.y, -0.45)
		verts[i] = p
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var st: = SurfaceTool.new()
	st.create_from_arrays(arr)
	st.deindex()
	st.generate_normals()
	return st.commit()




static func row(parent: Node3D, length: float, drop: float, seed: int, merged: = false) -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed
	var meshes: = variants()
	var xf: Array = []
	for v in VARIANTS:
		xf.append([])
	var x: = - length / 2.0
	while x < length / 2.0:
		var s: = drop / TOP * rng.randf_range(0.85, 1.05)
		var v: = rng.randi() % VARIANTS
		_place(parent, meshes, xf, merged, v, Vector3(x + s * 0.5, - drop + 0.45 * s, rng.randf_range(0.1, 0.35)), s, rng)
		if rng.randf() < 0.3:
			var s2: = s * 0.45
			var v2: = rng.randi() % VARIANTS
			_place(parent, meshes, xf, merged, v2, Vector3(x + s * 0.5 + rng.randf_range(-0.3, 0.3), - drop + 0.45 * s2, 0.35 + s * 0.9), s2, rng)
		x += s * rng.randf_range(1.1, 1.5)
	if not merged:
		return
	for v in VARIANTS:
		if xf[v].is_empty():
			continue
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[v]
		mm.instance_count = xf[v].size()
		for i in xf[v].size():
			mm.set_instance_transform(i, xf[v][i])
		var mmi: = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = material()
		parent.add_child(mmi)


static func _xform(pos: Vector3, s: float, rng: RandomNumberGenerator) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(0.9, 1.25), s, s * rng.randf_range(0.9, 1.25))), pos)


static func _place(parent: Node3D, meshes: Array, xf: Array, merged: bool, v: int, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void :
	if merged:
		xf[v].append(_xform(pos, s, rng))
	else:
		_add(parent, meshes[v], pos, s, rng)


static func _add(parent: Node3D, mesh: ArrayMesh, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void :
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material()
	mi.transform = _xform(pos, s, rng)
	parent.add_child(mi)
