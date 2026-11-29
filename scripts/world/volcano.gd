extends Node3D




var radius: = 7.0
var height: = 11.0
var crater: = 2.2
var volcano_seed: = 0

const RINGS: = 9
const SEGS: = 28
const BASE_Y: = -1.0

var _lava_mat: StandardMaterial3D
var _light: OmniLight3D
var _t: = 0.0


func _ready() -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = volcano_seed
	_cone(rng)
	_lava()
	_smoke()


func _cone(rng: RandomNumberGenerator) -> void :

	var prof: Array = []
	for i in RINGS + 1:
		var t: = float(i) / RINGS
		prof.append(Vector2(lerpf(radius, crater * 1.35, pow(t, 0.7)), lerpf(BASE_Y, height, pow(t, 1.1))))
	prof.append(Vector2(crater * 0.95, height - 0.5))
	prof.append(Vector2(crater * 0.8, height - 1.4))
	var jit: Array = []
	for i in prof.size():
		var row: Array = []
		for s in SEGS:
			row.append(rng.randf_range(-0.12, 0.12) * (1.0 if i < RINGS - 1 else 0.3))
		jit.append(row)
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in prof.size() - 1:
		for s in SEGS:
			var s2: = (s + 1) % SEGS
			var v: Array = []
			for k in [[i, s], [i, s2], [i + 1, s2], [i + 1, s]]:
				var p: Vector2 = prof[k[0]]
				var a: = TAU * float(k[1]) / SEGS
				var rr: float = p.x * (1.0 + float(jit[k[0]][k[1]]))
				v.append(Vector3(cos(a) * rr, p.y, sin(a) * rr))
			var t: = float(i) / prof.size()
			var shade: = rng.randf_range(0.85, 1.1)

			var col: = Color(0.2, 0.15, 0.13).lerp(Color(0.11, 0.08, 0.08), t) * shade
			if i >= RINGS - 2:
				col = col.lerp(Color(0.45, 0.14, 0.06), 0.4)
			col.a = 1.0
			for idx in [0, 2, 1, 0, 3, 2]:
				st.set_color(col)
				st.add_vertex(v[idx])
	st.generate_normals()
	var mi: = MeshInstance3D.new()
	mi.mesh = st.commit()
	var m: = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)


func _lava() -> void :
	var disc: = MeshInstance3D.new()
	var cyl: = CylinderMesh.new()
	cyl.top_radius = crater * 0.85
	cyl.bottom_radius = crater * 0.85
	cyl.height = 0.1
	disc.mesh = cyl
	_lava_mat = StandardMaterial3D.new()
	_lava_mat.albedo_color = Color(1.0, 0.35, 0.05)
	_lava_mat.emission_enabled = true
	_lava_mat.emission = Color(1.0, 0.4, 0.08)
	_lava_mat.emission_energy_multiplier = 3.0
	disc.material_override = _lava_mat
	disc.position = Vector3(0, height - 1.2, 0)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.5, 0.2)
	_light.light_energy = 2.2
	_light.omni_range = radius * 2.2
	_light.position = Vector3(0, height + 1.0, 0)
	_light.shadow_enabled = false
	add_child(_light)


func _smoke() -> void :
	var p: = CPUParticles3D.new()
	p.amount = 26
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.position = Vector3(0, height - 0.6, 0)
	p.direction = Vector3(0.25, 1, 0.1)
	p.spread = 14.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 1.5
	p.gravity = Vector3(0.12, 0.05, 0)
	p.scale_amount_min = 1.6
	p.scale_amount_max = 2.6
	var curve: = Curve.new()
	curve.add_point(Vector2(0, 0.3))
	curve.add_point(Vector2(1, 2.2))
	p.scale_amount_curve = curve
	var grad: = Gradient.new()
	grad.set_color(0, Color(0.32, 0.28, 0.27, 0.0))
	grad.add_point(0.15, Color(0.36, 0.31, 0.3, 0.55))
	grad.set_color(1, Color(0.5, 0.46, 0.45, 0.0))
	p.color_ramp = grad
	var q: = QuadMesh.new()
	q.size = Vector2(1, 1)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _puff()
	q.material = mat
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


func _puff() -> Texture2D:
	var img: = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d: = Vector2(x - 15.5, y - 15.5).length() / 16.0
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _process(delta: float) -> void :
	_t += delta
	var f: = 0.5 + 0.5 * sin(_t * 1.7) * sin(_t * 0.6 + 1.0)
	_lava_mat.emission_energy_multiplier = 2.4 + 1.6 * f
	_light.light_energy = 1.8 + 1.0 * f
