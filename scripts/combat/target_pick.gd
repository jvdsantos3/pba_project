extends RefCounted






static func nearest(points: Array, radii: Array, tap: Vector2, min_reach: float) -> int:
	var best: = -1
	var best_d: = INF
	for i in points.size():
		var d: float = (points[i] as Vector2).distance_to(tap)
		if d <= maxf(float(radii[i]), min_reach) and d < best_d:
			best_d = d
			best = i
	return best



static func swipe_dir(delta: Vector2, min_px: float) -> int:
	if absf(delta.x) < min_px or absf(delta.x) < absf(delta.y) * 1.2:
		return 0
	return -1 if delta.x < 0.0 else 1
