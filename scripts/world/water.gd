extends RefCounted
class_name Water







const SHALLOW_WIDTH: = 1.2






const SIDES: = ["w", "e", "n", "s"]




static func banklike(kind: String) -> bool:
	return kind == "bank" or kind == "open"




enum Surface{GROUND, SHALLOW, DEEP}



const SWIM_SPEED: = 1.25
const WADE_SPEED: = 0.6
const FISH_LAND_SPEED: = 0.4

const FISH_LEASH: = 2.0



const OVERBOARD_SPEED: = 0.6
const OVERBOARD_KNOCK: = 1.5



const CLIMB_REACH: = 1.0



const DROWN_TYPES: = ["fire", "ground", "rock"]

const DROWN_TICK: = 2.0

const DROWN_FRACTION: = 16.0



static var WADE_SINK: = 0.22
static var SWIM_SINK: = 0.45



static func _depth(r: Rect2, x: float, z: float) -> float:
	var dx: = maxf(r.position.x - x, x - r.end.x)
	var dz: = maxf(r.position.y - z, z - r.end.y)
	if dx <= 0.0 and dz <= 0.0:
		return maxf(dx, dz)
	return Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()




static func bank_strip(r: Rect2, side: String) -> Rect2:
	match side:
		"w": return Rect2(r.position.x, r.position.y, SHALLOW_WIDTH, r.size.y)
		"e": return Rect2(r.end.x - SHALLOW_WIDTH, r.position.y, SHALLOW_WIDTH, r.size.y)
		"n": return Rect2(r.position.x, r.position.y, r.size.x, SHALLOW_WIDTH)
		"s": return Rect2(r.position.x, r.end.y - SHALLOW_WIDTH, r.size.x, SHALLOW_WIDTH)
	return Rect2()





static func bank_strips(r: Rect2, shores: Dictionary) -> Array:
	var out: Array = []
	for side in SIDES:
		if banklike(shores.get(side, "")):
			out.append(bank_strip(r, side))
	return out




const BODY_EPS: = 0.001


const HOLES_RAMP_LEN: = 3.0
const HOLES_RAMP_OVERLAP: = 1.0




const CORNER_HOLE: = 0.25





static var _banked_warned: = {}
static func body_shores(rects: Array, shores: Array, zone: = "") -> Array:
	if rects.size() <= 1:
		return shores
	var out: Array = []
	var sides: Array = []
	for sh: Dictionary in shores:
		var banked: = sh.duplicate()
		for side in SIDES:
			if not banklike(banked.get(side, "")):
				sides.append(side)
				banked[side] = "bank"
		out.append(banked)
	if not sides.is_empty():
		var key: = "%s|%s" % [zone, rects]
		if not _banked_warned.has(key):
			_banked_warned[key] = true

			if OS.is_debug_build():
				push_warning("[water] %s %s: multi-rect beach sides %s built as bank" % [zone, rects, sides])
	return out





static func bodies(entries: Array, zone: = "") -> Array:
	var levelled: Array = []
	for e in entries:
		if e is Dictionary and (e as Dictionary).has("level"):
			levelled.append(e)
	var used: Array = []
	used.resize(levelled.size())
	used.fill(false)
	var out: Array = []
	for i in levelled.size():
		if used[i]:
			continue
		var level: = float((levelled[i] as Dictionary).level)
		var rects: Array = [_entry_rect(levelled[i])]
		var shores: Array = [(levelled[i] as Dictionary).get("shores", {})]
		used[i] = true
		var queue: Array = [i]
		while not queue.is_empty():
			var a: int = queue.pop_back()
			var ra: = _entry_rect(levelled[a])
			for j in levelled.size():
				if used[j] or not is_equal_approx(float((levelled[j] as Dictionary).level), level):
					continue
				if ra.grow(BODY_EPS).intersects(_entry_rect(levelled[j])):
					used[j] = true
					rects.append(_entry_rect(levelled[j]))
					shores.append((levelled[j] as Dictionary).get("shores", {}))
					queue.append(j)
		out.append({"level": level, "rects": rects, "shores": body_shores(rects, shores, zone), 
			"corner_radius": float(levelled[i].get("corner_radius", 0.8))})
	return out


static func _entry_rect(e: Dictionary) -> Rect2:
	var r: Array = e.rect
	return Rect2(r[0], r[1], r[2], r[3])





