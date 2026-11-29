extends RefCounted










const POI_REACH: = 14.0
const NEAR_RANGE: = 10.0
const SLOT_SPACING: = 1.3
const RING_PAD: = 0.8
const BANK_STEP: = 1.5
const BANK_MARGIN: = 0.5

const TOP_Y: = {"rock": 0.7, "stump": 0.5, "log": 0.6, "pond": 0.0, "tree": 0.0}



class SlotBook:
	var held: = {}

	func claim(key: String, holder: int) -> bool:
		if key == "":
			return false
		var who: = int(held.get(key, 0))
		if who != 0 and who != holder:
			return false

		for k in held.keys():
			if int(held[k]) == holder and k != key:
				held.erase(k)
		held[key] = holder
		return true

	func release(key: String, holder: int) -> void :
		if int(held.get(key, 0)) == holder:
			held.erase(key)

	func release_all(holder: int) -> void :
		for k in held.keys():
			if int(held[k]) == holder:
				held.erase(k)

	func is_held(key: String) -> bool:
		return int(held.get(key, 0)) != 0

	func holder_of(key: String) -> int:
		return int(held.get(key, 0))


static var _book: SlotBook = null


static func book() -> SlotBook:
	if _book == null:
		_book = SlotBook.new()
	return _book




static func _v2(p) -> Vector2:
	return Vector2(float(p[0]), float(p[1]))



static func distance_to(poi: Dictionary, at: Vector2) -> float:
	if poi.has("rect"):
		var r: Array = poi.rect
		return _depth(Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])), at)
	return _v2(poi.get("pos", [0, 0])).distance_to(at)


static func _depth(r: Rect2, p: Vector2) -> float:
	var dx: = maxf(r.position.x - p.x, p.x - r.end.x)
	var dz: = maxf(r.position.y - p.y, p.y - r.end.y)
	if dx <= 0.0 and dz <= 0.0:
		return 0.0
	return Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()



static func in_reach(pois: Array, at: Vector2, reach: = POI_REACH) -> Array:
	var out: Array = []
	for p in pois:
		if p is Dictionary and distance_to(p, at) <= reach:
			out.append(p)
	return out



static func kinds(pois: Array) -> Array:
	var out: Array = []
	for p in pois:
		var k: = String(p.get("kind", ""))
		if k != "" and not out.has(k):
			out.append(k)
	return out



static func near_poi(pois: Array, at: Vector2, r: = NEAR_RANGE) -> bool:
	for p in pois:
		if distance_to(p, at) <= r:
			return true
	return false






static func prop_slots(poi: Dictionary) -> Array:
	var kind: = String(poi.get("kind", ""))
	if kind == "" or poi.has("rect"):
		return []
	var c: = _v2(poi.get("pos", [0, 0]))
	var radius: = float(poi.get("radius", 1.0))
	var ring: = radius + RING_PAD
	var n: = maxi(2, int(round(TAU * ring / SLOT_SPACING)))
	var out: Array = []
	for i in n:
		var a: = TAU * float(i) / float(n)
		var pos: = c + Vector2(cos(a), sin(a)) * ring
		out.append({"key": "%s#%d" % [String(poi.get("id", "poi")), i], "pos": pos, 
			"face": (c - pos).normalized(), "kind": kind, "poi": String(poi.get("id", "")), 
			"top": top_y(poi) if perches_on_top(kind) else 0.0, "ring": ring})
	return out




static func bank_slots(poi: Dictionary) -> Array:
	if not poi.has("rect"):
		return []
	var r: Array = poi.rect
	var rect: = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	var kind: = String(poi.get("kind", "pond"))
	var id: = String(poi.get("id", "pond"))
	var out: Array = []
	if poi.has("shore_points"):
		for i in poi.shore_points.size():
			var pos: = _v2(poi.shore_points[i])
			out.append({"key": "%s#shore%d" % [id, i], "pos": pos, 
				"face": (rect.get_center() - pos).normalized(), "kind": kind, "poi": id})
		return out
	var sides: = [
		["n", Vector2(0, -1), rect.position.y - BANK_MARGIN, rect.position.x, rect.end.x], 
		["s", Vector2(0, 1), rect.end.y + BANK_MARGIN, rect.position.x, rect.end.x], 
		["w", Vector2(-1, 0), rect.position.x - BANK_MARGIN, rect.position.y, rect.end.y], 
		["e", Vector2(1, 0), rect.end.x + BANK_MARGIN, rect.position.y, rect.end.y], 
	]
	for side in sides:
		var normal: Vector2 = side[1]
		var fixed: float = side[2]
		var lo: float = side[3]
		var hi: float = side[4]
		var span: = hi - lo
		var n: = maxi(1, int(round(span / BANK_STEP)))
		for i in n:
			var t: = lo + span * (float(i) + 0.5) / float(n)
			var pos: = Vector2(t, fixed) if normal.x == 0.0 else Vector2(fixed, t)
			out.append({"key": "%s#%s%d" % [id, side[0], i], "pos": pos, 
				"face": - normal, "kind": kind, "poi": id})
	return out



