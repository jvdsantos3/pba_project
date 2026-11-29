extends RefCounted

const BLEND: = preload("res://shaders/ground.gdshader")
const SEGMENTS: = 192
const ROCK: = preload("res://scripts/world/terrain/rock_rim.gd")

static func radius_at(p: Dictionary, angle: float) -> float:
	return float(p.round_rim.radius) + 0.07 * sin(angle * 3.0) + 0.03 * sin(angle * 7.0)

static func height_at(p: Dictionary, x: float, z: float) -> float:
	if p.round_rim.get("fractured", false): return ROCK.height_at(p, x, z)
	var config: Dictionary = p.round_rim
	var delta: = Vector2(x - float(config.center[0]), z - float(config.center[1]))
	var angle: = delta.angle()
	var radius: = radius_at(p, angle)
	var distance: = delta.length()
	if distance > radius + 0.7: return 0.0
	var gap: = absf(wrapf(angle - float(config.entry_angle), - PI, PI))
	var blend: = 1.0 - smoothstep(float(config.entry_half_angle), float(config.entry_half_angle) + 0.14, gap)
	if distance > radius:
		var offsets: = [0.0, 0.08, 0.18, 0.3, 0.48, 0.7]
		var factors: = [1.0, 6.0 / 7.0, 23.0 / 42.0, 0.25, 5.0 / 84.0, 0.0]
		var out: = distance - radius
		for i in offsets.size() - 1:
			if out <= offsets[i + 1]:
				return float(p.h) * 0.84 * (1.0 - blend) * lerpf(factors[i], factors[i + 1], (out - offsets[i]) / (offsets[i + 1] - offsets[i]))
		return 0.0
	var radial: = clampf((radius - distance) / float(config.run), 0.0, 1.0)
	var shoulder: = clampf((distance - radius + 0.24) / 0.24, 0.0, 1.0)
	return float(p.h) * (1.0 - blend * (1.0 - radial)) - float(p.h) * 0.16 * (1.0 - blend) * shoulder * shoulder

static func entry_rect(p: Dictionary) -> Rect2:
	var c: Dictionary = p.round_rim
	var out: = Vector2.from_angle(float(c.entry_angle))
	var tangent: = Vector2( - out.y, out.x)
	var at: = Vector2(c.center[0], c.center[1]) + out * (float(c.radius) - float(c.run) * 0.5)
	var size: = out.abs() * (float(c.run) + 1.0) + tangent.abs() * (2.0 * float(c.radius) * (float(c.entry_half_angle) + 0.14))
	return Rect2(at - size * 0.5, size)

static func _point(p: Dictionary, angle: float, radius: float) -> Vector3:
	var c: Array = p.round_rim.center
	var x: = float(c[0]) + cos(angle) * radius
	var z: = float(c[1]) + sin(angle) * radius
	return Vector3(x, height_at(p, x, z), z)

static func _normal(p: Dictionary, at: Vector3) -> Vector3:
	var e: = 0.015
	return Vector3(height_at(p, at.x - e, at.z) - height_at(p, at.x + e, at.z), 2 * e, 
		height_at(p, at.x, at.z - e) - height_at(p, at.x, at.z + e)).normalized()

static func _triangle(st: SurfaceTool, p: Dictionary, a: Vector3, b: Vector3, c: Vector3, 
		colors: Array, bank: bool) -> void :
	var verts: = [a, b, c]
	if (b - a).cross(c - a).y > 0:
		verts = [a, c, b]
		colors = [colors[0], colors[2], colors[1]]
	for i in 3:
		st.set_normal(_normal(p, verts[i]))
		st.set_color(Color(float(colors[i]), 0, 0, 0) if bank else Color.WHITE)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(verts[i])

static func build(p: Dictionary) -> Dictionary:
	if p.round_rim.get("fractured", false): return ROCK.build(p)
	var turf: = SurfaceTool.new()
	turf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bank: = SurfaceTool.new()
	bank.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offsets: = [0.0, 0.08, 0.18, 0.3, 0.48, 0.7]
	var factors: = [1.0, 6.0 / 7.0, 23.0 / 42.0, 0.25, 5.0 / 84.0, 0.0]
	for i in SEGMENTS:
		var a: = TAU * float(i) / SEGMENTS
		var b: = TAU * float(i + 1) / SEGMENTS
		var ra: = radius_at(p, a)
		var rb: = radius_at(p, b)
		var run: = float(p.round_rim.run)
		var radii_a: = [0.0, ra * 0.5, ra - run, ra - run * 0.75, ra - run * 0.5, ra - run * 0.25, ra - 0.24, ra - 0.12, ra - 0.05, ra]
		var radii_b: = [0.0, rb * 0.5, rb - run, rb - run * 0.75, rb - run * 0.5, rb - run * 0.25, rb - 0.24, rb - 0.12, rb - 0.05, rb]
		for j in radii_a.size() - 1:
			var a0: = _point(p, a, radii_a[j])
			var a1: = _point(p, a, radii_a[j + 1])
			var b0: = _point(p, b, radii_b[j])
			var b1: = _point(p, b, radii_b[j + 1])
			_triangle(turf, p, a0, a1, b1, [1, 1, 1], false)
			if j > 0: _triangle(turf, p, a0, b1, b0, [1, 1, 1], false)

		if height_at(p, float(p.round_rim.center[0]) + cos(a) * ra, float(p.round_rim.center[1]) + sin(a) * ra) < 0.001 and height_at(p, float(p.round_rim.center[0]) + cos(b) * rb, float(p.round_rim.center[1]) + sin(b) * rb) < 0.001: continue
		for j in offsets.size() - 1:
			var a0: = _point(p, a, ra + offsets[j])
			var a1: = _point(p, a, ra + offsets[j + 1])
			var b0: = _point(p, b, rb + offsets[j])
			var b1: = _point(p, b, rb + offsets[j + 1])
			_triangle(bank, p, a0, a1, b1, [factors[j], factors[j + 1], factors[j + 1]], true)
			_triangle(bank, p, a0, b1, b0, [factors[j], factors[j + 1], factors[j]], true)
	return {"top": turf.commit(), "wall": bank.commit()}

static func place(parent: Node3D, p: Dictionary, grass: Material) -> void :
	var built: = build(p)
	var material: = ShaderMaterial.new()
	material.shader = BLEND
	material.set_shader_parameter("fractured_rock", bool(p.round_rim.get("fractured", false)))
	material.set_shader_parameter("rock_cover", float(p.get("rock_cover", 0.0)))
	for name in ["albedo_tex", "tiles_per_meter", "tint_a", "tint_b", "tint_c", "noise_scale", "patch_strength", "desaturate"]:
		var value = grass.get_shader_parameter(name)
		if value != null: material.set_shader_parameter(name, value)
	for key in ["top", "wall"]:
		var mesh: = MeshInstance3D.new()
		mesh.name = "RoundGrass" if key == "top" else "RockRim"
		mesh.mesh = built[key]
		mesh.material_override = material
		parent.add_child(mesh)
		var body: = StaticBody3D.new()
		body.collision_layer = 1 | 4
		var shape: = CollisionShape3D.new()
		shape.shape = mesh.mesh.create_trimesh_shape()
		body.add_child(shape)
		parent.add_child(body)
