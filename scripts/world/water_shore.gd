extends RefCounted
class_name WaterShore











const WATER_MAT: = preload("res://resources/look/water.tres")
const CliffWall: = preload("res://scripts/world/terrain/cliff_wall.gd")


static var bank_material: Material = null
const GrassLip: = preload("res://scripts/world/terrain/grass_lip.gd")
const WaterDef: = preload("res://scripts/world/water.gd")
const GROUND_SHADER: = preload("res://shaders/ground.gdshader")
const TEX_GRASS: = preload("res://assets/textures/ground_grass.png")
const TEX_SAND: = preload("res://assets/textures/paving/sand.png")

const BED_GAP: = 0.02
const WALL_FOOT: = 0.3
const RAMP_LEN: = 3.0
const RAMP_THICKNESS: = 0.5
const RAMP_OVERLAP: = 1.0
const CORNER: = 0.8
const GROUND_LAYER: = 1 | 4
const WATER_LAYER: = 8
const BED_COLOR: = Color(0.16, 0.22, 0.28)





static func footprint(rect: Rect2, shores: Dictionary) -> Rect2:
	return WaterDef.footprint(rect, shores)



static func minus(rects: Array, hole: Rect2) -> Array:
	return _subtract(rects, hole)






static func build(parent: Node3D, rect: Rect2, level: float, shores: Dictionary, 
		land_y: = 0.0, land_size: = Vector2(40.0, 40.0), with_land: = true, 
		bridges: Array = []) -> Node3D:
	if shores.values().has("open"):
		return build_body(parent, [rect], [shores], level, land_y, land_size, with_land, bridges)
	var root: = Node3D.new()
	root.name = "WaterShore"
	parent.add_child(root)
	var bed: = level - BED_GAP
	var hole: = footprint(rect, shores)
	if with_land:
		var land: = Rect2(rect.get_center() - land_size * 0.5, land_size)
		var thickness: = maxf(land_y - (level - WALL_FOOT), 0.5)
		for slab in _subtract([land], hole):
			if slab.size.x > 0.01 and slab.size.y > 0.01:
				_ground(root, slab.get_center(), slab.size, land_y, thickness)

	_box(root, rect.get_center(), rect.size, bed, 0.5, _plain(BED_COLOR), false)



	var cuts: = {}
	var cr: = minf(CORNER, minf(rect.size.x, rect.size.y) * 0.25)
	var lo_side: = {"n": "w", "s": "w", "e": "n", "w": "n"}
	var hi_side: = {"n": "e", "s": "e", "e": "s", "w": "s"}
	for side in WaterDef.SIDES:
		if shores.get(side, "") != "bank":
			var horizontal: bool = side == "n" or side == "s"
			var lo: float = rect.position.x if horizontal else rect.position.y
			var hi: float = rect.end.x if horizontal else rect.end.y
			if shores.get(lo_side[side], "") == "bank":
				lo += cr
			if shores.get(hi_side[side], "") == "bank":
				hi -= cr
			if hi > lo:
				cuts[side] = [[lo, hi]]
	var wall_seed: = int(rect.position.x * 71.0 + rect.position.y * 131.0)
	var i: = 0
	var top: = func(x: float, z: float) -> float:
		return _corner_top(x, z, rect, shores, land_y, bed)
	for line in CliffWall.outline(rect, cuts):
		_bank(root, line, top, level - WALL_FOOT, wall_seed + i)
		i += 1

	_beach_body(root, [rect], [shores], land_y, level - WALL_FOOT, bed, wall_seed)
	_water(root, rect, level, shores)
	_wall(root, rect, level, bridges)
	_corner_fills(root, [rect], [shores], land_y)
	return root