static func exposed(rect: Rect2, side: String, others: Array) -> Array:
	var horizontal: = side == "n" or side == "s"
	var lo: = rect.position.x if horizontal else rect.position.y
	var hi: = rect.end.x if horizontal else rect.end.y
	var covs: Array = []
	for o in others:
		var oo: = o as Rect2
		if oo == rect:
			continue
		var a: = INF
		var b: = - INF
		match side:
			"e":
				if oo.position.x <= rect.end.x + BODY_EPS and oo.end.x >= rect.end.x + BODY_EPS:
					a = maxf(lo, oo.position.y)
					b = minf(hi, oo.end.y)
			"w":
				if oo.position.x <= rect.position.x - BODY_EPS and oo.end.x >= rect.position.x - BODY_EPS:
					a = maxf(lo, oo.position.y)
					b = minf(hi, oo.end.y)
			"s":
				if oo.position.y <= rect.end.y + BODY_EPS and oo.end.y >= rect.end.y + BODY_EPS:
					a = maxf(lo, oo.position.x)
					b = minf(hi, oo.end.x)
			"n":
				if oo.position.y <= rect.position.y - BODY_EPS and oo.end.y >= rect.position.y - BODY_EPS:
					a = maxf(lo, oo.position.x)
					b = minf(hi, oo.end.x)
		if b > a:
			covs.append(Vector2(a, b))
	return _complement(covs, lo, hi)



static func covered(rect: Rect2, side: String, others: Array) -> Array:
	var horizontal: = side == "n" or side == "s"
	var lo: = rect.position.x if horizontal else rect.position.y
	var hi: = rect.end.x if horizontal else rect.end.y
	var out: Array = []
	var cur: = lo
	for e: Vector2 in exposed(rect, side, others):
		if e.x > cur:
			out.append(Vector2(cur, e.x))
		cur = maxf(cur, e.y)
	if cur < hi:
		out.append(Vector2(cur, hi))
	return out



static func _complement(intervals: Array, lo: float, hi: float) -> Array:
	var merged: Array = intervals.duplicate()
	merged.sort_custom( func(x, y): return x.x < y.x)
	var out: Array = []
	var cur: = lo
	for c: Vector2 in merged:
		var a: = maxf(c.x, lo)
		var b: = minf(c.y, hi)
		if b <= cur:
			continue
		if a > cur:
			out.append(Vector2(cur, a))
		cur = maxf(cur, b)
	if cur < hi:
		out.append(Vector2(cur, hi))
	return out



static func side_strip(rect: Rect2, side: String, a: float, b: float) -> Rect2:
	match side:
		"w": return Rect2(rect.position.x, a, SHALLOW_WIDTH, b - a)
		"e": return Rect2(rect.end.x - SHALLOW_WIDTH, a, SHALLOW_WIDTH, b - a)
		"n": return Rect2(a, rect.position.y, b - a, SHALLOW_WIDTH)
		"s": return Rect2(a, rect.end.y - SHALLOW_WIDTH, b - a, SHALLOW_WIDTH)
	return Rect2()





static func body_strips(body: Dictionary) -> Array:
	var rects: Array = body.rects
	var shores: Array = body_shores(rects, body.shores)
	var out: Array = []
	for i in rects.size():
		var rect: Rect2 = rects[i]
		var others: Array = rects.slice(0, i) + rects.slice(i + 1)
		var sh: Dictionary = shores[i]
		for side in SIDES:
			if banklike(sh.get(side, "")):
				for iv: Vector2 in exposed(rect, side, others):
					out.append(side_strip(rect, side, iv.x, iv.y))
			for iv: Vector2 in covered(rect, side, others):
				out.append(side_strip(rect, side, iv.x, iv.y))
	return out




static func draw_rects(body: Dictionary) -> Array:
	var out: Array = []
	for rect: Rect2 in body.rects:
		var parts: Array = [rect]
		for prev: Rect2 in out:
			var keep: Array = []
			for p: Rect2 in parts:
				if not p.intersects(prev):
					keep.append(p)
					continue
				var i: = p.intersection(prev)
				if i.size.x <= 0.0 or i.size.y <= 0.0:
					keep.append(p)
					continue
				if i.position.y > p.position.y:
					keep.append(Rect2(p.position.x, p.position.y, p.size.x, i.position.y - p.position.y))
				if i.end.y < p.end.y:
					keep.append(Rect2(p.position.x, i.end.y, p.size.x, p.end.y - i.end.y))
				if i.position.x > p.position.x:
					keep.append(Rect2(p.position.x, i.position.y, i.position.x - p.position.x, i.size.y))
				if i.end.x < p.end.x:
					keep.append(Rect2(i.end.x, i.position.y, p.end.x - i.end.x, i.size.y))
			parts = keep
		out.append_array(parts)
	return out





