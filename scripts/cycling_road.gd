extends RefCounted




const PATH: = "res://data/cycling_road.json"

static var _rects: Array = []
static var _loaded: = false


static func rects() -> Array:
	if not _loaded:
		_loaded = true
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			for r in d.get("rects", []):
				_rects.append(Rect2(r[0], r[1], r[2], r[3]))
	return _rects


static func contains(x: float, z: float) -> bool:
	var p: = Vector2(x, z)
	for r: Rect2 in rects():
		if r.has_point(p):
			return true
	return false
