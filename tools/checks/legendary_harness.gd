extends Node
# Checks of the legendary encounters (feature legendary-events). Each case instantiates a scene with chosen
# story flags and reads which Static_* nodes survive their _ready. Prints "LEG ok <case>" or "LEG FAIL <case>: <why>".
# usage: godot --headless --path . res://tools/checks/legendary_harness.tscn
const CaptureRules := preload("res://scripts/stats/capture.gd")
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
	await _moltres()
	await _old_save()
	await _terrain()
	_cave_table()
	_cave_manifest()
	_cave_set_scene()
	_cave_rooms()
	await _mewtwo()
	await _cave_entrance()
	_jump_points()
	await _mew_events()
	await _professor()
	await _clues()
	await _mew_hunt()
	await _woods()
	await _mew_edges()
	_doc()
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


const SEAFOAM_LAKE := "res://scenes/interiors/seafoam/SeafoamB4F.tscn"   # Articuno lives on the B4F since the Seafoam got five floors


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
	_ok(n != null and n.uid == "sf_articuno" and n.battle and not n.hidden and n._pet != null and n._pet.mon != null and n._pet.static_uid == "sf_articuno" and not n._pet.get_meta("capture_blocked", false), "articuno_capturable", "the placed creature is missing, has no mon, has the wrong static uid or is capture_blocked")
	await _drop()
	n = await _load(SEAFOAM_LAKE, {"silph_finale_won": false}, "Static_sf_articuno")
	_ok(n == null, "articuno_hidden_when_flag_false", "Articuno was placed with silph_finale_won set to false")
	await _drop()
	n = await _load(SEAFOAM_LAKE, {"silph_finale_won": true, "static_sf_articuno": true}, "Static_sf_articuno")
	_ok(n == null, "articuno_gone_after_static_flag", "Articuno was placed although static_sf_articuno is set")
	await _drop()


const VOLCANO_LAVA := "res://scenes/interiors/volcano/VolcanoLava.tscn"


func _arena_rect(n: Node3D) -> Rect2:
	var c: Vector3 = n.get_parent().to_global(n.arena_center)
	return Rect2(c.x - n.arena_size.x * 0.5, c.z - n.arena_size.y * 0.5, n.arena_size.x, n.arena_size.y)


func _moltres() -> void:
	var n := await _load(VOLCANO_LAVA, {}, "Static_vc_moltres")
	_ok(n == null, "moltres_hidden_without_flag", "Moltres was placed with silph_finale_won unset")
	await _drop()
	n = await _load(VOLCANO_LAVA, {"silph_finale_won": true}, "Static_vc_moltres")
	_ok(n != null and n.species == "Moltres" and n.level == 65 and n.terrain == "fire" and _adds_of(n, "Magmar") == 2 and n.adds.size() == 2,
		"moltres_spawns_with_flag", "node missing or not Moltres Lv65, fire terrain and 2 Magmar adds")
	_ok(n != null and n.uid == "vc_moltres" and n.battle and not n.hidden and n._pet != null and n._pet.mon != null and n._pet.static_uid == "vc_moltres" and not n._pet.get_meta("capture_blocked", false), "moltres_capturable", "the placed creature is missing, has no mon, has the wrong static uid or is capture_blocked")
	var magmar := _scene_root.find_child("Static_Magmar", true, false)
	_ok(n != null and magmar != null and not _arena_rect(n).intersects(_arena_rect(magmar)), "moltres_arena_clear_of_magmar", "the Moltres arena overlaps the Magmar arena")
	await _drop()
	n = await _load(VOLCANO_LAVA, {"silph_finale_won": false}, "Static_vc_moltres")
	_ok(n == null, "moltres_hidden_when_flag_false", "Moltres was placed with silph_finale_won set to false")
	await _drop()
	n = await _load(VOLCANO_LAVA, {"silph_finale_won": true, "static_vc_moltres": true}, "Static_vc_moltres")
	_ok(n == null, "moltres_gone_after_static_flag", "Moltres was placed although static_vc_moltres is set")
	await _drop()


# A save made before this feature that already has the Silph Co. finale won gets both birds with no other flag.
func _old_save() -> void:
	var a := await _load(SEAFOAM_LAKE, {"silph_finale_won": true}, "Static_sf_articuno")
	var a_ok := a != null
	await _drop()
	var m := await _load(VOLCANO_LAVA, {"silph_finale_won": true}, "Static_vc_moltres")
	var m_ok := m != null
	await _drop()
	_ok(a_ok and m_ok, "old_save_flags_enough", "with only silph_finale_won Articuno placed=%s, Moltres placed=%s" % [a_ok, m_ok])