static func body_holes(body: Dictionary) -> Array:
	var rects: Array = body.rects
	var shores: Array = body_shores(body.rects, body.shores)
	if rects.size() == 1:
		return [footprint(rects[0] as Rect2, shores[0] as Dictionary)]
	var out: Array = []
	for rect: Rect2 in rects:
		out.append(rect)
	out.append_array(_corner_holes(rects, shores, float(body.get("corner_radius", 0.8))))
	return out





static func _corner_holes(rects: Array, shores: Array, corner_radius: = 0.8) -> Array:
	var segs: Array = []
	for i in rects.size():
		var rect: Rect2 = rects[i]
		var others: Array = rects.slice(0, i) + rects.slice(i + 1)
		var sh: Dictionary = shores[i]
		for side in SIDES:
			for iv: Vector2 in exposed(rect, side, others):
				segs.append(_seg(rect, side, iv.x, iv.y, banklike(sh.get(side, ""))))
	var used: Array = []
	used.resize(segs.size())
	used.fill(false)
	var out: Array = []
	for i in segs.size():
		if used[i]:
			continue
		var loop: Array = []
		var cur: = i
		var guard: = 0
		while cur != -1 and not used[cur] and guard < segs.size() + 2:
			guard += 1
			used[cur] = true
			loop.append(segs[cur])
			var nxt: = -1
			for j in segs.size():
				if not used[j] and (segs[j].a as Vector2).distance_to(segs[cur].b) < 0.02:
					nxt = j
					break
			cur = nxt
		var m: = loop.size()
		if m < 3:
			continue
		for k in m:
			var prev: Dictionary = loop[k]
			var nxt: Dictionary = loop[(k + 1) % m]
			if not prev.bank or not nxt.bank:
				continue
			if (prev.b as Vector2).distance_to(nxt.a) > 0.02:
				continue
			var p: Vector2 = prev.b
			var u: Vector2 = ((prev.b as Vector2) - prev.a).normalized()
			var v: Vector2 = ((nxt.b as Vector2) - nxt.a).normalized()
			var turn: = acos(clampf(u.dot(v), -1.0, 1.0))
			if turn < 0.3:
				continue
			var lm: = p + (v - u).normalized() * (1.0 / cos(turn * 0.5))
			var convex: = (lm - p).dot(prev.n as Vector2) > 0.0 and (lm - p).dot(nxt.n as Vector2) > 0.0
			if convex:
				continue
			var far: = p + ( - (prev.n as Vector2) - (nxt.n as Vector2)) * minf(CORNER_HOLE, corner_radius * 0.3125)
			out.append(Rect2(minf(p.x, far.x), minf(p.y, far.y), absf(far.x - p.x), absf(far.y - p.y)))
	return out



static func _seg(rect: Rect2, side: String, a: float, b: float, bank: bool) -> Dictionary:
	match side:
		"n": return {"a": Vector2(a, rect.position.y), "b": Vector2(b, rect.position.y), "n": Vector2(0, 1), "bank": bank}
		"s": return {"a": Vector2(b, rect.end.y), "b": Vector2(a, rect.end.y), "n": Vector2(0, -1), "bank": bank}
		"e": return {"a": Vector2(rect.end.x, a), "b": Vector2(rect.end.x, b), "n": Vector2(-1, 0), "bank": bank}
		"w": return {"a": Vector2(rect.position.x, b), "b": Vector2(rect.position.x, a), "n": Vector2(1, 0), "bank": bank}
	return {}




static func ramp_rect(rect: Rect2, side: String, a: float, b: float) -> Rect2:
	var a0: = a - HOLES_RAMP_OVERLAP
	var b0: = b + HOLES_RAMP_OVERLAP
	match side:
		"e": return Rect2(rect.end.x, a0, HOLES_RAMP_LEN, b0 - a0)
		"w": return Rect2(rect.position.x - HOLES_RAMP_LEN, a0, HOLES_RAMP_LEN, b0 - a0)
		"s": return Rect2(a0, rect.end.y, b0 - a0, HOLES_RAMP_LEN)
		"n": return Rect2(a0, rect.position.y - HOLES_RAMP_LEN, b0 - a0, HOLES_RAMP_LEN)
	return Rect2()




