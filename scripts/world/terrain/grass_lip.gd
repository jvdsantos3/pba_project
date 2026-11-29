extends RefCounted












const SHADER: = preload("res://shaders/hgss_foliage.gdshader")
const TEX: = preload("res://assets/textures/grass_blade.png")
const LEAF_TEX: = preload("res://assets/models/hgss/common/egrass_u.png")
const FLOWER_FRAMES: = "res://assets/models/hgss/common/flower%02d_%d.png"


const INSET_MIN: = 0.11
const INSET_MAX: = 0.3
const FLOWERS_PER_M: = 1.0
const LEAVES_PER_M: = 1.5

static var _mat: ShaderMaterial
static var _leaf_mat: ShaderMaterial
static var _flower_mats: = {}
static var _cross_mesh: ArrayMesh
static var _flower_mesh: ArrayMesh


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter("albedo_tex", TEX)
		_mat.set_shader_parameter("blade", true)
		_mat.set_shader_parameter("sway", 0.05)
	return _mat


static func _leaf_material() -> ShaderMaterial:
	if _leaf_mat == null:
		_leaf_mat = ShaderMaterial.new()
		_leaf_mat.shader = SHADER
		_leaf_mat.set_shader_parameter("albedo_tex", LEAF_TEX)
		_leaf_mat.set_shader_parameter("blade", true)
		_leaf_mat.set_shader_parameter("sway", 0.04)
	return _leaf_mat


static func _flower_material(kind: int) -> StandardMaterial3D:
	if _flower_mats.has(kind):
		return _flower_mats[kind]

	var frames: = AnimatedTexture.new()
	frames.frames = 3
	for f in 3:
		frames.set_frame_texture(f, load(FLOWER_FRAMES % [kind, f + 1]))
		frames.set_frame_duration(f, 0.25)
	var m: = StandardMaterial3D.new()
	m.albedo_texture = frames
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	_flower_mats[kind] = m
	return m



static func _cross() -> ArrayMesh:
	if _cross_mesh != null:
		return _cross_mesh
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in [0.0, PI / 2.0]:
		var dir: = Vector3(cos(a), 0.0, sin(a))
		var side: = Vector3( - sin(a), 0.0, cos(a)) * 0.5
		var uv: = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		var vs: = [ - side, side, side + Vector3.UP, - side + Vector3.UP]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[i])
			st.add_vertex(vs[i])
	_cross_mesh = st.commit()
	return _cross_mesh



static func _flower_quad() -> ArrayMesh:
	if _flower_mesh != null:
		return _flower_mesh
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y: = 0.04
	var vs: = [Vector3(-0.5, y, -0.5), Vector3(0.5, y, -0.5), Vector3(0.5, y, 0.5), Vector3(-0.5, y, 0.5)]
	var uv: = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.UP)
		st.set_uv(uv[i])
		st.add_vertex(vs[i])
	_flower_mesh = st.commit()
	return _flower_mesh