# Mewtwo's arena: the psychic terrain boosts psychic moves by 1.25 and clear() takes it off again.
func _terrain() -> void:
	var t: Node3D = preload("res://scripts/story/finale_terrain.gd").new()
	add_child(t)
	await _wait(3)
	t.apply("psychic")
	var on: Dictionary = Battle.field_type_mult.duplicate()
	t.clear()
	var off: Dictionary = Battle.field_type_mult.duplicate()
	_ok(on.size() == 1 and is_equal_approx(float(on.get("psychic", 0.0)), 1.25) and off.is_empty(), "terrain_psychic_boosts_psychic", "multiplier while on=%s, after clear=%s" % [on, off])
	t.queue_free()
	await _wait(2)


const CAVE_TABLE := "res://data/encounters/cerulean_cave.json"


# The cave's wild table loads through the game's own loader, uses real species and the FRLG level band 46-58.
func _cave_table() -> void:
	var entries: Array = Encounters.load_table(CAVE_TABLE)
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/species.json"))
	var species: Dictionary = raw.get("species", raw)
	var bad := []
	for e in entries:
		var r: Array = e.get("level_range", [0, 0])
		if not species.has(String(e.get("species", ""))) or int(r[0]) < 46 or int(r[1]) > 58 or int(r[0]) > int(r[1]) or float(e.get("weight", 0)) <= 0.0:
			bad.append(e.get("species", "?"))
	_ok(entries.size() == 10 and bad.is_empty(), "cave_table_valid", "%d entries, invalid: %s" % [entries.size(), bad])


const CAVE_MANIFEST := "res://data/interiors/cerulean_cave.json"
const CAVE_ROOMS := ["CeruleanCave1F", "CeruleanCave2F", "CeruleanCaveB1F"]
const CAVE_SPAWNS := ["cc_1f_in", "cc_1f_down", "cc_2f_up", "cc_2f_down", "cc_b1f_up"]


# The manifest lists the three floors in order, each with its scene path and spawns, and the spawns of the design.
func _cave_manifest() -> void:
	var m = JSON.parse_string(FileAccess.get_file_as_string(CAVE_MANIFEST))
	var rooms: Array = m.get("rooms", []) if m is Dictionary else []
	var names := []
	var spawns := []
	var scenes_ok := true
	for r in rooms:
		names.append(r.get("node", ""))
		spawns.append_array(r.get("spawns", []))
		scenes_ok = scenes_ok and String(r.get("scene", "")) == "res://scenes/interiors/cerulean_cave/%s.tscn" % r.get("node", "")
	var spawns_ok := true
	for sp in CAVE_SPAWNS:
		spawns_ok = spawns_ok and spawns.has(sp)
	_ok(names == CAVE_ROOMS and scenes_ok and spawns_ok and spawns.size() == CAVE_SPAWNS.size(), "cave_manifest_rooms", "rooms=%s spawns=%s scene paths ok=%s" % [names, spawns, scenes_ok])


func _cave_set_scene() -> void:
	var ps := load("res://scenes/interiors/cerulean_cave_interiors.tscn") as PackedScene
	var inst: Node = ps.instantiate() if ps != null else null
	var ok: bool = inst != null and String(inst.get("manifest")) == CAVE_MANIFEST and inst.get_node_or_null("Player") != null and inst.get_node_or_null("HUD") != null
	_ok(ok, "cave_set_scene_loads", "the set scene did not load or does not point at the cave manifest")
	if inst != null:
		inst.free()


const CAVE_DIR := "res://scenes/interiors/cerulean_cave/"


func _walk(n: Node, out: Array) -> void:
	out.append(n)
	for c in n.get_children():
		_walk(c, out)


