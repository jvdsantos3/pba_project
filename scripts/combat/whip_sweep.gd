extends RefCounted






const DEFAULTS: = {"sweep_ms": 400.0, "lag_ms": 60.0, "trail": 0.48, "return_ms": 340.0, "hold_ms": 60.0}


const ARCS: = [
	{"layer": "back", "th0": 32.0, "th1": -14.0, "over": 1.06}, 
	{"layer": "front", "th0": -72.0, "th1": 22.0, "over": 1.06}, 
	{"layer": "back", "th0": -80.0, "th1": 18.0, "over": 1.05}, 
	{"layer": "front", "th0": 40.0, "th1": -10.0, "over": 1.06}, 
]



static func config(vcfg: Dictionary) -> Dictionary:
	var c: = DEFAULTS.duplicate()
	for k in DEFAULTS:
		if vcfg.has(k):
			c[k] = float(vcfg[k])
	return c



static func arc(cfg: Dictionary, k: int) -> Dictionary:
	var list: Array = cfg.get("arcs", ARCS)
	return list[posmod(k, list.size())]



static func timeline(cfg: Dictionary, k: int) -> Dictionary:
	var start: = float(cfg.lag_ms) * k
	return {"start": start, "end": start + float(cfg.sweep_ms) + float(cfg.hold_ms) + float(cfg.return_ms)}




static func point(a: Dictionary, u: float, bulb: Vector3, aim: Vector3, tgt: Vector3) -> Dictionary:
	var e: = clampf(u, 0.0, 1.0)
	var sm: = e * e * (3.0 - 2.0 * e)
	var th: = deg_to_rad(lerpf(float(a.th0), float(a.th1), sm))
	var dist: = bulb.distance_to(tgt)
	var r: = minf(1.0, e * 2.2) * dist * float(a.over)
	return {"pos": bulb + aim * (cos(th) * r) + Vector3.UP * ( - sin(th) * r), "th": th, "r": r}




static func body_point(a: Dictionary, u: float, q: float, trail: float, bulb: Vector3, aim: Vector3, tgt: Vector3) -> Vector3:
	var tip: = point(a, u, bulb, aim, tgt)
	var lagged: = point(a, maxf(0.0, u - (1.0 - q) * trail), bulb, aim, tgt)
	var th: float = lagged.th
	var r: float = float(tip.r) * q
	return bulb + aim * (cos(th) * r) + Vector3.UP * ( - sin(th) * r)




static func hit_u(a: Dictionary, bulb: Vector3, aim: Vector3, tgt: Vector3, radius: float) -> float:
	var best: = 1.0
	var best_d: = INF
	for i in 401:
		var u: = float(i) / 400.0
		var d: float = (point(a, u, bulb, aim, tgt).pos as Vector3).distance_to(tgt)
		if d < radius:
			return u
		if d < best_d:
			best_d = d
			best = u
	return best