static func footprint(rect: Rect2, shores: Dictionary) -> Rect2:
	var hole: = rect
	if not banklike(shores.get("w", "")):
		hole.position.x -= HOLES_RAMP_LEN
		hole.size.x += HOLES_RAMP_LEN
	if not banklike(shores.get("e", "")):
		hole.size.x += HOLES_RAMP_LEN
	if not banklike(shores.get("n", "")):
		hole.position.y -= HOLES_RAMP_LEN
		hole.size.y += HOLES_RAMP_LEN
	if not banklike(shores.get("s", "")):
		hole.size.y += HOLES_RAMP_LEN
	return hole






static func surface(rects: Array, x: float, z: float, banks: Array = []) -> int:
	var shallow: = false
	for r in rects:
		var d: = _depth(r, x, z)
		if d >= 0.0:
			continue
		if - d < SHALLOW_WIDTH:
			var bank: = false
			for b in banks:
				if (b as Rect2).has_point(Vector2(x, z)):
					bank = true
					break
			if bank:
				return Surface.DEEP
			shallow = true
		else:
			return Surface.DEEP
	return Surface.SHALLOW if shallow else Surface.GROUND



static func distance_to_water(rects: Array, x: float, z: float) -> float:
	var best: = INF
	for r in rects:
		best = minf(best, maxf(_depth(r, x, z), 0.0))
	return 0.0 if best == INF else best





static func distance_to_beach(rects: Array, banks: Array, x: float, z: float) -> float:
	var best: = INF
	for r in rects:
		var p: = Vector2(clampf(x, r.position.x, r.end.x), clampf(z, r.position.y, r.end.y))
		var d: = p.distance_to(Vector2(x, z))
		if d >= best:
			continue
		if d > 0.0001:

			var inside: = p + (p - Vector2(x, z)).normalized() * 0.05
			var bank: = false
			for b in banks:
				if (b as Rect2).has_point(inside):
					bank = true
					break
			if bank:
				continue
		best = maxf(d, 0.0)
	return best




static func nearest_point(rects: Array, x: float, z: float, deep: = false) -> Vector2:
	var best: = Vector2.INF
	var best_d: = INF
	for r in rects:
		var p: = Vector2(clampf(x, r.position.x, r.end.x), clampf(z, r.position.y, r.end.y))
		var d: = p.distance_to(Vector2(x, z))
		if d < best_d:
			best_d = d
			best = r.get_center() if deep else p
	return best




static func nearest_point_inside(rects: Array, x: float, z: float, margin: = 0.8) -> Vector2:
	var best: = Vector2.INF
	var best_d: = INF
	for r in rects:



		var fit: = minf(r.size.x, r.size.y) * 0.5 - 0.05
		if fit <= 0.0:
			continue
		var m: = minf(margin, fit)
		var p: = Vector2(clampf(x, r.position.x + m, r.end.x - m), 
			clampf(z, r.position.y + m, r.end.y - m))
		var d: = p.distance_to(Vector2(x, z))
		if d < best_d:
			best_d = d
			best = p
	return best





static func nearest_ground(rects: Array, x: float, z: float, margin: = 0.5) -> Vector2:
	var p: = Vector2(x, z)
	if surface(rects, x, z) == Surface.GROUND:
		return p
	var best: = p
	var best_d: = INF
	for r in rects:
		if _depth(r, x, z) >= 0.0:
			continue

		var cands: = [
			Vector2(r.position.x - margin, clampf(z, r.position.y, r.end.y)), 
			Vector2(r.end.x + margin, clampf(z, r.position.y, r.end.y)), 
			Vector2(clampf(x, r.position.x, r.end.x), r.position.y - margin), 
			Vector2(clampf(x, r.position.x, r.end.x), r.end.y + margin), 
		]
		for c in cands:
			var cv: Vector2 = c
			if surface(rects, cv.x, cv.y) != Surface.GROUND:
				continue
			var d: float = cv.distance_to(p)
			if d < best_d:
				best_d = d
				best = c
	return best
