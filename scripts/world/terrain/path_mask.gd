extends RefCounted
const RoundRim: = preload("res://scripts/world/terrain/round_rim.gd")












const SHADER: = preload("res://shaders/path_organic.gdshader")
const WaterShore: = preload("res://scripts/world/water_shore.gd")

const MASK_DIR: = "res://data/masks"
const PX_PER_M: = 4.0
const MARGIN: = 1.5
const WARP: = 0.35
const SOFT: = 0.5
const LIFT: = 0.012


const INSET_SLOPE: = 2.8




static func inset_rect(p: Dictionary, s: Dictionary, base: float) -> Rect2:
	var r: Array = p.rect
	var x0: = float(r[0])
	var z0: = float(r[1])
	var x1: = x0 + float(r[2])
	var z1: = z0 + float(r[3])
	var depth: = float(s.get("width", 3.0))
	var side: = String(s.side)
	var from: = String(s.get("from", "w"))
	var run: = maxf(float(p.h) - base, 0.0) * INSET_SLOPE
	if side == "n" or side == "s":
		return Rect2(x0 if from == "w" else x1 - run, z0 if side == "n" else z1 - depth, run, depth)
	return Rect2(x0 if side == "w" else x1 - depth, z0 if from == "n" else z1 - run, depth, run)



static func inset_probe(p: Dictionary, s: Dictionary) -> Vector2:
	var r: Array = p.rect
	var x0: = float(r[0])
	var z0: = float(r[1])
	var x1: = x0 + float(r[2])
	var z1: = z0 + float(r[3])
	var depth: = float(s.get("width", 3.0))
	var side: = String(s.side)
	var from: = String(s.get("from", "w"))
	if side == "n" or side == "s":
		return Vector2(x0 - 0.5 if from == "w" else x1 + 0.5, 
			z0 + depth / 2.0 if side == "n" else z1 - depth / 2.0)
	return Vector2(x0 + depth / 2.0 if side == "w" else x1 - depth / 2.0, 
		z0 - 0.5 if from == "n" else z1 + 0.5)



static func inset_along(p: Dictionary, s: Dictionary, x: float, z: float, base: float) -> float:
	var rect: = inset_rect(p, s, base)
	if x < rect.position.x - 0.001 or x > rect.end.x + 0.001 or z < rect.position.y - 0.001 or z > rect.end.y + 0.001:
		return -1.0
	var side: = String(s.side)
	var from: = String(s.get("from", "w"))
	if side == "n" or side == "s":
		return x - rect.position.x if from == "w" else rect.end.x - x
	return z - rect.position.y if from == "n" else rect.end.y - z



static func inset_height(p: Dictionary, s: Dictionary, x: float, z: float, base: float) -> float:
	var along: = inset_along(p, s, x, z, base)
	if along < 0.0:
		return -1.0
	var rise: = float(p.h) - base
	if rise <= 0.0:
		return base
	return base + rise * clampf(along / (rise * INSET_SLOPE), 0.0, 1.0)



static func beveled_height(p: Dictionary, x: float, z: float) -> float:
	var r: Array = p.rect
	var outside: = maxf(maxf(float(r[0]) - x, 0.0), x - float(r[0] + r[2])) + maxf(maxf(float(r[1]) - z, 0.0), z - float(r[1] + r[3]))
	return float(p.h) * maxf(0.0, 1.0 - outside / float(p.bevel))



static func grass_ramp_height(p: Dictionary, x: float, z: float) -> float:
	var r: Array = p.rect
	var result: = 0.0
	for s in p.get("ramps", []):
		if s.get("surface", "") != "grass" or s.get("inset", false): continue
		var side: = String(s.side)
		var out: Vector2 = {"n": Vector2(0, -1), "s": Vector2(0, 1), "w": Vector2(-1, 0), "e": Vector2(1, 0)}[side]
		var edge: Vector2 = {"n": Vector2(s.at, r[1]), "s": Vector2(s.at, r[1] + r[3]), "w": Vector2(r[0], s.at), "e": Vector2(r[0] + r[2], s.at)}[side]
		var delta: = Vector2(x, z) - edge
		var along: = delta.dot(out)
		var across: = absf(delta.cross(out))
		var base: = float(s.get("base", 0.0))
		var rise: = float(p.h) - base
		var run: = rise * INSET_SLOPE
		if run > 0.0 and along >= 0.0 and along <= run and across <= float(s.width) * 0.5:
			result = maxf(result, base + rise * (1.0 - along / run))
	return result


