extends Node
# Checks of the five Seafoam floors (feature seafoam-floors). Each case reads data or instantiates a scene with chosen
# story flags. Prints "SEA ok <case>" or "SEA FAIL <case>: <why>".
# usage: godot --headless --path . res://tools/checks/seafoam_harness.tscn
const CaptureRules := preload("res://scripts/stats/capture.gd")
var failed := 0
var _scene_root: Node


func _ok(cond: bool, what: String, why: String = "") -> void:
	if cond:
		print("SEA ok ", what)
	else:
		print("SEA FAIL ", what, ": ", why)
		failed += 1


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


# Instantiates `scene` with exactly `flags` set; returns the root (kept in _scene_root until _drop()).
func _load(scene: String, flags: Dictionary) -> Node:
	Game.flags.clear()
	for k in flags:
		Game.flags[k] = flags[k]
	_scene_root = (load(scene) as PackedScene).instantiate()
	add_child(_scene_root)
	await _wait(12)
	return _scene_root


func _drop() -> void:
	if is_instance_valid(_scene_root):
		_scene_root.queue_free()
	await _wait(3)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://seafoam_harness"))
	SaveGame._platform_done = true
	SaveGame.legacy_path = ""
	SaveGame.path = "user://seafoam_harness/save.json"
	await _wait(5)
	_manifest()
	print("SEA done failed=", failed)
	get_tree().quit(1 if failed > 0 else 0)


const MANIFEST := "res://data/interiors/seafoam.json"
const ROOMS := ["SeafoamEast", "SeafoamLake", "SeafoamWest", "SeafoamB2F", "SeafoamB3F", "SeafoamB4F"]


# Six rooms for the five floors, in order, each with its scene path; the old spawns are still listed.
func _manifest() -> void:
	var m = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var rooms: Array = m.get("rooms", []) if m is Dictionary else []
	var names := []
	var spawns := {}
	var paths_ok := true
	for r in rooms:
		names.append(r.get("node", ""))
		spawns[r.get("node", "")] = r.get("spawns", [])
		paths_ok = paths_ok and String(r.get("scene", "")) == "res://scenes/interiors/seafoam/%s.tscn" % r.get("node", "")
	var old_ok: bool = (spawns.get("SeafoamEast", []) as Array).has("sf_east_in") and (spawns.get("SeafoamEast", []) as Array).has("sf_east_up") \
		and (spawns.get("SeafoamWest", []) as Array).has("sf_west_in") and (spawns.get("SeafoamWest", []) as Array).has("sf_west_up")
	var lake: Array = spawns.get("SeafoamLake", [])
	var lake_ok: bool = lake.has("sf_east_stair") and lake.has("sf_west_stair") and lake.has("sf_b1f_down")
	_ok(names == ROOMS and paths_ok and old_ok and lake_ok, "seafoam_manifest_floors", "rooms=%s scene paths ok=%s old spawns ok=%s lake ok=%s" % [names, paths_ok, old_ok, lake_ok])