static func slots(poi: Dictionary) -> Array:
	return bank_slots(poi) if poi.has("rect") else prop_slots(poi)



static func all_slots(pois: Array) -> Array:
	var out: Array = []
	for p in pois:
		out.append_array(slots(p))
	return out



static func top_y(poi: Dictionary) -> float:
	if poi.has("perch_y"):
		return float(poi.perch_y)
	var kind: = String(poi.get("kind", ""))
	return float(TOP_Y.get(kind, 0.0)) * float(poi.get("radius", 1.0))



static func perches_on_top(kind: String) -> bool:
	return kind == "rock" or kind == "stump" or kind == "tree"






static func approach_point(poi: Dictionary, toward: Vector2) -> Vector2:
	if poi.has("rect"):
		var best: = Vector2.INF
		var best_d: = INF
		for s in bank_slots(poi):
			var d: float = (s.pos as Vector2).distance_to(toward)
			if d < best_d:
				best_d = d
				best = s.pos
		return best
	var c: = _v2(poi.get("pos", [0, 0]))
	var dir: = toward - c
	if dir.length() < 0.01:
		dir = Vector2(0, 1)
	return c + dir.normalized() * (float(poi.get("radius", 1.0)) + RING_PAD)



static func stop_route(poi: Dictionary, back: bool, wild_pois: Array) -> Array:
	var ids: Array = poi.get("stops", [])
	var by_id: = {}
	for p in wild_pois:
		if p is Dictionary:
			by_id[String(p.get("id", ""))] = p
	var out: Array = []
	for id in ids:
		var p = by_id.get(String(id), null)
		if p != null:
			out.append(p)
	if back:
		out.reverse()
	return out






static func patrol_plan(poi: Dictionary, back: bool, wild_pois: Array) -> Dictionary:
	if not poi.has("stops"):
		var out: Array = []
		for p in poi.get("points", []):
			out.append(Vector2(float(p[0]), float(p[1])))
		if back:
			out.reverse()
		return {"points": out, "stops": []}
	var stops: = stop_route(poi, back, wild_pois)
	var ponds: Array = []
	for q in wild_pois:
		if q is Dictionary and q.has("rect"):
			var rr: Array = q.rect
			ponds.append(Rect2(float(rr[0]), float(rr[1]), float(rr[2]), float(rr[3])))
	var pts: Array = []
	var at: Array = []
	for i in stops.size():
		var cur: Dictionary = stops[i]
		var from: Vector2 = Vector2.INF if pts.is_empty() else pts[pts.size() - 1]
		var p: Vector2
		if cur.has("rect") and from.is_finite():
			p = approach_point(cur, from)
		else:
			var next = stops[i + 1] if i + 1 < stops.size() else stops[maxi(0, i - 1)]
			p = approach_point(cur, _poi_center(next))
		if from.is_finite():
			for w in _detour(from, p, ponds):
				pts.append(w)
				at.append({})
		pts.append(p)
		at.append(cur)
	return {"points": pts, "stops": at}



static func patrol_route(poi: Dictionary, back: bool, wild_pois: Array) -> Array:
	return patrol_plan(poi, back, wild_pois).points


static func _poi_center(poi: Dictionary) -> Vector2:
	if poi.has("rect"):
		var r: Array = poi.rect
		return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])).get_center()
	return _v2(poi.get("pos", [0, 0]))


static func _seg_hits(a: Vector2, b: Vector2, r: Rect2) -> bool:
	for k in 33:
		if r.has_point(a.lerp(b, float(k) / 32.0)):
			return true
	return false





static func _detour(a: Vector2, b: Vector2, ponds: Array) -> Array:
	var out: Array = []
	var cur: = a
	for r in ponds:
		if not _seg_hits(cur, b, r):
			continue
		var g: Rect2 = (r as Rect2).grow(1.0)
		var best: = Vector2.INF
		var best_len: = INF
		for c in [g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)]:
			if _seg_hits(cur, c, r) or _seg_hits(c, b, r):
				continue
			var l: float = cur.distance_to(c) + c.distance_to(b)
			if l < best_len:
				best_len = l
				best = c
		if best.is_finite():
			out.append(best)
			cur = best
	return out