static func build_body(parent: Node3D, rects: Array, shores: Array, level: float, 
		land_y: = 0.0, land_size: = Vector2(40.0, 40.0), with_land: = true, 
		bridges: Array = [], corner_radius: = CORNER, sdf: Texture2D = null, sdf_bounds: = Vector4.ZERO) -> Node3D:
	var root: = Node3D.new()
	root.name = "WaterShore"
	parent.add_child(root)


	shores = WaterDef.body_shores(rects, shores)
	var bed: = level - BED_GAP
	if with_land:
		var land: = Rect2((rects[0] as Rect2).get_center() - land_size * 0.5, land_size)
		var slabs: Array = [land]
		for h: Rect2 in WaterDef.body_holes({"rects": rects, "shores": shores, "corner_radius": corner_radius}):
			slabs = _subtract(slabs, h)
		var thickness: = maxf(land_y - (level - WALL_FOOT), 0.5)
		for slab: Rect2 in slabs:
			if slab.size.x > 0.01 and slab.size.y > 0.01:
				_ground(root, slab.get_center(), slab.size, land_y, thickness)
	for rect: Rect2 in rects:


		_box(root, rect.get_center(), rect.size + Vector2(CORNER, CORNER) * 2.0, bed, 0.5, _plain(BED_COLOR), false)
	var seed0: = int((rects[0] as Rect2).position.x * 71.0 + (rects[0] as Rect2).position.y * 131.0)
	_banks_body(root, rects, shores, land_y, level - WALL_FOOT, seed0, corner_radius)

	_beach_body(root, rects, shores, land_y, level - WALL_FOOT, bed, seed0)
	_corner_fills(root, rects, shores, land_y, corner_radius)
	_water_body(root, rects, level, shores, sdf, sdf_bounds)
	_wall_body(root, rects, shores, level, bridges)
	return root






static func _banks_body(root: Node3D, rects: Array, shores: Array, top_y: float, base_y: float, 
		seed: int, corner_radius: = CORNER) -> void :
	var top: = func(_x: float, _z: float) -> float: return top_y
	var base: = func(_x: float, _z: float) -> float: return base_y
	var li: = 0
	for loop in _boundary_loops(rects, shores):
		var pts: PackedVector2Array = loop.points
		var nrm: PackedVector2Array = loop.normals
		var kinds: PackedStringArray = loop.kinds
		var n: = pts.size()
		if not kinds.has("beach") and not kinds.has("open"):
			_add_bank_run(root, _round_polyline(pts, nrm, true, corner_radius), true, top, base, seed + li)
			li += 1
			continue


		var i0: = 0
		var guard: = 0
		while (kinds[i0] != "bank" or kinds[(i0 - 1 + n) % n] == "bank") and guard < n:
			i0 = (i0 + 1) % n
			guard += 1
		if guard >= n:
			continue
		var runs: Array = []
		var run: Array = []
		for k in n:
			var idx: = (i0 + k) % n
			if kinds[idx] == "bank":
				run.append(idx)
			else:
				if not run.is_empty():
					runs.append(run)
				run = []
		if not run.is_empty():
			runs.append(run)
		for r in runs:
			var rp: = PackedVector2Array()
			var rn: = PackedVector2Array()
			for idx: int in r:
				rp.append(pts[idx])
				rn.append(nrm[idx])
			var end_i: = (int(r[r.size() - 1]) + 1) % n
			rp.append(pts[end_i])
			rn.append(nrm[int(r[r.size() - 1])])
			_add_bank_run(root, _round_polyline(rp, rn, false, corner_radius), false, top, base, seed + li)
			li += 1







