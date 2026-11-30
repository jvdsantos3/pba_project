extends Node
# Checks of the legendary encounters (feature legendary-events). Each case instantiates a scene with chosen
# story flags and reads which Static_* nodes survive their _ready. Prints "LEG ok <case>" or "LEG FAIL <case>: <why>".
# usage: godot --headless --path . res://tools/checks/legendary_harness.tscn
var failed := 0


func _ok(cond: bool, what: String, why: String = "") -> void:
	if cond:
		print("LEG ok ", what)
	else:
		print("LEG FAIL ", what, ": ", why)
		failed += 1


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


# Instantiates `scene` with exactly `flags` set and returns the node called `node_name` if it is still alive.
# The caller frees the returned scene root through `_drop`.
var _scene_root: Node


func _load(scene: String, flags: Dictionary, node_name: String) -> Node:
	Game.flags.clear()
	for k in flags:
		Game.flags[k] = flags[k]
	_scene_root = (load(scene) as PackedScene).instantiate()
	add_child(_scene_root)
	await _wait(12)
	var n := _scene_root.find_child(node_name, true, false)
	if n == null or not is_instance_valid(n) or n.is_queued_for_deletion():
		return null
	return n


func _drop() -> void:
	if is_instance_valid(_scene_root):
		_scene_root.queue_free()
	await _wait(3)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://legendary_harness"))
	SaveGame._platform_done = true
	SaveGame.legacy_path = ""
	SaveGame.path = "user://legendary_harness/save.json"
	await _wait(5)
	await _zapdos()
	await _articuno()
	print("LEG done failed=", failed)
	get_tree().quit(1 if failed > 0 else 0)


const ROUTE_10 := "res://scenes/world/zones/route_10.tscn"


func _zapdos() -> void:
	var n := await _load(ROUTE_10, {}, "Static_r10_zapdos")
	_ok(n == null, "zapdos_hidden_without_flag", "Zapdos was placed with silph_finale_won unset")
	await _drop()
	n = await _load(ROUTE_10, {"silph_finale_won": true}, "Static_r10_zapdos")
	_ok(n != null and n.species == "Zapdos" and n.level == 65, "zapdos_spawns_with_flag", "node missing or wrong species/level")
	await _drop()


const SEAFOAM_LAKE := "res://scenes/interiors/seafoam/SeafoamLake.tscn"


func _adds_of(n: Node, species: String) -> int:
	var c := 0
	for a in n.adds:
		if String(a.get("species", "")) == species:
			c += 1
	return c


func _articuno() -> void:
	var n := await _load(SEAFOAM_LAKE, {}, "Static_sf_articuno")
	_ok(n == null, "articuno_hidden_without_flag", "Articuno was placed with silph_finale_won unset")
	await _drop()
	n = await _load(SEAFOAM_LAKE, {"silph_finale_won": true}, "Static_sf_articuno")
	_ok(n != null and n.species == "Articuno" and n.level == 65 and n.terrain == "ice" and _adds_of(n, "Dewgong") == 2 and n.adds.size() == 2,
		"articuno_spawns_with_flag", "node missing or not Articuno Lv65, ice terrain and 2 Dewgong adds")
	_ok(n != null and n.uid == "sf_articuno" and n.battle and not n.hidden, "articuno_capturable", "not a plain fightable static (uid sf_articuno, battle true, not hidden)")
	await _drop()
	n = await _load(SEAFOAM_LAKE, {"silph_finale_won": true, "static_sf_articuno": true}, "Static_sf_articuno")
	_ok(n == null, "articuno_gone_after_static_flag", "Articuno was placed although static_sf_articuno is set")
	await _drop()
