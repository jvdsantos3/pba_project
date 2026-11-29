extends RefCounted

const SIDES: = 16
const RADII: = [1.08, 1.12, 1.2, 1.09, 1.04, 1.1, 1.19, 1.06, 
	1.0, 1.1, 1.2, 1.07, 1.02, 1.1, 1.21, 1.04]
const OFFSETS: = [0.0, 0.1, 0.23, 0.6, 0.73, 1.0]
const HEIGHTS: = [1.0, 0.81, 0.55, 0.49, 0.13, 0.0]

static func radius_at(p: Dictionary, angle: float) -> float:
	var slot: = fposmod(angle, TAU) / TAU * SIDES
	var i: = int(floor(slot)) % SIDES
	var a: Vector2 = Vector2.from_angle(TAU * i / SIDES) * float(p.round_rim.radius) * RADII[i]
	var b: Vector2 = Vector2.from_angle(TAU * (i + 1) / SIDES) * float(p.round_rim.radius) * RADII[(i + 1) % SIDES]
	return a.cross(b) / Vector2.from_angle(angle).cross(b - a)

static func height_at(p: Dictionary, x: float, z: float) -> float:
	var c: Dictionary = p.round_rim
	var delta: = Vector2(x - float(c.center[0]), z - float(c.center[1]))
	var angle: = delta.angle()
	var radius: = radius_at(p, angle)
	var distance: = delta.length()
	var gap: = absf(wrapf(angle - float(c.entry_angle), - PI, PI))
	var entry: = 1.0 - smoothstep(float(c.entry_half_angle), float(c.entry_half_angle) + 0.14, gap)
	if distance <= radius:
		return float(p.h) * (1.0 - entry * (1.0 - clampf((radius - distance) / float(c.run), 0.0, 1.0)))
	var out: = distance - radius
	for i in OFFSETS.size() - 1:
		if out <= OFFSETS[i + 1]:
			return float(p.h) * (1.0 - entry) * lerpf(HEIGHTS[i], HEIGHTS[i + 1], (out - OFFSETS[i]) / (OFFSETS[i + 1] - OFFSETS[i]))
	return 0.0

static func _vertex(p: Dictionary, angle: float, radius: float) -> Vector3:
	var x: = float(p.round_rim.center[0]) + cos(angle) * radius
	var z: = float(p.round_rim.center[1]) + sin(angle) * radius
	return Vector3(x, height_at(p, x, z), z)

static func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, edges: Array) -> void :
	if (b - a).cross(c - a).y > 0:
		var swap: = b;b = c;c = swap
		edges = [edges[0], edges[2], edges[1]]
	var normal: = - (b - a).cross(c - a).normalized()
	for i in 3:
		st.set_normal(normal)
		st.set_color(Color(1, float(edges[i]), 0, 1))
		st.set_uv(Vector2.ZERO)
		st.add_vertex([a, b, c][i])

static func build(p: Dictionary) -> Dictionary:
	var top: = SurfaceTool.new();top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall: = SurfaceTool.new();wall.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in SIDES * 4:
		var a: = TAU * i / (SIDES * 4)
		var b: = TAU * (i + 1) / (SIDES * 4)
		var ra: = radius_at(p, a); var rb: = radius_at(p, b)
		var run: = float(p.round_rim.run)
		var rings_a: = [0.0, ra * 0.5, ra - run, ra - run * 0.5, ra - 0.75, ra]
		var rings_b: = [0.0, rb * 0.5, rb - run, rb - run * 0.5, rb - 0.75, rb]
		for j in rings_a.size() - 1:
			var e0: = 0.0
			var e1: = 1.0 if j + 1 == rings_a.size() - 1 else 0.0
			var a0: = _vertex(p, a, rings_a[j]); var a1: = _vertex(p, a, rings_a[j + 1])
			var b0: = _vertex(p, b, rings_b[j]); var b1: = _vertex(p, b, rings_b[j + 1])
			_triangle(top, a0, a1, b1, [e0, e1, e1])
			if j > 0: _triangle(top, a0, b1, b0, [e0, e1, e0])
		for j in OFFSETS.size() - 1:
			var a0: = _vertex(p, a, ra + OFFSETS[j]); var a1: = _vertex(p, a, ra + OFFSETS[j + 1])
			var b0: = _vertex(p, b, rb + OFFSETS[j]); var b1: = _vertex(p, b, rb + OFFSETS[j + 1])
			_triangle(wall, a0, a1, b1, [1, 1, 1])
			_triangle(wall, a0, b1, b0, [1, 1, 1])
	return {"top": top.commit(), "wall": wall.commit()}
