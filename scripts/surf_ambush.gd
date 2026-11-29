extends RefCounted







const MAX_DIST: = 40.0
const EXCLUDED: = ["Magikarp"]





static func zone_for(zones: Array, p: Vector2) -> Dictionary:
	var best: = {}
	var best_d: = MAX_DIST
	for z in zones:
		if String(z.get("mode", "")) != "swim":
			continue
		var d: = _dist(z, p)
		if d <= 0.0:
			return z
		if d < best_d:
			best_d = d
			best = z
	return best


static func _dist(z: Dictionary, p: Vector2) -> float:
	var c: Vector2 = z.pos
	var size: Vector2 = z.get("size", Vector2.ZERO)
	if size == Vector2.ZERO:
		return maxf(c.distance_to(p) - float(z.get("radius", 8.0)), 0.0)
	var q: = (p - c).abs() - size * 0.5
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()




static func pool(entries: Array, ctx: Dictionary, enc) -> Array:
	var out: Array = []
	for e in entries:
		if String(e.get("mode", "both")) != "swim" or EXCLUDED.has(String(e.get("species", ""))):
			continue
		if enc.eligible(e, ctx):
			out.append(e)
	return out





static func cave_zone_for(zones: Array, p: Vector2) -> Dictionary:
	for z in zones:
		var m: = String(z.get("mode", ""))
		if m != "swim" and m != "water" and _dist(z, p) <= 0.0:
			return z
	return {}



static func cave_pool(entries: Array, ctx: Dictionary, enc) -> Array:
	var out: Array = []
	for e in entries:
		var m: = String(e.get("mode", "both"))
		if (m == "visible" or m == "both") and enc.eligible(e, ctx):
			out.append(e)
	return out
