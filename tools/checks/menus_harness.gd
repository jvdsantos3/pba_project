extends Node
# Takes a screenshot of each game menu in the current language (windowed run, needs a GPU).
# usage: godot --path . res://tools/checks/menus_harness.tscn -- <out dir> [<language index>]
# Boots the game, starts a new game in a throw-away save folder and opens the pause menu, party, bag, Pokedex,
# summary, PC, trainer card and options one after another.
var out := ""
var lang := 1


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _wait(35)
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("MENU shot ", name)


func _press(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(3)
	ev = InputEventAction.new()
	ev.action = action
	ev.pressed = false
	Input.parse_input_event(ev)
	await _wait(6)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	if args.size() > 1:
		lang = int(args[1])
	DirAccess.make_dir_recursive_absolute(out)
	# keep the real dev saves out of this run
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://menus_harness"))
	for f in DirAccess.get_files_at("user://menus_harness"):     # start from an empty save
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://menus_harness/" + f))
	SaveGame._platform_done = true
	SaveGame.legacy_path = ""
	SaveGame.path = "user://menus_harness/save.json"
	Settings.set_value("language", lang)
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
	# give the player what a few hours of play would have: a party, the Pokedex, the map
	Game.flags["has_pokedex"] = true
	Game.flags["night_prologue_done"] = true
	if Game.party.is_empty():
		Game.receive_starter("Charmander", 7, null)
	Game.add_item("town_map", 1)
	Game.add_item("potion", 3)
	Game.add_item("poke_ball", 5)
	var hud = Game.get_hud()
	hud.pause_menu.open()
	await _shot("1_pause")
	hud.pause_menu.close()
	await _wait(10)
	hud.open_party()
	await _shot("2_party")
	await _press("pk_back")
	hud.open_bag()
	await _shot("3_bag")
	await _press("pk_back")
	hud.open_pokedex()
	await _shot("4_pokedex")
	await _press("pk_back")
	hud.open_summary(0)
	await _shot("5_summary")
	await _press("pk_back")
	hud.open_pc()
	await _shot("6_pc")
	await _press("pk_back")
	await _press("pk_back")
	var opts = hud.pause_menu._options
	opts.open()
	await _shot("7_options")
	print("MENU done")
	get_tree().quit(0)
