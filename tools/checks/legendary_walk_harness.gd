extends Node
# Walk of the legendary encounters: goes to each room with the story flags set and screenshots what the player sees.
# usage: godot --path . res://tools/checks/legendary_walk_harness.tscn -- <out dir>
var out := ""


var _walk_failed := 0


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _wait(60)
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("LW shot ", name)


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://lw_harness"))
	for f in DirAccess.get_files_at("user://lw_harness"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://lw_harness/" + f))
	SaveGame._platform_done = true
	SaveGame.legacy_path = ""
	SaveGame.path = "user://lw_harness/save.json"
	Settings.set_value("text_speed", 3)
	reparent.call_deferred(get_tree().root)
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/front/boot.tscn")
	await _wait(5)
	var fe = get_tree().current_scene
	while int(fe.state) != 1:
		await _wait(5)
	fe._open_menu()
	await _wait(10)
	fe.new_game(0)
	var t := 0.0
	while t < 60.0 and not (int(fe.state) == 4 and not fe._intro_skipped and t > 6.0):
		await _wait(10)
		t += 0.17
	fe._skip_intro()
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != "res://scenes/world/overworld.tscn" or Game.get_player() == null:
		await _wait(10)
	await _wait(240)
	Game.flags["night_prologue_done"] = true
	await _shot("0_start")
	Game.flags["silph_finale_won"] = true
	if Game.party.is_empty():
		Game.receive_starter("Charmander", 20, null)
	Game.flags["league_champion"] = true
	var targets := [
		["articuno", "res://scenes/interiors/seafoam_interiors.tscn", "sf_b4f_up", Vector3(-2.5, 0, 1.0)],
		["moltres", "res://scenes/interiors/volcano_interiors.tscn", "vc_lava_in", Vector3(0.0, 0, 4.2)],
		["cave1f", "res://scenes/interiors/cerulean_cave_interiors.tscn", "cc_1f_in", Vector3.ZERO],
		["cave2f", "res://scenes/interiors/cerulean_cave_interiors.tscn", "cc_2f_up", Vector3.ZERO],
		["caveb1f", "res://scenes/interiors/cerulean_cave_interiors.tscn", "cc_b1f_up", Vector3(0.5, 0, 0.5)],
	]
	for tg in targets:
		await Transitions.go_to(tg[1], tg[2], true)
		await _wait(30)
		var room_stat := get_tree().current_scene.find_child(String({"articuno": "Static_sf_articuno", "moltres": "Static_vc_moltres", "caveb1f": "Static_cc_mewtwo"}.get(tg[0], "-")), true, false)
		if room_stat != null:
			Game.get_player().global_position = room_stat.get_parent().to_global(tg[3])
		await _wait(90)
		if room_stat != null and room_stat._pet != null:
			print("LW pet ", tg[0], " pos ", room_stat._pet.global_position, " player ", Game.get_player().global_position, " visible ", room_stat._pet.visible, " scale ", room_stat._pet.sprite.scale)
		get_viewport().get_texture().get_image().save_png(out.path_join(tg[0] + ".png"))
		print("LW shot ", tg[0])
		if room_stat != null:
			await _fight_outcomes(tg[0], room_stat)
	await Transitions.go_to("res://scenes/world/overworld.tscn", "ce_cave_exit", true)
	await _wait(150)
	get_viewport().get_texture().get_image().save_png(out.path_join("cerulean_mouth.png"))
	print("LW cerulean exit at ", Game.get_player().global_position)
	await _seafoam_walk()
	await _mew_walk()
	print("LW done failed=", _walk_failed)
	get_tree().quit(1 if _walk_failed > 0 else 0)


# Starts the real fight with the static, wounds it, ends it as "fled": it must be back at full HP and not marked as
# gone. Then a second fight ended as "caught" must set the static flag (so it never respawns).
func _fight_outcomes(label: String, stat: Node) -> void:
	var pet = stat._pet
	var key: String = "static_" + String(stat.uid)
	Battle.start_battle(pet)
	await _wait(30)
	await _intro_done()
	print("LW ", label, " in_battle=", Battle.in_battle)
	pet.mon.hp = 3
	pet.sync_from_mon()
	Battle.end_battle("fled")
	await _wait(150)
	var fled_ok: bool = pet.mon.hp == pet.mon.max_hp and not Game.flags.get(key, false)
	_walk_failed += 0 if fled_ok else 1
	print("LW ", "ok " if fled_ok else "FAIL ", label, "_fled_full_hp hp=", pet.mon.hp, "/", pet.mon.max_hp, " flag=", Game.flags.get(key, false))
	var lost_mon = pet.mon
	Battle.no_whiteout = true
	Battle.start_battle(pet)
	await _wait(30)
	await _intro_done()
	pet.mon.hp = 3
	pet.sync_from_mon()
	Battle.end_battle("lost")
	await _wait(150)
	Battle.no_whiteout = false
	var lost_ok: bool = lost_mon.hp == lost_mon.max_hp and not Game.flags.get(key, false)
	_walk_failed += 0 if lost_ok else 1
	print("LW ", "ok " if lost_ok else "FAIL ", label, "_lost_full_hp hp=", lost_mon.hp, "/", lost_mon.max_hp, " flag=", Game.flags.get(key, false))
	Battle.start_battle(pet)
	await _wait(120)
	Battle.end_battle("caught")
	await _wait(60)
	var caught_ok: bool = Game.flags.get(key, false)
	_walk_failed += 0 if caught_ok else 1
	print("LW ", "ok " if caught_ok else "FAIL ", label, "_caught_sets_flag")


func _lw(ok: bool, what: String) -> void:
	_walk_failed += 0 if ok else 1
	print("LW ", "ok " if ok else "FAIL ", what)


# The Mew hunt in the real Pallet Woods at night with the three clues: it shows up glowing, flees on the first
# approach, can be fought on the second, waits at a new spot after a fled fight (full HP), and is gone once caught.
func _mew_walk() -> void:
	for k in ["league_champion", "mew_quest_started", "mew_clue_1", "mew_clue_2", "mew_clue_3"]:
		Game.flags[k] = true
	Game.flags.erase("static_pw_mew")
	Game.flags.erase("mew_fled_once")
	get_node("/root/Clock").set_time(0, 22, 0)
	await Transitions.go_to("res://scenes/world/overworld.tscn", "woods_east", true)
	var hunt: Node = null
	var t_find := Time.get_ticks_msec()
	while hunt == null and Time.get_ticks_msec() - t_find < 20000:
		await _wait(10)
		hunt = get_tree().root.find_child("MewHunt", true, false)
	print("LW player at ", Game.get_player().global_position, " hunt ", hunt)
	if hunt == null:
		_lw(false, "mew_walk_hunt_found")
		return
	var p = Game.get_player()
	p.global_position = Vector3(-70.0, 0, 12.0)
	await _wait(5)
	hunt.refresh()
	await _wait(10)
	_lw(hunt.stage == "decoy" and hunt.decoy != null, "mew_walk_decoy_shows_at_night")
	p.global_position = hunt.to_global(hunt.spots[0]) + Vector3(5.0, 0, 0)
	await _wait(60)
	get_viewport().get_texture().get_image().save_png(out.path_join("mew_decoy.png"))
	p.global_position = hunt.to_global(hunt.spots[0]) + Vector3(2.5, 0, 0)
	await _wait(10)
	var t0 := Time.get_ticks_msec()
	while (hunt.stage != "fled" or hunt._moving) and Time.get_ticks_msec() - t0 < 8000:
		await _wait(5)
	_lw(hunt.stage == "fled" and Game.flags.get("mew_fled_once", false) == true and hunt.spot == 1, "mew_walk_first_approach_flees")
	p.global_position = hunt.to_global(hunt.spots[1]) + Vector3(2.0, 0, 0)
	await _wait(30)
	_lw(hunt.stage == "fight" and hunt.fighter != null, "mew_walk_second_approach_fights")
	if hunt.fighter == null:
		return
	await _wait(60)
	get_viewport().get_texture().get_image().save_png(out.path_join("mew_fight.png"))
	var pet = hunt.fighter._pet
	var wounded_mon = pet.mon
	Battle.start_battle(pet)
	await _wait(30)
	await _intro_done()
	pet.mon.hp = 3
	pet.sync_from_mon()
	Battle.end_battle("fled")
	await _wait(150)
	_lw(wounded_mon.hp == wounded_mon.max_hp, "mew_walk_same_mew_healed_after_fled hp=%d/%d" % [wounded_mon.hp, wounded_mon.max_hp])
	var first_spot: int = 1
	_lw(hunt.stage == "fled" and hunt.spot != first_spot and hunt.decoy != null and not Game.flags.get("static_pw_mew", false), "mew_walk_fled_waits_at_new_spot")
	await _settle_walk(hunt)
	p.global_position = hunt.to_global(hunt.spots[hunt.spot]) + Vector3(2.0, 0, 0)
	await _wait(30)
	var pet2 = hunt.fighter._pet if hunt.fighter != null else null
	_lw(pet2 != null and pet2.mon.hp == pet2.mon.max_hp, "mew_walk_new_fight_at_full_hp")
	Battle.start_battle(pet2)
	await _wait(120)
	var fighting = hunt.fighter
	Battle.end_battle("caught")
	await _wait(90)
	_lw(Game.flags.get("static_pw_mew", false) == true and hunt.stage == "none" and hunt.fighter == null and hunt.decoy == null and not is_instance_valid(fighting), "mew_walk_caught_ends_the_hunt (cleared by the hunt itself, before any refresh)")


func _settle_walk(hunt: Node) -> void:
	var t0 := Time.get_ticks_msec()
	while hunt._moving and Time.get_ticks_msec() - t0 < 6000:
		await _wait(5)


# A fight cannot be ended while its intro is still running (the intro would resume on freed nodes): wait it out.
func _intro_done() -> void:
	var t0 := Time.get_ticks_msec()
	while Battle._intro and Time.get_ticks_msec() - t0 < 10000:
		await _wait(5)


func _puzzle_of(flag: String) -> Node:
	for pz in get_tree().get_nodes_in_group("strength_puzzle"):
		if String(pz.hole_flag) == flag:
			return pz
	return null


# The Seafoam Boulder Hall for real: push boulder A onto the switch (the gate opens and stays open after the room is
# loaded again), push B and C into their holes (flags set, boulders gone), then look at the B3F bridge.
func _seafoam_walk() -> void:
	for k in ["sf_current_1", "sf_current_2", "sf_b2f_switch_1", "static_sf_articuno"]:
		Game.flags.erase(k)
	Game.flags["silph_finale_won"] = true
	await Transitions.go_to("res://scenes/interiors/seafoam_interiors.tscn", "sf_b2f_up", true)
	await _wait(90)
	var a = _puzzle_of("sf_current_1")
	var b = _puzzle_of("sf_current_2")
	if a == null or b == null:
		_lw(false, "seafoam_walk_puzzles_found")
		return
	get_viewport().get_texture().get_image().save_png(out.path_join("seafoam_b2f.png"))
	_lw(a._barrier[0].open == false, "seafoam_walk_gate_starts_closed")
	for i in 5:
		await a.push(Vector2i(4 + i, 8), Vector2i(1, 0))
	await _wait(60)
	_lw(Game.flags.get("sf_b2f_switch_1", false) == true and a._barrier[0].open == true, "seafoam_walk_switch_opens_the_gate")
	await Transitions.go_to("res://scenes/interiors/seafoam_interiors.tscn", "sf_b3f_up", true)
	await _wait(30)
	await Transitions.go_to("res://scenes/interiors/seafoam_interiors.tscn", "sf_b2f_up", true)
	await _wait(90)
	a = _puzzle_of("sf_current_1")
	b = _puzzle_of("sf_current_2")
	_lw(a != null and a._barrier[0].open == true and a.has_boulder(Vector2i(9, 8)), "seafoam_walk_gate_stays_open_after_reload")
	await a.push(Vector2i(14, 3), Vector2i(0, 1))
	for i in 7:
		await a.push(Vector2i(14 + i, 4), Vector2i(1, 0))
	await b.push(Vector2i(14, 12), Vector2i(0, -1))
	for i in 7:
		await b.push(Vector2i(14 + i, 11), Vector2i(1, 0))
	await _wait(60)
	_lw(Game.flags.get("sf_current_1", false) == true and Game.flags.get("sf_current_2", false) == true and a.boulder_tiles() == [Vector2i(9, 8)] and b.boulder_tiles().is_empty(), "seafoam_walk_holes_set_the_flags (boulders B and C fell, only A is left on the switch)")
	await Transitions.go_to("res://scenes/interiors/seafoam_interiors.tscn", "sf_b3f_up", true)
	await _wait(30)
	await Transitions.go_to("res://scenes/interiors/seafoam_interiors.tscn", "sf_b2f_up", true)
	await _wait(90)
	a = _puzzle_of("sf_current_1")
	b = _puzzle_of("sf_current_2")
	_lw(a != null and b != null and a.boulder_tiles() == [Vector2i(9, 8)] and b.boulder_tiles().is_empty(), "seafoam_walk_dropped_boulders_stay_gone_after_reload")
	# the stairs, for real: trigger each door the way the player does (the body enters its area)
	var player = Game.get_player()
	var door_b2f: Node = get_tree().current_scene.find_child("SeafoamB2F", true, false).get_node("SfStairDown")
	await door_b2f._on_body_entered(player)
	await _wait(60)
	var m3: Node3D = get_tree().current_scene.find_child("sf_b3f_up", true, false)
	_lw(m3 != null and player.global_position.distance_to(m3.global_position) < 3.0, "seafoam_walk_stair_b2f_down_lands_on_b3f")
	var door_b3f: Node = get_tree().current_scene.find_child("SeafoamB3F", true, false).get_node("SfStairDown")
	await door_b3f._on_body_entered(player)
	await _wait(90)
	var m4: Node3D = get_tree().current_scene.find_child("sf_b4f_up", true, false)
	var art = get_tree().current_scene.find_child("Static_sf_articuno", true, false)
	_lw(m4 != null and player.global_position.distance_to(m4.global_position) < 3.0 and art != null, "seafoam_walk_stair_b3f_down_lands_on_b4f_with_articuno")
	await Transitions.go_to("res://scenes/interiors/seafoam_interiors.tscn", "sf_b2f_up", true)
	await _wait(60)
	await Transitions.go_to("res://scenes/interiors/seafoam_interiors.tscn", "sf_b3f_up", true)
	await _wait(90)
	var cur = get_tree().current_scene.find_child("SeaCurrent", true, false)
	_lw(cur != null and not cur.active and cur.bridge_visible(), "seafoam_walk_b3f_bridge_after_holes")
	get_viewport().get_texture().get_image().save_png(out.path_join("seafoam_b3f.png"))
