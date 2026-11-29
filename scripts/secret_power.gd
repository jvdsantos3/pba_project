extends RefCounted

const Water: = preload("res://scripts/world/water.gd")

static func effect(move: Dictionary, environment: String) -> Dictionary:
	var effects: Dictionary = move.get("environment_effects", {})
	return effects.get(environment, effects.get("plain", {})).duplicate(true)

static func resolve(move: Dictionary, user: Node3D) -> Dictionary:
	var result: = move.duplicate(true)
	result["environment"] = environment_at(user)
	result["effect"] = effect(move, result.environment)
	return result

static func environment_at(user: Node3D) -> String:
	var tree: = user.get_tree()
	var scene: = tree.current_scene

	if user.has_meta("secret_power_environment"):
		return String(user.get_meta("secret_power_environment"))
	if scene != null and scene.has_meta("secret_power_environment"):
		return String(scene.get_meta("secret_power_environment"))
	var battle: = tree.root.get_node_or_null("Battle")
	if battle != null and (battle.online or battle.online_guest):
		return "link"
	var at: = user.global_position
	var transitions: = tree.root.get_node_or_null("Transitions")
	if transitions != null and transitions.surface_at(at.x, at.z) != Water.Surface.GROUND:
		return "water"

	if scene != null:
		for bucket in [scene] + scene.get_children():
			var room: = bucket.get_node_or_null("Room") as Node3D
			if room == null or room.get("size") == null:
				continue
			var size: Vector2 = room.size
			var local: = room.to_local(at)
			if absf(local.x) > size.x * 0.5 or absf(local.z) > size.y * 0.5:
				continue
			if room.has_meta("secret_power_environment"):
				return String(room.get_meta("secret_power_environment"))
			return "cave" if room.floor_band_texture != null or room.water_style == "cave" else "building"
	var map: Dictionary = {}
	var streamer: = tree.get_first_node_in_group("zone_streamer")
	if streamer != null:
		var zone_id: String = streamer._zone_at(at)
		var zone: Node = streamer.loaded.get(zone_id)
		var world: Node = zone.get_node_or_null("World") if is_instance_valid(zone) else null
		if world != null:
			map = world.data
		if map.has("secret_power_environment"):
			return String(map.secret_power_environment)
	var weather: = tree.get_first_node_in_group("weather")
	var cover: Dictionary = weather.coverage_at(at) if weather != null else {}
	if float(cover.get("snow", 0.0)) > 0.5:
		return "snow"
	for grass in tree.get_nodes_in_group("tall_grass"):
		var local: Vector3 = grass.to_local(at)
		if absf(local.x) <= grass.size.x * 0.5 and absf(local.z) <= grass.size.y * 0.5 and absf(local.y) < 2.0:
			return "tall_grass"

	if puddle_at(Vector2(at.x, at.z), float(cover.get("wet", 0.0))) > 0.1:
		for rect in map.get("paths", []) + map.get("courts", []):
			if rect is Array and rect.size() >= 4 and Rect2(rect[0], rect[1], rect[2], rect[3]).has_point(Vector2(at.x, at.z)):
				return "puddles"
	var id: = String(map.get("id", ""))
	return "urban" if id.ends_with("_city") or id.ends_with("_town") else "plain"


static func _hash(p: Vector2) -> float:
	var v: = sin(p.dot(Vector2(127.1, 311.7))) * 43758.5453
	return v - floorf(v)

static func puddle_at(at: Vector2, wet: float) -> float:
	var p: = at * 0.7
	var i: = p.floor()
	var f: = p - i
	var u: = f * f * (Vector2(3, 3) - 2.0 * f)
	var noise: = lerpf(lerpf(_hash(i), _hash(i + Vector2.RIGHT), u.x), lerpf(_hash(i + Vector2.DOWN), _hash(i + Vector2.ONE), u.x), u.y)
	return smoothstep(0.63, 0.8, noise) * smoothstep(0.5, 0.9, wet)