static func _corner_fills(root: Node3D, rects: Array, shores: Array, top_y: float, corner_radius: = CORNER) -> void :
	for loop in _boundary_loops(rects, shores):
		var pts: PackedVector2Array = loop.points
		var nrm: PackedVector2Array = loop.normals
		var kinds: PackedStringArray = loop.kinds
		var n: = pts.size()
		for i in n:
			var ni: = (i - 1 + n) % n
			if kinds[ni] != "bank" or kinds[i] != "bank":
				continue
			var prev: = pts[ni]
			var p: = pts[i]
			var nxt: = pts[(i + 1) % n]
			var in_n: = nrm[ni]
			var out_n: = nrm[i]
			var u: = (p - prev).normalized()
			var v: = (nxt - p).normalized()
			var turn: = acos(clampf(u.dot(v), -1.0, 1.0))
			if turn < 0.3 or turn > PI - 0.3:
				continue
			var c: = p + (v - u).normalized() * (corner_radius / cos(turn * 0.5))
			if (c - p).dot(in_n) <= 0.0 or (c - p).dot(out_n) <= 0.0:
				continue
			var d: = corner_radius * tan(turn * 0.5)
			if d > minf((p - prev).length(), (nxt - p).length()) * 0.49:
				continue
			var a1: = ((p - u * d) - c).angle()
			var sweep: = wrapf(((p + v * d) - c).angle() - a1, - PI, PI)
			var arc: = PackedVector2Array()
			for k in 7:
				var a: = a1 + sweep * (float(k) / 6.0)
				arc.append(c + Vector2(cos(a), sin(a)) * corner_radius)
			_land_fill(root, p, arc, top_y)




static func _land_fill(root: Node3D, p: Vector2, arc: PackedVector2Array, top_y: float) -> void :
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces: = PackedVector3Array()
	var y: = top_y + 0.002
	for k in arc.size() - 1:
		var a: = Vector3(p.x, y, p.y)
		var b: = Vector3(arc[k].x, y, arc[k].y)
		var c: = Vector3(arc[k + 1].x, y, arc[k + 1].y)
		if (c - a).cross(b - a).y < 0.0:
			var t: = b
			b = c
			c = t
		for v in [a, b, c]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
		faces.append(a)
		faces.append(b)
		faces.append(c)
	var mi: = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _ground_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	_add_trimesh(root, faces)



static func _add_trimesh(root: Node3D, faces: PackedVector3Array) -> void :
	var body: = StaticBody3D.new()
	body.collision_layer = GROUND_LAYER
	body.collision_mask = 0
	var cs: = CollisionShape3D.new()
	var shape: = ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	root.add_child(body)





static func _beach_fan(root: Node3D, p: Vector2, o1: Vector2, o2: Vector2, land_y: float, 
		bed: float) -> void :
	var a1: = o1.angle()
	var sweep: = wrapf(o2.angle() - a1, - PI, PI)
	var arc: = PackedVector2Array()
	for k in 7:
		var a: = a1 + sweep * (float(k) / 6.0)
		arc.append(p + Vector2(cos(a), sin(a)) * RAMP_LEN)
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces: = PackedVector3Array()
	for k in 6:
		var a: = Vector3(p.x, bed, p.y)
		var b: = Vector3(arc[k].x, land_y, arc[k].y)
		var c: = Vector3(arc[k + 1].x, land_y, arc[k + 1].y)
		if (c - a).cross(b - a).y < 0.0:
			var t: = b
			b = c
			c = t
		for v in [a, b, c]:
			st.add_vertex(v)
		faces.append(a)
		faces.append(b)
		faces.append(c)
	st.generate_normals()
	var mi: = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _sand_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	_add_trimesh(root, faces)

	_land_fill(root, p + (o1 + o2) * RAMP_LEN, arc, land_y)




static func _add_bank_run(root: Node3D, line: Dictionary, closed: bool, top: Callable, 
		base: Callable, seed: int) -> void :
	var pts: PackedVector2Array = line.points
	var nrm: PackedVector2Array = line.normals
	if pts.size() < 2:
		return
	var mi: = MeshInstance3D.new()
	mi.mesh = CliffWall.build(pts, nrm, closed, top, base, seed)
	mi.material_override = bank_material if bank_material != null else CliffWall.material()
	root.add_child(mi)
	var lp: = pts.duplicate()
	var ln: = nrm.duplicate()
	if closed:
		lp.append(pts[0])
		ln.append(nrm[0])
	root.add_child(GrassLip.build(lp, ln, top, seed + 100))