static func build(points: PackedVector2Array, normals: PackedVector2Array, top_at: Callable, seed: int, per_m: = 10.0) -> MultiMeshInstance3D:
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed
	var cum: = PackedFloat32Array()
	var total: = 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
		cum.append(total)
	var clump: = FastNoiseLite.new()
	clump.seed = seed
	clump.frequency = 0.55
	var height: = FastNoiseLite.new()
	height.seed = seed + 1
	height.frequency = 0.9
	var xs: Array = []
	var cols: Array = []
	if total > 0.01:
		var slots: = maxi(int(round(total * per_m)), 1)
		for i in slots:
			var s: = (i + rng.randf()) / slots * total
			var d: = clampf(0.5 + 0.5 * clump.get_noise_1d(s), 0.0, 1.0)

			if d < 0.16 or rng.randf() > lerpf(0.55, 1.0, smoothstep(0.16, 0.6, d)):
				continue
			var at: = _at(points, normals, cum, s)
			var p: Vector2 = at[0]
			var n: Vector2 = at[1]
			var inset: = INSET_MIN + (INSET_MAX - INSET_MIN) * rng.randf() * rng.randf()
			var rp: = p - n * inset
			var out: = Vector3(n.x, 0.0, n.y)
			var hs: = lerpf(0.7, 1.4, smoothstep(-0.6, 0.7, height.get_noise_1d(s))) * rng.randf_range(0.9, 1.1)
			hs = clampf(hs, 0.7, 1.4)

			var basis: = Basis(Vector3.UP, deg_to_rad(rng.randf_range(-18.0, 18.0))) * Basis.looking_at( - out, Vector3.UP)
			var lean: = deg_to_rad(rng.randf_range(20.0, 40.0))
			var axis: = basis.x
			var leaned: = Basis(axis, lean) * basis
			if leaned.y.dot(out) < 0.0:
				leaned = Basis(axis, - lean) * basis
			var pos: = Vector3(rp.x, float(top_at.call(rp.x, rp.y)), rp.y)
			xs.append(Transform3D(leaned.scaled(Vector3(hs, hs, hs)), pos))

			var v: = 0.85 + 0.25 * d
			var warm: = clampf(d - 0.5, -0.5, 0.5) * 0.12
			cols.append(Color(v * (1.0 + warm), v, v * (1.0 - warm)))
	var q: = QuadMesh.new()
	q.size = Vector2(0.32, 0.42)
	q.center_offset = Vector3(0, 0.21, 0)
	var mm: = _multimesh(q, xs, cols)
	var mmi: = MultiMeshInstance3D.new()
	mmi.name = "GrassLip"
	mmi.set_meta("grass_lip", true)
	mmi.multimesh = mm
	mmi.material_override = material()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("transforms", xs)

	var flowers: = _scatter(points, normals, cum, total, top_at, rng, FLOWERS_PER_M, 0.16, 0.3, false, Color(1.0, 0.92, 0.85))
	var flowers_b: = _scatter(points, normals, cum, total, top_at, rng, FLOWERS_PER_M * 0.7, 0.14, 0.26, false, Color(0.95, 0.95, 1.05))
	var leaves: = _scatter(points, normals, cum, total, top_at, rng, LEAVES_PER_M, 0.14, 0.26, true, Color(0.9, 1.05, 0.85))
	_add("Flowers", flowers, _flower_quad(), _flower_material(1), mmi)
	_add("FlowersB", flowers_b, _flower_quad(), _flower_material(2), mmi)
	_add("Leaves", leaves, _cross(), _leaf_material(), mmi)
	return mmi



static func _scatter(points: PackedVector2Array, normals: PackedVector2Array, cum: PackedFloat32Array, 
		total: float, top_at: Callable, rng: RandomNumberGenerator, per_m: float, 
		min_s: float, max_s: float, upright: bool, tint: Color) -> Dictionary:
	var out: = {"x": [], "c": []}
	var xs: Array = out.x
	var cols: Array = out.c
	var n: = maxi(int(round(total * per_m)), 1)
	for i in n:
		var s: = (i + rng.randf()) / n * total
		var at: = _at(points, normals, cum, s)
		var p: Vector2 = at[0]
		var nv: Vector2 = at[1]
		var inset: = INSET_MIN + (INSET_MAX - INSET_MIN) * rng.randf() * rng.randf()
		var rp: = p - nv * inset
		var pos: = Vector3(rp.x, float(top_at.call(rp.x, rp.y)), rp.y)
		var sc: = rng.randf_range(min_s, max_s)
		var basis: Basis
		if upright:
			basis = Basis(Vector3.UP, rng.randf() * TAU)
		else:

			basis = Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, deg_to_rad(rng.randf_range(8.0, 20.0)))
		xs.append(Transform3D(basis.scaled(Vector3(sc, sc, sc)), pos))
		var v: = rng.randf_range(0.88, 1.08)
		cols.append(Color(tint.r * v, tint.g * v, tint.b * v))
	return out


static func _multimesh(mesh: Mesh, xs: Array, cols: Array) -> MultiMesh:
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, cols[i] if i < cols.size() else Color.WHITE)
	return mm


static func _add(name: String, data: Dictionary, mesh: Mesh, mat: Material, parent: MultiMeshInstance3D) -> void :
	var mmi: = MultiMeshInstance3D.new()
	mmi.name = name
	mmi.multimesh = _multimesh(mesh, data.x, data.c)
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("transforms", data.x)
	parent.add_child(mmi)



static func _at(points: PackedVector2Array, normals: PackedVector2Array, cum: PackedFloat32Array, s: float) -> Array:
	var lo: = 0
	var hi: = cum.size() - 1
	while lo < hi:
		var mid: = (lo + hi) / 2
		if cum[mid] < s:
			lo = mid + 1
		else:
			hi = mid
	var a: = points[lo]
	var b: = points[lo + 1]
	var seg: = a.distance_to(b)
	var t: = 0.0 if seg < 1e-06 else clampf((s - (cum[lo] - seg)) / seg, 0.0, 1.0)
	return [a.lerp(b, t), normals[lo].lerp(normals[lo + 1], t).normalized()]