static func _height_excluding(plateaus: Array, skip: Dictionary, at: Vector2) -> float:
	var h: = 0.0
	for q in plateaus:
		if q == skip:
			continue
		if float(q.get("bevel", 0.0)) > 0.0:
			h = maxf(h, beveled_height(q, at.x, at.y))
			continue
		var r: Array = q.rect
		if at.x >= r[0] and at.x <= r[0] + r[2] and at.y >= r[1] and at.y <= r[1] + r[3]:
			h = maxf(h, float(q.h))
	return h





static func height_at(data: Dictionary, x: float, z: float) -> float:
	var plateaus: Array = data.get("plateaus", [])
	var h: = 0.0
	for p in plateaus:
		if p.has("round_rim"):
			h = maxf(h, RoundRim.height_at(p, x, z))
			continue
		h = maxf(h, grass_ramp_height(p, x, z))
		if float(p.get("bevel", 0.0)) > 0.0:
			h = maxf(h, beveled_height(p, x, z))
			continue
		var r: Array = p.rect
		if x >= r[0] and x <= r[0] + r[2] and z >= r[1] and z <= r[1] + r[3]:
			var surf: = float(p.h)
			for s in p.get("ramps", []):
				if not bool(s.get("inset", false)):
					continue
				var base: = _height_excluding(plateaus, p, inset_probe(p, s))
				var sh: = inset_height(p, s, x, z, base)
				if sh >= 0.0:
					surf = minf(surf, sh)
			h = maxf(h, surf)
	return h



static func mask_file(zone_id: String, i: int, dir: = MASK_DIR) -> String:
	return "%s/%s_path_%d.png" % [dir, zone_id, i]




static func load_mask(path: String) -> Image:
	if _warm.has(path):
		var ready: Image = _warm[path]
		_warm.erase(path)
		return ready
	return decode(path)



static var _warm: = {}


static func warm(images: Dictionary) -> void :
	_warm.merge(images, true)



static func decode(path: String) -> Image:
	var bytes: = FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	var img: = Image.new()
	if img.load_png_from_buffer(bytes) != OK:
		return null
	return img





static func paving_entries(data: Dictionary) -> Array:
	var out: Array = []
	var seen: = {}
	for p in data.get("paving", []):
		var r: Array = p.get("rect", [])
		if r.size() != 4:
			continue
		out.append({"rect": r, "tex": String(p.get("tex", "slabs")), "explicit": true, 
			"round_radius": float(p.get("round_radius", 0.0))})
		seen[str(r)] = true
	var street: = String(data.get("look", {}).get("street_paving", ""))
	if street != "":
		for r in data.get("paths", []):
			if not seen.has(str(r)):
				out.append({"rect": r, "tex": street, "explicit": false})
	return out




static func paving_surfaces(data: Dictionary) -> Array:
	var entries: = paving_entries(data)
	entries.reverse()
	var out: Array = []
	for explicit in [true, false]:
		for e in entries:
			if e.explicit != explicit:
				continue
			var r: Array = e.rect
			var height: = height_at(data, r[0] + r[2] / 2.0, r[1] + r[3] / 2.0)
			var pieces: = [Rect2(r[0], r[1], r[2], r[3])]
			for placed in out:
				if not is_equal_approx(height, placed.height):
					continue
				var next: Array = []
				for piece: Rect2 in pieces:
					var cut: = piece.intersection(placed.bounds)
					if not cut.has_area():
						next.append(piece)
						continue

					for strip in [
						Rect2(piece.position, Vector2(piece.size.x, cut.position.y - piece.position.y)), 
						Rect2(piece.position.x, cut.end.y, piece.size.x, piece.end.y - cut.end.y), 
						Rect2(piece.position.x, cut.position.y, cut.position.x - piece.position.x, cut.size.y), 
						Rect2(cut.end.x, cut.position.y, piece.end.x - cut.end.x, cut.size.y)]:
						if strip.has_area():
							next.append(strip)
				pieces = next
			for piece: Rect2 in pieces:
				out.append({"bounds": piece, "height": height, "tex": e.tex, 
					"round_radius": e.get("round_radius", 0.0), "shape_rect": r})
	return out