static func _round_polyline(pts: PackedVector2Array, nrm: PackedVector2Array, closed: bool, corner_radius: = CORNER) -> Dictionary:
	var n: = pts.size()
	if n < 2:
		return {"points": pts, "normals": nrm}
	var out_p: = PackedVector2Array()
	var out_n: = PackedVector2Array()
	if not closed and n >= 2:
		out_p.append(pts[0])
		out_n.append(nrm[0])
	var lo: = 0 if closed else 1
	var hi: = n if closed else n - 1
	for i in range(lo, hi):
		var p: = pts[i]
		var pi: = (i - 1 + n) % n
		var prev: Vector2 = pts[pi] if closed else pts[i - 1]
		var nxt: Vector2 = pts[(i + 1) % n] if closed else pts[i + 1]
		var in_n: Vector2 = nrm[pi] if closed else nrm[i - 1]
		var u: = (p - prev).normalized()
		var v: = (nxt - p).normalized()
		var cross: = u.x * v.y - u.y * v.x
		var turn: = acos(clampf(u.dot(v), -1.0, 1.0))
		if absf(cross) < 0.01 or turn > PI - 0.01:
			out_p.append(p)
			out_n.append(in_n)
			continue
		var d: = corner_radius * tan(turn * 0.5)
		if d > minf((p - prev).length(), (nxt - p).length()) * 0.49:
			out_p.append(p)
			out_n.append(in_n)
			continue
		var t1: = p - u * d
		var t2: = p + v * d
		var c: = p + (v - u).normalized() * (corner_radius / cos(turn * 0.5))
		var a1: = (t1 - c).angle()
		var sweep: = wrapf((t2 - c).angle() - a1, - PI, PI)
		var s: = 1.0 if (t1 - c).normalized().dot(in_n) >= 0.0 else -1.0
		for k in 7:
			var a: = a1 + sweep * (float(k) / 6.0)
			out_p.append(c + Vector2(cos(a), sin(a)) * corner_radius)
			out_n.append(Vector2(cos(a), sin(a)) * s)
	if not closed:
		out_p.append(pts[n - 1])
		out_n.append(nrm[n - 2])
	return {"points": out_p, "normals": out_n}




static func _beach_body(root: Node3D, rects: Array, shores: Array, land_y: float, base_y: float, 
		bed: float, seed: int) -> void :
	var r: = 0
	for loop in _boundary_loops(rects, shores):
		var pts: PackedVector2Array = loop.points
		var nrm: PackedVector2Array = loop.normals
		var kinds: PackedStringArray = loop.kinds
		var n: = pts.size()
		for i in n:
			if kinds[i] != "beach":
				continue
			var a: = pts[i]
			var b: = pts[(i + 1) % n]
			var seg_n: = nrm[i]
			var prev_kind: = kinds[(i - 1 + n) % n]
			var next_kind: = kinds[(i + 1) % n]
			_ramp_seg(root, a, b, seg_n, land_y, bed, 
				0.0 if prev_kind == "beach" else RAMP_OVERLAP, 
				0.0 if next_kind == "beach" else RAMP_OVERLAP)
			if prev_kind == "bank":
				_ramp_cheek(root, a, - seg_n, (b - a).normalized(), land_y, base_y, bed, seed + 200 + r)
			if next_kind == "bank":
				_ramp_cheek(root, b, - seg_n, (a - b).normalized(), land_y, base_y, bed, seed + 201 + r)
			r += 1


		for i in n:
			var pi: = (i - 1 + n) % n
			if kinds[i] != "beach" or kinds[pi] != "beach":
				continue
			var p: = pts[i]
			var in_n: = nrm[pi]
			var out_n: = nrm[i]
			var u: = (p - pts[pi]).normalized()
			var v: = (pts[(i + 1) % n] - p).normalized()
			var turn: = acos(clampf(u.dot(v), -1.0, 1.0))
			if turn < 0.3 or turn > PI - 0.3:
				continue
			var lm: = p + (v - u).normalized() * (1.0 / cos(turn * 0.5))
			if (lm - p).dot(in_n) <= 0.0 or (lm - p).dot(out_n) <= 0.0:
				continue
			_beach_fan(root, p, - in_n, - out_n, land_y, bed)