# The three floors: stairs connect both ways, no trainers, every floor has wild encounters from the cave table.
func _cave_rooms() -> void:
	var markers := {}                                   # spawn name -> room
	var doors := []                                     # [room, target_spawn, target_scene]
	var no_trainers := true
	var floors_with_enc := 0
	var loaded := true
	for room in CAVE_ROOMS:
		var ps := load(CAVE_DIR + room + ".tscn") as PackedScene
		if ps == null:
			loaded = false
			continue
		var root: Node = ps.instantiate()
		var all := []
		_walk(root, all)
		var has_enc := false
		for n in all:
			if n is Marker3D:
				markers[String(n.name)] = room
			if "target_spawn" in n and "target_scene" in n:
				doors.append([room, String(n.target_spawn), String(n.target_scene), String(n.name)])
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).ends_with("/trainer.gd"):
				no_trainers = false
			if sc != null and String(sc.resource_path).ends_with("/spawn_zone.gd") and String(n.get("encounter_table")) == CAVE_TABLE:
				has_enc = true
		if has_enc:
			floors_with_enc += 1
		root.free()
	var linked := loaded
	var bad := []
	for d in doors:
		if d[2] != "res://scenes/interiors/cerulean_cave_interiors.tscn":
			continue
		var target_room = markers.get(d[1], "")
		var back := false
		for e in doors:
			if e[0] == target_room and markers.get(e[1], "") == d[0] and e[2] == d[2]:
				back = true
		if target_room == "" or target_room == d[0] or not back:
			linked = false
			bad.append("%s->%s" % [d[0], d[1]])
	var stairs := 0
	for d in doors:
		if d[2] == "res://scenes/interiors/cerulean_cave_interiors.tscn":
			stairs += 1
	var expected := {"CeruleanCave1F/CcStairDown": "cc_2f_up", "CeruleanCave2F/CcStairUp": "cc_1f_down", "CeruleanCave2F/CcStairDown": "cc_b1f_up", "CeruleanCaveB1F/CcStairUp": "cc_2f_down"}
	var wrong := []
	for d in doors:
		var key: String = "%s/%s" % [d[0], d[3]]
		if d[2] == "res://scenes/interiors/cerulean_cave_interiors.tscn" and expected.get(key, "") != d[1]:
			wrong.append("%s -> %s" % [key, d[1]])
	_ok(loaded and linked and stairs == 4 and wrong.is_empty(), "cave_stairs_connect", "loaded=%s stairs=%d unlinked=%s wrong landing=%s" % [loaded, stairs, bad, wrong])
	_ok(loaded and no_trainers, "cave_has_no_trainers", "a floor holds a Trainer node or did not load")
	_ok(floors_with_enc == 3, "cave_floors_have_encounters", "%d of 3 floors have a SpawnZone using the cave table" % floors_with_enc)


const CAVE_B1F := "res://scenes/interiors/cerulean_cave/CeruleanCaveB1F.tscn"


func _mewtwo() -> void:
	var n := await _load(CAVE_B1F, {}, "Static_cc_mewtwo")
	_ok(n == null, "mewtwo_hidden_without_champion", "Mewtwo was placed with league_champion unset")
	await _drop()
	n = await _load(CAVE_B1F, {"league_champion": true}, "Static_cc_mewtwo")
	_ok(n != null and n.species == "Mewtwo" and n.level == 80 and n.terrain == "psychic", "mewtwo_spawns_with_champion", "node missing or not Mewtwo Lv80 in a psychic arena")
	var zone := _scene_root.find_child("CaveZone", true, false)
	var arena_clear := false
	if n != null and zone != null:
		var zc: Vector3 = zone.get_parent().to_global(zone.position)
		var reach: float = float(zone.roam_radius)
		var zr := Rect2(zc.x - zone.size.x * 0.5 - reach, zc.z - zone.size.y * 0.5 - reach, zone.size.x + 2.0 * reach, zone.size.y + 2.0 * reach)
		arena_clear = not zr.intersects(_arena_rect(n))
	_ok(arena_clear, "mewtwo_arena_clear_of_wild_zone", "the B1F wild zone (with its roam radius) overlaps the Mewtwo arena")
	var terr: Node3D = preload("res://scripts/story/finale_terrain.gd").new()
	add_child(terr)
	await _wait(2)
	terr.apply(n.terrain if n != null else "-")
	var terrain_works := not Battle.field_type_mult.is_empty()
	terr.clear()
	terr.queue_free()
	_ok(terrain_works, "mewtwo_terrain_kind_is_supported", "finale_terrain does not know the kind the Mewtwo node asks for")
	_ok(n != null and n.adds.is_empty(), "mewtwo_has_no_adds", "Mewtwo has support Pokémon")
	_ok(n != null and n.uid == "cc_mewtwo" and n.battle and not n.hidden and n._pet != null and n._pet.mon != null and n._pet.static_uid == "cc_mewtwo" and not n._pet.get_meta("capture_blocked", false)
		and n._pet.mon.catch_rate() > 0 and bool(CaptureRules.throw_ball(n._pet.max_hp, 1, n._pet.mon.catch_rate(), "master_ball", "", n._pet.level).get("caught", false)),
		"mewtwo_capturable", "the placed creature is missing, has no mon, has the wrong static uid, is capture_blocked, has no catch rate or a Master Ball does not catch it")
	await _drop()
	n = await _load(CAVE_B1F, {"league_champion": true, "static_cc_mewtwo": true}, "Static_cc_mewtwo")
	_ok(n == null, "mewtwo_gone_after_static_flag", "Mewtwo was placed although static_cc_mewtwo is set")
	await _drop()