static func urban_covered(data: Dictionary, r: Array) -> bool:
	var left: Array = [Rect2(r[0], r[1], r[2], r[3])]
	for p in data.get("paving", []):
		if p.get("urban_generated", false) and p.get("rect", []).size() == 4:
			var pr: Array = p.rect
			left = WaterShore.minus(left, Rect2(pr[0], pr[1], pr[2], pr[3]).grow(0.001))
	return left.all( func(s: Rect2) -> bool: return s.size.x <= 0.01 or s.size.y <= 0.01)





static func dirt_paths(data: Dictionary) -> Array:
	var paved: = {}
	for p in paving_entries(data):
		paved[str(p.rect)] = true
	var bridges: Array = []
	for b in data.get("bridges", []):
		var br: Array = b.get("rect", [])
		if br.size() >= 4:
			bridges.append(Rect2(br[0], br[1], br[2], br[3]))
	var out: Array = []
	for r in data.get("paths", []):
		if paved.has(str(r)) or urban_covered(data, r):
			continue
		var hit: = false
		for br: Rect2 in bridges:
			if br.intersects(Rect2(r[0], r[1], r[2], r[3])):
				hit = true
				break
		if not hit:
			out.append(r)
			continue
		var strips: Array = [Rect2(r[0], r[1], r[2], r[3])]
		for br: Rect2 in bridges:
			strips = WaterShore.minus(strips, br)
		for s: Rect2 in strips:
			if s.size.x > 0.01 and s.size.y > 0.01:
				out.append([s.position.x, s.position.y, s.size.x, s.size.y])
	return out


static func levels(paths: Array, height_at: Callable) -> Dictionary:
	var out: = {}
	for r in paths:
		var h: = snappedf(float(height_at.call(float(r[0]) + float(r[2]) / 2.0, float(r[1]) + float(r[3]) / 2.0)), 0.01)
		if not out.has(h):
			out[h] = []
		out[h].append(r)
	return out


static func bounds(rects: Array) -> Rect2:
	var b: = Rect2(rects[0][0], rects[0][1], rects[0][2], rects[0][3])
	for r in rects:
		b = b.merge(Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])))
	return b.grow(MARGIN)




const MASK_MS: = 4.0


static var _cache: = {}


static func mask(rects: Array, area: Rect2, seed: = 0, paved: Array = [], union_border: = false) -> Image:
	var key: = hash([rects, area, seed, paved, union_border])
	if _cache.has(key):
		return _cache[key]
	var w: = maxi(int(ceil(area.size.x * PX_PER_M)), 1)
	var h: = maxi(int(ceil(area.size.y * PX_PER_M)), 1)
	var img: = Image.create(w, h, false, Image.FORMAT_L8)
	var coarse: = FastNoiseLite.new()
	coarse.seed = seed
	coarse.frequency = 0.35
	var fine: = FastNoiseLite.new()
	fine.seed = seed + 7
	fine.frequency = 1.4


	var reach: = SOFT + WARP * 1.35 + 0.05
	var grown: Array[Rect2] = []
	var edges: = union_edges(rects) if union_border else PackedVector4Array()
	for r in rects:
		grown.append(Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])).grow(reach))



	var grown_paved: Array[Rect2] = []
	for r in paved:
		grown_paved.append(Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])).grow(reach))
	var mark: = Time.get_ticks_usec()
	for j in h:
		if Time.get_ticks_usec() - mark >= MASK_MS * 1000.0:
			mark = Time.get_ticks_usec()
			await (Engine.get_main_loop() as SceneTree).process_frame
		var z: = area.position.y + (j + 0.5) / PX_PER_M
		for i in w:
			var x: = area.position.x + (i + 0.5) / PX_PER_M
			var p: = Vector2(x, z)
			var near: = false
			for g in grown:
				if g.has_point(p):
					near = true
					break
			if not near:
				continue
			var d: = INF
			for r in rects:
				d = minf(d, _sd_rect(x, z, r))
			if union_border:
				var distance_squared: = INF
				for e in edges:
					var dx: = x - clampf(x, minf(e.x, e.z), maxf(e.x, e.z))
					var dz: = z - clampf(z, minf(e.y, e.w), maxf(e.y, e.w))
					distance_squared = minf(distance_squared, dx * dx + dz * dz)
				d = sqrt(distance_squared) * (-1.0 if d <= 0.0 else 1.0)
			d += coarse.get_noise_2d(x, z) * WARP + fine.get_noise_2d(x, z) * WARP * 0.35
			var v: = 1.0 - smoothstep( - SOFT * 0.5, SOFT * 0.5, d)
			if v > 0.0 and v < 1.0 and not paved.is_empty():
				var pv: = INF
				for g in grown_paved:
					if g.has_point(p):
						pv = 0.0
						break
				if pv == 0.0:
					pv = INF
					for r in paved:
						pv = minf(pv, _sd_rect(x, z, r))
					v *= 1.0 - smoothstep(-0.06, 0.06, pv)
			img.set_pixel(i, j, Color(v, v, v))
	_cache[key] = img
	return img