static func _exposed_segments(rects: Array, shores: Array) -> Array:
	var segs: Array = []
	for i in rects.size():
		var rect: Rect2 = rects[i]
		var others: Array = rects.slice(0, i) + rects.slice(i + 1)
		var sh: Dictionary = shores[i]
		for side in WaterDef.SIDES:
			for iv: Vector2 in WaterDef.exposed(rect, side, others):
				var seg: = _side_segment(rect, side, iv.x, iv.y)
				var kind: = String(sh.get(side, ""))
				seg["kind"] = kind if kind == "bank" or kind == "open" else "beach"
				segs.append(seg)
	return segs




static func _boundary_loops(rects: Array, shores: Array) -> Array:
	var segs: = _exposed_segments(rects, shores)
	var used: Array = []
	used.resize(segs.size())
	used.fill(false)
	var loops: Array = []
	for i in segs.size():
		if used[i]:
			continue
		var pts: = PackedVector2Array()
		var nrm: = PackedVector2Array()
		var kinds: = PackedStringArray()
		var cur: = i
		var guard: = 0
		while cur != -1 and not used[cur] and guard < segs.size() + 2:
			guard += 1
			used[cur] = true
			var s: Dictionary = segs[cur]
			pts.append(s.a)
			nrm.append(s.n)
			kinds.append(s.kind)
			var next: = -1
			for j in segs.size():
				if used[j]:
					continue
				if (segs[j].a as Vector2).distance_to(s.b) < 0.02:
					next = j
					break
			if next == -1:
				pts.append(s.b)
				nrm.append(s.n)
				kinds.append(s.kind)
				break
			cur = next
		if pts.size() >= 2 and pts[0].distance_to(pts[pts.size() - 1]) < 0.02:
			pts.remove_at(pts.size() - 1)
			nrm.remove_at(nrm.size() - 1)
			kinds.remove_at(kinds.size() - 1)
		loops.append({"points": pts, "normals": nrm, "kinds": kinds})
	return loops




static func _side_segment(rect: Rect2, side: String, a: float, b: float) -> Dictionary:
	match side:
		"n": return {"a": Vector2(a, rect.position.y), "b": Vector2(b, rect.position.y), "n": Vector2(0, 1)}
		"s": return {"a": Vector2(b, rect.end.y), "b": Vector2(a, rect.end.y), "n": Vector2(0, -1)}
		"e": return {"a": Vector2(rect.end.x, a), "b": Vector2(rect.end.x, b), "n": Vector2(-1, 0)}
		"w": return {"a": Vector2(rect.position.x, b), "b": Vector2(rect.position.x, a), "n": Vector2(1, 0)}
	return {}