const CERULEAN_ZONE := "res://scenes/world/zones/cerulean_city.tscn"
const CAVE_SET := "res://scenes/interiors/cerulean_cave_interiors.tscn"


# Cerulean City side of the cave: the guard blocks until the player is champion, then the door leads to 1F, and the
# way out of 1F lands on a marker that exists in Cerulean City.
func _cave_entrance() -> void:
	var guard := await _load(CERULEAN_ZONE, {}, "NPC_CaveGuard")
	var open_guard := _scene_root.find_child("NPC_CaveGuardOpen", true, false)
	var door := _scene_root.find_child("Door_cerulean_cave", true, false)
	var said_closed: bool = guard != null and guard.lines.size() > 0 and String(guard.lines[0]).findn("has collapsed") >= 0
	_ok(guard != null and said_closed and open_guard == null and door != null and not door._flags_met(), "guard_blocks_without_champion",
		"guard=%s says closed=%s open guard=%s door=%s door open=%s" % [guard != null, said_closed, open_guard != null, door != null, door != null and door._flags_met()])
	await _drop()
	guard = await _load(CERULEAN_ZONE, {"league_champion": true}, "NPC_CaveGuard")
	open_guard = _scene_root.find_child("NPC_CaveGuardOpen", true, false)
	door = _scene_root.find_child("Door_cerulean_cave", true, false)
	var open_text_ok: bool = open_guard != null and open_guard.lines.size() > 0 and String("
".join(open_guard.lines)).findn("collapsed") < 0 and String("
".join(open_guard.lines)).findn("open") >= 0
	_ok(guard == null and open_guard != null and open_text_ok and not open_guard.is_queued_for_deletion() and door != null and door._flags_met() and door.target_scene == CAVE_SET and door.target_spawn == "cc_1f_in",
		"door_opens_with_champion", "closed guard gone=%s open guard=%s door open=%s target=%s/%s" % [guard == null, open_guard != null, door != null and door._flags_met(), door.target_scene if door != null else "", door.target_spawn if door != null else ""])
	await _drop()
	var one_f: Node = (load(CAVE_DIR + "CeruleanCave1F.tscn") as PackedScene).instantiate()
	var exit_door := one_f.find_child("ExitDoor", true, false)
	var zone: Node = (load(CERULEAN_ZONE) as PackedScene).instantiate()
	var spawn_marker := zone.find_child(String(exit_door.target_spawn) if exit_door != null else "-", true, false)
	var world = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var listed := false
	for z in world.get("zones", []):
		if z.get("id", "") == "cerulean_city" and exit_door != null and z.get("spawns", []).has(String(exit_door.target_spawn)):
			listed = true
	_ok(exit_door != null and exit_door.target_scene == "res://scenes/world/overworld.tscn" and spawn_marker is Marker3D and listed, "cave_exit_returns_to_cerulean",
		"exit door=%s marker in Cerulean=%s listed in world.json=%s" % [exit_door != null, spawn_marker != null, listed])
	one_f.free()
	zone.free()


const JUMPS := {
	"seafoam_articuno": ["silph_finale_won", "sf_current_1", "sf_current_2", "sf_b2f_switch_1", "sf_b2f_switch_2", "sf_b2f_switch_3", "sf_b2f_hole_1"],
	"seafoam_boulder_hall": ["silph_finale_won"],
	"volcano_moltres": ["silph_finale_won"],
	"cerulean_cave_mewtwo": ["league_champion"],
}


# Debug jump points for the walk: each puts the player in the right room with the flag that unlocks the boss, and the
# spawn it names is listed by that room set's manifest.
func _jump_points() -> void:
	var bad := []
	for key in JUMPS:
		var j: Dictionary = Game.CHECKPOINTS.get(key, {})
		if j.is_empty():
			bad.append(key + ": missing")
			continue
		for f in JUMPS[key]:
			if not (j.get("flags", []) as Array).has(f):
				bad.append("%s: flag %s missing" % [key, f])
		var found := false
		for path in DirAccess.get_files_at("res://data/interiors"):
			var m = JSON.parse_string(FileAccess.get_file_as_string("res://data/interiors/" + path))
			if m is Dictionary and m.get("scene", "") == j.get("scene", "-"):
				for r in m.get("rooms", []):
					if (r.get("spawns", []) as Array).has(j.get("spawn", "-")):
						found = true
		if not found:
			bad.append("%s: spawn %s not in the manifest of %s" % [key, j.get("spawn", ""), j.get("scene", "")])
	_ok(bad.is_empty(), "jump_points_valid", str(bad))


# The Mew quest events of story.gd: the start needs the champion title, a clue needs the quest, both are idempotent.
func _mew_events() -> void:
	var story: Node = get_node("/root/Story")
	Game.flags.clear()
	story.trigger("mew_quest_start", null)
	_ok(not Game.flags.get("mew_quest_started", false), "mew_start_needs_champion", "the quest started without league_champion")
	Game.flags["league_champion"] = false
	story.trigger("mew_quest_start", null)
	_ok(not Game.flags.get("mew_quest_started", false), "mew_start_needs_champion_flag_false", "the quest started with league_champion set to false")
	Game.flags["league_champion"] = true
	story.trigger("mew_quest_start", null)
	story.trigger("mew_quest_start", null)
	_ok(Game.flags.get("mew_quest_started", false) == true, "mew_start_sets_flag", "mew_quest_started is not true after the start with league_champion")
	Game.flags.clear()
	story.trigger("mew_clue_2", null)
	_ok(not Game.flags.has("mew_clue_2") and not Game.flags.get("mew_clue_2", false), "mew_clue_needs_quest", "a clue was recorded before the quest started")
	Game.flags["mew_quest_started"] = true
	story.trigger("mew_clue_2", null)
	story.trigger("mew_clue_2", null)
	Game.flags.erase("mew_clue_2")
	var first_new: bool = story.mew_clue(2)
	var second_new: bool = story.mew_clue(2)
	_ok(first_new and not second_new, "mew_clue_reports_once", "the first talk must record the clue (true) and the second must not (false): got %s then %s" % [first_new, second_new])
	_ok(Game.flags.get("mew_clue_2", false) == true and not Game.flags.get("mew_clue_1", false) and not Game.flags.get("mew_clue_3", false), "mew_clue_idempotent",
		"clue 2 twice must set only mew_clue_2")
	for n in [1, 3]:
		story.trigger("mew_clue_%d" % n, null)
	_ok(Game.flags.get("mew_clue_1", false) and Game.flags.get("mew_clue_2", false) and Game.flags.get("mew_clue_3", false), "mew_three_clues", "the three clues were not all recorded")
	await _wait(2)


const LAB := "res://scenes/interiors/pallet/Lab.tscn"


# The professor in the Pallet lab: shown only to the champion, starts the quest, then a second NPC reminds the player.
func _professor() -> void:
	var n := await _load(LAB, {}, "NPC_OakMew")
	var r := _scene_root.find_child("NPC_OakMewReminder", true, false)
	_ok(n == null and r == null, "professor_hidden_without_champion", "a Mew professor NPC is placed before league_champion")
	await _drop()
	n = await _load(LAB, {"league_champion": true}, "NPC_OakMew")
	r = _scene_root.find_child("NPC_OakMewReminder", true, false)
	var wired: bool = n != null and n.story_event == "mew_quest_start" and n.lines.size() >= 2 and (r == null or r.is_queued_for_deletion())
	Game.flags["league_champion"] = true
	if wired:
		await n.finish_talk()
	_ok(wired and Game.flags.get("mew_quest_started", false) == true, "professor_starts_quest", "the professor NPC is missing, not wired to mew_quest_start, or talking to him does not start the quest")
	await _drop()
	n = await _load(LAB, {"league_champion": true, "mew_quest_started": true}, "NPC_OakMew")
	r = _scene_root.find_child("NPC_OakMewReminder", true, false)
	_ok(n == null and r != null and not r.is_queued_for_deletion(), "professor_reminds_after_start", "after the start the start NPC must go and the reminder must stand")
	await _drop()


# The three clue NPCs of the Mew quest: [zone scene, node name, event, flag]
const CLUES := [
	["res://scenes/world/zones/cerulean_city.tscn", "NPC_MewClue1", "mew_clue_1", "clue1"],
	["res://scenes/world/zones/lavender_town.tscn", "NPC_MewClue2", "mew_clue_2", "clue2"],
	["res://scenes/world/zones/pallet_town.tscn", "NPC_MewClue3", "mew_clue_3", "clue3"],
]


func _clues() -> void:
	for c in CLUES:
		var n := await _load(c[0], {}, c[1])
		_ok(n == null, c[3] + "_hidden_without_quest", "%s is placed before the quest started" % c[1])
		await _drop()
		n = await _load(c[0], {"mew_quest_started": true}, c[1])
		var wired: bool = n != null and n.story_event == c[2] and n.lines.size() >= 2
		if wired:
			await n.finish_talk()
		_ok(wired and Game.flags.get(c[2], false) == true, c[3] + "_gives_clue", "%s is missing, not wired to %s, or talking to it does not record the clue" % [c[1], c[2]])
		await _drop()


const HUNT_SCRIPT := "res://scripts/world/mew_hunt.gd"
const ALL_CLUES := {"league_champion": true, "mew_quest_started": true, "mew_clue_1": true, "mew_clue_2": true, "mew_clue_3": true}


# Builds a root with a MewHunt (spots at 0,0 / 15,0 / 0,15), sets the clock and the flags, and refreshes it.
func _make_hunt(flags: Dictionary, hour: int, minute: int = 0) -> Node:
	Game.flags.clear()
	for k in flags:
		Game.flags[k] = flags[k]
	get_node("/root/Clock").set_time(0, hour, minute)
	_scene_root = Node3D.new()
	add_child(_scene_root)
	var hunt := Node3D.new()
	hunt.set_script(load(HUNT_SCRIPT))
	hunt.spots = PackedVector3Array([Vector3(0, 0, 0), Vector3(15, 0, 0), Vector3(0, 0, 15)])
	_scene_root.add_child(hunt)
	await _wait(4)
	hunt.refresh()
	await _wait(4)
	return hunt


func _mew_hunt() -> void:
	var hunt := await _make_hunt(ALL_CLUES, 12)
	_ok(hunt.stage == "none" and hunt.decoy == null, "mew_absent_by_day", "Mew appeared at noon (stage=%s)" % hunt.stage)
	await _drop()
	var two := ALL_CLUES.duplicate()
	two.erase("mew_clue_3")
	hunt = await _make_hunt(two, 22)
	_ok(hunt.stage == "none" and hunt.decoy == null, "mew_absent_with_two_clues", "Mew appeared with only two clues (stage=%s)" % hunt.stage)
	await _drop()
	hunt = await _make_hunt(ALL_CLUES, 22)
	_ok(hunt.stage == "decoy" and hunt.decoy != null and hunt.decoy.species == "Mew" and hunt.decoy.level == 30, "mew_present_at_night_with_clues", "no glowing Mew Lv30 at night with three clues (stage=%s)" % hunt.stage)
	hunt.step(Vector3(40, 0, 40))
	var far_ok: bool = hunt.stage == "decoy" and not Game.flags.get("mew_fled_once", false)
	hunt.step(Vector3(1.5, 0, 0))
	await _wait(5)
	await _settle(hunt)
	_ok(far_ok and hunt.stage == "fled" and Game.flags.get("mew_fled_once", false) == true and hunt.spot == 1 and hunt.decoy != null and hunt.decoy.global_position.distance_to(Vector3(15, 0, 0)) < 1.0 and hunt.fighter == null,
		"mew_first_approach_flees", "far=%s stage=%s fled flag=%s spot=%d fighter=%s" % [far_ok, hunt.stage, Game.flags.get("mew_fled_once", false), hunt.spot, hunt.fighter != null])
	hunt.step(Vector3(15, 0, 1.0))
	await _wait(10)
	var f = hunt.fighter
	_ok(hunt.stage == "fight" and f != null and f.uid == "pw_mew" and f.species == "Mew" and f.level == 30 and f.battle and f.touch, "mew_second_approach_fights",
		"stage=%s fighter=%s moving=%s dist=%s" % [hunt.stage, f != null, hunt._moving, hunt._flat(Vector3(15, 0, 1.0), hunt.spots[hunt.spot])])
	_ok(f != null and f._pet != null and f._pet.mon != null and f._pet.static_uid == "pw_mew" and not f._pet.get_meta("capture_blocked", false) and f._pet.mon.catch_rate() > 0
		and bool(CaptureRules.throw_ball(f._pet.max_hp, 1, f._pet.mon.catch_rate(), "master_ball", "", f._pet.level).get("caught", false)),
		"mew_capturable", "the fighting Mew is missing, has no mon, wrong static uid, is capture_blocked, has no catch rate or a Master Ball does not catch it")
	hunt._on_battle_ended("fled")
	await _wait(10)
	_ok(hunt.stage == "fled" and hunt.spot != 1 and hunt.fighter == null and hunt.decoy != null and hunt.decoy.global_position.distance_to(hunt.to_global(hunt.spots[hunt.spot])) < 1.0,
		"mew_flees_again_after_fled", "after a fled fight Mew must wait at a new spot (stage=%s spot=%d)" % [hunt.stage, hunt.spot])
	Game.flags["static_pw_mew"] = true
	hunt.refresh()
	await _wait(4)
	_ok(hunt.stage == "none" and hunt.decoy == null and hunt.fighter == null, "mew_gone_after_static_flag", "Mew stayed although static_pw_mew is set (stage=%s)" % hunt.stage)
	await _drop()


# Waits (in real time, up to 6 s) until the hunt's Mew has finished its leap.
func _settle(hunt: Node) -> void:
	var t0 := Time.get_ticks_msec()
	while hunt._moving and Time.get_ticks_msec() - t0 < 6000:
		await _wait(5)


# The Pallet Woods zone carries the hunt, with at least three spots, all inside the zone rectangle.
func _woods() -> void:
	var n := await _load("res://scenes/world/zones/pallet_woods.tscn", {}, "MewHunt")
	var inside: bool = n != null and n.spots.size() >= 3
	if inside:
		for sp in n.spots:
			var g: Vector3 = n.to_global(sp)
			inside = inside and g.x > -82.0 and g.x < -22.0 and g.z > -19.5 and g.z < 20.5
	_ok(n != null and String(n.get_script().resource_path).ends_with("/mew_hunt.gd") and inside, "woods_has_mew_hunt", "the woods scene has no MewHunt with three spots inside the zone")
	await _drop()


func _mew_edges() -> void:
	# the night is 19:00-05:59: the boundaries
	var res := []
	for hm in [[18, 59, "none"], [19, 0, "decoy"], [5, 59, "decoy"], [6, 0, "none"]]:
		var h := await _make_hunt(ALL_CLUES, hm[0], hm[1])
		res.append(h.stage == hm[2])
		await _drop()
	_ok(not res.has(false), "mew_night_boundary", "stage wrong at 18:59, 19:00, 05:59 or 06:00: %s" % [res])
	var false_clue := ALL_CLUES.duplicate()
	false_clue["mew_clue_3"] = false
	var hunt := await _make_hunt(false_clue, 22)
	_ok(hunt.stage == "none", "mew_absent_when_a_clue_is_false", "Mew appeared with mew_clue_3 set to false")
	await _drop()
	# the quest itself must have started, the clues alone are not enough
	var clues_only := ALL_CLUES.duplicate()
	clues_only.erase("mew_quest_started")
	hunt = await _make_hunt(clues_only, 22)
	_ok(hunt.stage == "none", "mew_needs_quest_started", "Mew appeared with the three clues but without mew_quest_started")
	await _drop()
	# a Mew already in the Pokedex does not come back
	Game.state.dex_caught["Mew"] = true
	hunt = await _make_hunt(ALL_CLUES, 22)
	var dex_stage: String = hunt.stage
	await _drop()
	Game.state.dex_caught.erase("Mew")
	_ok(dex_stage == "none", "mew_absent_when_dex_caught", "Mew appeared although the Pokedex says it is caught (stage=%s)" % dex_stage)
	# after the first flee, later nights find Mew already waiting at the second spot, ready to be fought
	var after := ALL_CLUES.duplicate()
	after["mew_fled_once"] = true
	hunt = await _make_hunt(after, 22)
	var waits: bool = hunt.stage == "fled" and hunt.spot == 1
	hunt.step(Vector3(15, 0, 1.0))
	await _settle(hunt)
	hunt.step(Vector3(15, 0, 1.0))
	await _wait(5)
	_ok(waits and hunt.stage == "fight", "mew_after_first_flee_waits_fightable", "later nights must start at spot 1 and fight on approach (waits=%s stage=%s)" % [waits, hunt.stage])
	await _drop()
	# fled and lost fights: Mew moves to another spot, no second Mew is left behind
	var moved := []
	var leftovers := []
	for result in ["fled", "lost"]:
		hunt = await _make_hunt(ALL_CLUES, 22)
		hunt.step(Vector3(1.5, 0, 0))
		await _settle(hunt)
		hunt.step(Vector3(15, 0, 1.0))
		await _wait(8)
		var old_spot: int = hunt.spot
		var old_pet = hunt.fighter._pet if hunt.fighter != null else null
		hunt._on_battle_ended(result)
		await _wait(8)
		moved.append(hunt.stage == "fled" and hunt.spot != old_spot and hunt.decoy != null)
		leftovers.append(old_pet != null and is_instance_valid(old_pet) and not old_pet.is_queued_for_deletion())
		await _drop()
	_ok(not moved.has(false), "mew_fled_and_lost_move_to_new_spot", "after fled or lost Mew must wait at a different spot: %s" % [moved])
	_ok(not leftovers.has(true), "mew_fled_leaves_no_second_mew", "the Mew of the finished fight was left in the world: %s" % [leftovers])
	# caught or won ends the hunt at once and frees both nodes
	for result in ["caught", "won"]:
		hunt = await _make_hunt(ALL_CLUES, 22)
		hunt.step(Vector3(1.5, 0, 0))
		await _settle(hunt)
		hunt.step(Vector3(15, 0, 1.0))
		await _wait(8)
		var pet_before = hunt.fighter._pet if hunt.fighter != null else null
		hunt._on_battle_ended(result)
		await _wait(8)
		leftovers.append(hunt.stage == "none" and hunt.fighter == null and hunt.decoy == null and (pet_before == null or not is_instance_valid(pet_before) or pet_before.is_queued_for_deletion()))
		await _drop()
	_ok(leftovers.slice(2).has(true) and not leftovers.slice(2).has(false), "mew_caught_clears_hunt", "caught or won did not clear the hunt: %s" % [leftovers.slice(2)])
	# dawn breaks during the fight stage: the hunt clears
	hunt = await _make_hunt(ALL_CLUES, 22)
	hunt.step(Vector3(1.5, 0, 0))
	await _settle(hunt)
	hunt.step(Vector3(15, 0, 1.0))
	await _wait(8)
	get_node("/root/Clock").set_time(0, 7, 0)
	hunt.refresh()
	await _wait(5)
	_ok(hunt.stage == "none" and hunt.fighter == null and hunt.decoy == null, "mew_dawn_clears_hunt", "Mew stayed after dawn (stage=%s)" % hunt.stage)
	await _drop()
	# a save made with the quest half done keeps the flags
	Game.flags.clear()
	Game.flags["league_champion"] = true
	Game.flags["mew_quest_started"] = true
	Game.flags["mew_clue_1"] = true
	var text := JSON.stringify(Game.state.to_dict())
	Game.flags.clear()
	Game.state.from_dict(JSON.parse_string(text))
	_ok(Game.flags.get("mew_quest_started", false) == true and Game.flags.get("mew_clue_1", false) == true and not Game.flags.get("mew_clue_2", false), "mew_half_done_quest_survives_save",
		"quest flags after a save round trip: %s" % [Game.flags])
	# the capture puts Mew in the party, or in the box when the party is full, and marks the Pokedex
	var prog: Node = get_node("/root/Progression")
	var party_before: Array = Game.state.party.duplicate()
	var box_before: Array = Game.state.box.duplicate()
	Game.state.party.clear()
	Game.state.box.clear()
	Game.state.dex_caught.erase("Mew")
	var mon_a = preload("res://scripts/stats/mon.gd").create("Mew", 30)
	var line_a: String = prog.add_caught_mon(mon_a, "master_ball")
	var free_ok: bool = line_a == "" and Game.state.party.size() == 1 and Game.state.box.is_empty() and Game.state.dex_caught.has("Mew")
	while Game.state.party.size() < Game.MAX_PARTY:
		Game.state.party.append(preload("res://scripts/stats/mon.gd").create("Rattata", 5))
	var mon_b = preload("res://scripts/stats/mon.gd").create("Mew", 30)
	var line_b: String = prog.add_caught_mon(mon_b, "master_ball")
	var full_ok: bool = line_b.contains("PC box") and Game.state.party.size() == Game.MAX_PARTY and Game.state.box.size() == 1 and Game.state.box[0] == mon_b
	Game.state.party = party_before
	Game.state.box = box_before
	Game.state.dex_caught.erase("Mew")
	_ok(free_ok and full_ok, "mew_capture_goes_to_party_or_box", "free party ok=%s, full party ok=%s" % [free_ok, full_ok])


# docs/mapeamento_firered.md lists the five legendaries, marks each shipped one as done (the words "J" + a-acute + " feito")
# and its count of Kanto Pokemon still not delivered matches the encounter tables.
func _doc() -> void:
	var done_word := "J" + char(0xE1) + " feito"
	var text := FileAccess.get_file_as_string("res://docs/mapeamento_firered.md")
	var bad := []
	for name in ["Zapdos", "Articuno", "Moltres", "Mewtwo", "Mew"]:
		var row := ""
		for line in text.split(char(10)):
			if line.begins_with("| **%s**" % name):
				row = line
		if row == "" or row.find(done_word) < 0:
			bad.append(name)
	_ok(bad.is_empty(), "doc_lists_legendaries", "rows missing or not marked with the done wording: %s" % [bad])
	var in_tables := {}
	for f in DirAccess.get_files_at("res://data/encounters"):
		if f.ends_with(".json"):
			var t := FileAccess.get_file_as_string("res://data/encounters/" + f)
			for sp in ["Jigglypuff", "Wigglytuff", "Grimer", "Muk", "Hitmonlee", "Hitmonchan"]:
				if t.find('"%s"' % sp) >= 0:
					in_tables[sp] = true
	var missing := []
	for sp in ["Jigglypuff", "Wigglytuff", "Grimer", "Muk", "Hitmonlee", "Hitmonchan"]:
		if not in_tables.has(sp):
			missing.append(sp)
	_ok(text.find("(%d de 151)" % missing.size()) >= 0, "doc_missing_count_matches_tables", "the document count does not match the %d of the six not in any encounter table: %s" % [missing.size(), missing])