static func union_edges(rects: Array) -> PackedVector4Array:
	var edges: = PackedVector4Array()
	for r in rects:
		for side: Vector4 in [Vector4(0, r[1], r[0], r[0] + r[2]), Vector4(0, r[1] + r[3], r[0], r[0] + r[2]), 
			Vector4(1, r[0], r[1], r[1] + r[3]), Vector4(1, r[0] + r[2], r[1], r[1] + r[3])]:
			var sign_out: = -1.0 if side.y == float(r[1] if side.x == 0 else r[0]) else 1.0
			var fixed: = side.y + sign_out * 0.001
			var intervals: = [Vector2(side.z, side.w)]
			for other in rects:
				var low: = float(other[1] if side.x == 0 else other[0])
				var high: = low + float(other[3] if side.x == 0 else other[2])
				if fixed <= low or fixed >= high:
					continue
				var start: = float(other[0] if side.x == 0 else other[1])
				var end: = start + float(other[2] if side.x == 0 else other[3])
				var remaining: = []
				for interval: Vector2 in intervals:
					if end <= interval.x or start >= interval.y:
						remaining.append(interval)
					else:
						if start > interval.x:
							remaining.append(Vector2(interval.x, start))
						if end < interval.y:
							remaining.append(Vector2(end, interval.y))
				intervals = remaining
			for interval: Vector2 in intervals:
				edges.append(Vector4(interval.x, side.y, interval.y, side.y) if side.x == 0 else Vector4(side.y, interval.x, side.y, interval.y))
	return edges



static func _sd_rect(x: float, z: float, r: Array) -> float:
	var qx: float = absf(x - (float(r[0]) + float(r[2]) / 2.0)) - float(r[2]) / 2.0
	var qz: float = absf(z - (float(r[1]) + float(r[3]) / 2.0)) - float(r[3]) / 2.0
	return Vector2(maxf(qx, 0.0), maxf(qz, 0.0)).length() + minf(maxf(qx, qz), 0.0)



static func overlay(rects: Array, level: float, image: Image, tint: = Color.WHITE, mix: = 0.0, clip: = Rect2()) -> MeshInstance3D:
	var area: = bounds(rects)
	var mat: = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("mask_tex", ImageTexture.create_from_image(image))
	mat.set_shader_parameter("mask_origin", area.position)
	mat.set_shader_parameter("mask_size", area.size)
	mat.set_shader_parameter("path_tint", tint)
	mat.set_shader_parameter("path_mix", mix)


	var draw_area: = area.intersection(clip) if clip.has_area() else area
	var pm: = PlaneMesh.new()
	pm.size = draw_area.size
	var mi: = MeshInstance3D.new()
	mi.name = "PathLevel_%s" % str(level).replace(".", "_")
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3(draw_area.get_center().x, level + LIFT, draw_area.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