static func _water_body(root: Node3D, rects: Array, level: float, shores: Array, sdf: Texture2D = null, sdf_bounds: = Vector4.ZERO) -> void :
	var mat: = (WATER_MAT as ShaderMaterial).duplicate() as ShaderMaterial
	var margin: = float(mat.get_shader_parameter("margin"))
	var n: = mini(rects.size(), 32)
	var br: = PackedVector4Array()
	br.resize(n)
	for i in n:
		var r: Rect2 = rects[i]
		br[i] = Vector4(r.get_center().x, r.get_center().y, r.size.x * 0.5, r.size.y * 0.5)
	var segs: = _exposed_segments(rects, shores)
	var ns: = mini(segs.size(), 128)
	var sa: = PackedVector4Array()
	var sb: = PackedVector4Array()
	sa.resize(ns)
	sb.resize(ns)
	for i in ns:
		var s: Dictionary = segs[i]
		sa[i] = Vector4((s.a as Vector2).x, (s.a as Vector2).y, 0.0 if WaterDef.banklike(s.kind) else 1.0, 0.0)
		sb[i] = Vector4((s.b as Vector2).x, (s.b as Vector2).y, 0.0, 0.0)
	mat.set_shader_parameter("body_rects", br)
	mat.set_shader_parameter("body_seg_a", sa)
	mat.set_shader_parameter("body_seg_b", sb)
	mat.set_shader_parameter("body_seg_count", ns)
	mat.set_shader_parameter("body_count", n)
	if sdf != null:
		mat.set_shader_parameter("use_body_sdf", true)
		mat.set_shader_parameter("body_sdf", sdf)
		mat.set_shader_parameter("body_sdf_bounds", sdf_bounds)



	var surfaces: Array = Water.draw_rects({"rects": rects})
	if rects.size() > 8:


		var bounds: Rect2 = rects[0]
		for rect: Rect2 in rects: bounds = bounds.merge(rect)
		surfaces = [bounds]
	for r: Rect2 in surfaces:
		var mi: = MeshInstance3D.new()
		var pm: = PlaneMesh.new()
		pm.size = r.size + Vector2(margin, margin) * 2.0
		mi.mesh = pm
		mi.material_override = mat
		mi.position = Vector3(r.get_center().x, level, r.get_center().y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		mi.set_instance_shader_parameter("centre", r.get_center())
		mi.set_instance_shader_parameter("half_size", r.size * 0.5)
		mi.set_instance_shader_parameter("beach_edges", Vector4.ONE)




static func _wall_body(root: Node3D, rects: Array, shores: Array, level: float, 
		bridges: Array = []) -> void :
	for s: Dictionary in _exposed_segments(rects, shores):
		if s.kind == "open":
			continue
		var a: Vector2 = s.a
		var b: Vector2 = s.b
		var horiz: = absf(a.y - b.y) < 0.01
		var lo: = minf(a.x, b.x) if horiz else minf(a.y, b.y)
		var hi: = maxf(a.x, b.x) if horiz else maxf(a.y, b.y)
		if hi - lo < 0.01:
			continue
		var spans: Array = [[lo, hi]]
		for br: Rect2 in bridges:
			if horiz:
				if br.position.y <= a.y + 0.01 and br.end.y >= a.y - 0.01:
					spans = _subtract_1d(spans, maxf(br.position.x, lo), minf(br.end.x, hi))
			else:
				if br.position.x <= a.x + 0.01 and br.end.x >= a.x - 0.01:
					spans = _subtract_1d(spans, maxf(br.position.y, lo), minf(br.end.y, hi))
		for sp: Array in spans:
			var l: = float(sp[0])
			var h: = float(sp[1])
			if h - l < 0.01:
				continue
			var body: = StaticBody3D.new()
			body.collision_layer = WATER_LAYER
			body.collision_mask = 0
			var cs: = CollisionShape3D.new()
			var bs: = BoxShape3D.new()
			if horiz:
				bs.size = Vector3(h - l, 3.0, 0.2)
				body.position = Vector3((l + h) * 0.5, level + 1.5, a.y)
			else:
				bs.size = Vector3(0.2, 3.0, h - l)
				body.position = Vector3(a.x, level + 1.5, (l + h) * 0.5)
			cs.shape = bs
			body.add_child(cs)
			root.add_child(body)



static func _subtract_1d(spans: Array, x: float, y: float) -> Array:
	var out: Array = []
	for s: Array in spans:
		var a: = float(s[0])
		var b: = float(s[1])
		if y <= a or x >= b:
			out.append([a, b])
			continue
		if x > a:
			out.append([a, x])
		if y < b:
			out.append([y, b])
	return out



static func _subtract(rects: Array, hole: Rect2) -> Array:
	var out: Array = []
	for r: Rect2 in rects:
		if not r.intersects(hole):
			out.append(r)
			continue
		var i: = r.intersection(hole)
		if i.position.y > r.position.y:
			out.append(Rect2(r.position.x, r.position.y, r.size.x, i.position.y - r.position.y))
		if i.end.y < r.end.y:
			out.append(Rect2(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y))
		if i.position.x > r.position.x:
			out.append(Rect2(r.position.x, i.position.y, i.position.x - r.position.x, i.size.y))
		if i.end.x < r.end.x:
			out.append(Rect2(i.end.x, i.position.y, r.end.x - i.end.x, i.size.y))
	return out




static func _ground(root: Node3D, center: Vector2, size: Vector2, top_y: float, 
		thickness: float) -> void :
	var body: = StaticBody3D.new()
	body.collision_layer = GROUND_LAYER
	body.collision_mask = 0
	var cs: = CollisionShape3D.new()
	var bs: = BoxShape3D.new()
	bs.size = Vector3(size.x, thickness, size.y)
	cs.shape = bs
	body.add_child(cs)
	var top: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = size
	top.mesh = pm
	top.material_override = _ground_mat()
	top.position = Vector3(0.0, thickness * 0.5 + 0.002, 0.0)
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(top)
	body.position = Vector3(center.x, top_y - thickness * 0.5, center.y)
	root.add_child(body)



static func _box(root: Node3D, center: Vector2, size: Vector2, top_y: float, thickness: float, 
		mat: Material, shadow: bool) -> void :
	var body: = StaticBody3D.new()
	body.collision_layer = GROUND_LAYER
	body.collision_mask = 0
	var cs: = CollisionShape3D.new()
	var bs: = BoxShape3D.new()
	bs.size = Vector3(size.x, thickness, size.y)
	cs.shape = bs
	body.add_child(cs)
	var mi: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = bs.size
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	body.position = Vector3(center.x, top_y - thickness * 0.5, center.y)
	root.add_child(body)








static func _corner_top(x: float, z: float, rect: Rect2, shores: Dictionary, 
		land_y: float, bed: float) -> float:
	var cr: = minf(CORNER, minf(rect.size.x, rect.size.y) * 0.25)
	var t: = 0.0
	for side in WaterDef.SIDES:
		if shores.get(side, "") == "bank":
			continue
		var d: = 0.0
		match side:
			"e": d = rect.end.x - x
			"w": d = x - rect.position.x
			"s": d = rect.end.y - z
			"n": d = z - rect.position.y
		if d < cr and d > - cr:
			t = maxf(t, 1.0 - clampf(d / cr, 0.0, 1.0))
	return lerpf(land_y, bed, t)


static func _bank(root: Node3D, line: Dictionary, top: Callable, base_y: float, seed: int) -> void :
	var pts: PackedVector2Array = line.points
	var nrm: = PackedVector2Array()
	for n in (line.normals as PackedVector2Array):
		nrm.append( - n)
	var base: = func(_x: float, _z: float) -> float: return base_y
	var mi: = MeshInstance3D.new()
	mi.mesh = CliffWall.build(pts, nrm, bool(line.closed), top, base, seed)
	mi.material_override = bank_material if bank_material != null else CliffWall.material()
	root.add_child(mi)
	root.add_child(GrassLip.build(pts, nrm, top, seed + 100))





static func _ramp_seg(root: Node3D, a: Vector2, b: Vector2, n: Vector2, land_y: float, 
		bed: float, ext_a: float, ext_b: float) -> void :
	var dir: = (b - a).normalized()
	var mid: = (a + b) * 0.5
	var out: = - n
	var start: = Vector3(mid.x, bed, mid.y)
	var end: = Vector3(mid.x + out.x * RAMP_LEN, land_y, mid.y + out.y * RAMP_LEN)
	var run: = end - start
	var x_axis: = run.normalized()
	var z_axis: = Vector3( - run.z, 0.0, run.x).normalized()
	if z_axis.length() < 0.01:
		z_axis = Vector3.RIGHT
	var y_axis: = z_axis.cross(x_axis).normalized()
	if y_axis.y < 0.0:
		z_axis = - z_axis
		y_axis = z_axis.cross(x_axis).normalized()
	var basis: = Basis(x_axis, y_axis, z_axis)
	var half_width: = a.distance_to(b) * 0.5 + (ext_a + ext_b) * 0.5
	var size: = Vector3(run.length(), RAMP_THICKNESS, half_width * 2.0)
	var body: = StaticBody3D.new()
	body.collision_layer = GROUND_LAYER
	body.collision_mask = 0
	var shift: = Vector3(dir.x, 0.0, dir.y) * ((ext_b - ext_a) * 0.5)
	body.transform = Transform3D(basis, start + run * 0.5 - y_axis * (RAMP_THICKNESS * 0.5) + shift)
	var cs: = CollisionShape3D.new()
	var bs: = BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	var mi: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _sand_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	root.add_child(body)






static func _ramp_cheek(root: Node3D, end: Vector2, out: Vector2, side_dir: Vector2, 
		land_y: float, base_y: float, bed: float, seed: int) -> void :
	var pts: = PackedVector2Array()
	var nrm: = PackedVector2Array()
	var steps: = maxi(int(ceil((RAMP_LEN + CORNER) / 0.25)), 1)
	for i in steps + 1:
		var t: = lerpf(0.0, RAMP_LEN, float(i) / steps)
		pts.append(end + out * t)
		nrm.append(side_dir)
	var top: = func(x: float, z: float) -> float:
		var t: = (Vector2(x, z) - end).dot(out)
		return lerpf(bed, land_y, clampf(t / RAMP_LEN, 0.0, 1.0))
	var base: = func(_x: float, _z: float) -> float: return base_y
	var mi: = MeshInstance3D.new()
	mi.mesh = CliffWall.build(pts, nrm, false, top, base, seed)
	mi.material_override = bank_material if bank_material != null else CliffWall.material()
	root.add_child(mi)



static func _water(root: Node3D, rect: Rect2, level: float, shores: Dictionary) -> void :
	var mat: = (WATER_MAT as ShaderMaterial).duplicate() as ShaderMaterial
	var margin: = float(mat.get_shader_parameter("margin"))
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = rect.size + Vector2(margin, margin) * 2.0
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3(rect.get_center().x, level, rect.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.set_instance_shader_parameter("centre", rect.get_center())
	mi.set_instance_shader_parameter("half_size", rect.size * 0.5)
	mi.set_instance_shader_parameter("beach_edges", _beach_edges(shores))



static func _beach_edges(shores: Dictionary) -> Vector4:
	var e: = Vector4.ONE
	if WaterDef.banklike(shores.get("w", "")):
		e.x = 0.0
	if WaterDef.banklike(shores.get("e", "")):
		e.y = 0.0
	if WaterDef.banklike(shores.get("n", "")):
		e.z = 0.0
	if WaterDef.banklike(shores.get("s", "")):
		e.w = 0.0
	return e




static func _wall(root: Node3D, rect: Rect2, level: float, bridges: Array = []) -> void :
	var strips: Array = [rect]
	for b in bridges:
		strips = _subtract(strips, b)
	for s: Rect2 in strips:
		if s.size.x <= 0.01 or s.size.y <= 0.01:
			continue
		var body: = StaticBody3D.new()
		body.collision_layer = WATER_LAYER
		body.collision_mask = 0
		body.position = Vector3(s.get_center().x, level + 1.5, s.get_center().y)
		var cs: = CollisionShape3D.new()
		var bs: = BoxShape3D.new()
		bs.size = Vector3(s.size.x, 3.0, s.size.y)
		cs.shape = bs
		body.add_child(cs)
		root.add_child(body)



static func _ground_mat() -> ShaderMaterial:
	var gm: = ShaderMaterial.new()
	gm.shader = GROUND_SHADER
	gm.set_shader_parameter("albedo_tex", TEX_GRASS)
	return gm



static func _sand_mat() -> ShaderMaterial:
	var sm: = ShaderMaterial.new()
	sm.shader = GROUND_SHADER
	sm.set_shader_parameter("albedo_tex", TEX_SAND)
	sm.set_shader_parameter("tiles_per_meter", 0.625)
	sm.set_shader_parameter("tint_a", Vector3(1.0, 1.0, 1.0))
	sm.set_shader_parameter("tint_b", Vector3(0.95, 0.93, 0.9))
	sm.set_shader_parameter("tint_c", Vector3(1.04, 1.03, 1.0))
	return sm


static func _plain(col: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	return m
