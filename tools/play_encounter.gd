extends Node
# Opens a new game (throw-away save folder) at the Articuno encounter with a Lv100 Charizard, and leaves the game running.
# usage: godot --path . res://tools/play_encounter.tscn -- <out dir>
var out := ""


var _walk_failed := 0


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _wait(60)
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("PLAY shot ", name)


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://play_harness"))
	for f in DirAccess.get_files_at("user://play_harness"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://play_harness/" + f))
	SaveGame._platform_done = true
	SaveGame.legacy_path = ""
	SaveGame.path = "user://play_harness/save.json"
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
	Game.flags["has_pokedex"] = true
	Game.flags["silph_finale_won"] = true
	Game.flags["league_champion"] = true
	var MonCls = preload("res://scripts/stats/mon.gd")
	var team := [["Charizard", ["flamethrower", "fire_blast", "fire_spin", "wing_attack"]], ["Arcanine", ["flamethrower", "fire_blast", "fire_fang", "extreme_speed"]],
		["Lapras", []], ["Machamp", []]]
	Game.state.party.clear()
	for entry in team:
		var m = MonCls.create(entry[0], 100)
		if not (entry[1] as Array).is_empty():
			m.moves = Array(entry[1])
		m.heal_full()
		Game.state.party.append(m)
	for badge in ["boulder_badge", "cascade_badge", "thunder_badge", "rainbow_badge", "soul_badge", "marsh_badge", "volcano_badge", "earth_badge"]:
		Game.flags[badge] = true
	Game.add_item("ultra_ball", 30)
	Game.add_item("full_restore", 10)
	await Transitions.go_to("res://scenes/interiors/seafoam_interiors.tscn", "sf_east_stair", true)
	await _wait(60)
	var stat := get_tree().current_scene.find_child("Static_sf_articuno", true, false)
	if stat != null:
		Game.get_player().global_position = stat.get_parent().to_global(Vector3(9.0, 0, 0.5))
	print("PLAY ready: Seafoam B1F east landing, party Charizard, Arcanine, Lapras, Machamp at Lv100. The game stays open.")
