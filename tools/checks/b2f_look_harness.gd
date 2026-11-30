extends Node
# Captures the Seafoam B2F from five positions and measures the black pixels around the player (feature seafoam-b2f-visuals).
# usage: godot --path . res://tools/checks/b2f_look_harness.tscn -- <out dir> [variant]   (variant: base | no_blocks | no_shadows)
var out := ""
var failed := 0


var _walk_failed := 0


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _wait(60)
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("LOOK shot ", name)


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://look_harness"))
	for f in DirAccess.get_files_at("user://look_harness"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://look_harness/" + f))
	SaveGame._platform_done = true
	SaveGame.legacy_path = ""
	SaveGame.path = "user://look_harness/save.json"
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
	Game.state.party.clear()
	var starter = preload("res://scripts/stats/mon.gd").create("Charmander", 20)
	starter.moves = ["ember"]
	Game.state.party.append(starter)
	var variant := "base"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		variant = args[1]
	await Transitions.go_to("res://scenes/interiors/seafoam_interiors.tscn", "sf_b2f_up", true)
	await _wait(60)
	var room: Node = get_tree().current_scene.find_child("SeafoamB2F", true, false)
	if variant == "no_blocks":
		for n in room.get_node("Props").get_children():
			if String(n.name).begins_with("IceWall") or String(n.name).begins_with("IcePillar"):
				n.visible = false
	if variant == "no_band":
		room.get_node("Room").floor_band_texture = null
	if variant == "bright_walls":
		room.get_node("Room").wall_tint = Color(1, 1, 1)
	if variant == "no_shadows":
		for l in room.find_children("*", "Light3D", true, false):
			l.shadow_enabled = false
		for l in get_tree().current_scene.find_children("*", "DirectionalLight3D", true, false):
			l.shadow_enabled = false
	var spots := [["landing", Vector3(-13.55, 0, 0.45)], ["chamber1", Vector3(-11.0, 0, -4.5)], ["gate1", Vector3(-8.5, 0, 5.85)], ["chamber2", Vector3(-1.0, 0, 0.45)], ["chamber3", Vector3(8.0, 0, -3.0)], ["exit_hall", Vector3(13.5, 0, 0.45)]]
	for sp in spots:
		Game.get_player().global_position = room.to_global(sp[1])
		await _wait(45)
		var img := get_viewport().get_texture().get_image()
		img.save_png(out.path_join("%s_%s.png" % [variant, sp[0]]))
		var black := 0
		var total := 0
		for y in range(100, 560):
			for x in range(410, 870):
				var dx := x - 640
				var dy := y - 330
				if dx * dx + dy * dy <= 230 * 230:
					total += 1
					var c := img.get_pixel(x, y)
					if int(c.r8) + int(c.g8) + int(c.b8) < 18:
						black += 1
		var ratio := float(black) / float(total)
		if ratio >= 0.03:
			failed += 1
		print("LOOK ", "ok " if ratio < 0.03 else "FAIL ", "b2f_floor_black_", sp[0], " ratio=", snappedf(ratio, 0.0001), " (", variant, ")")
	print("LOOK done failed=", failed)
	get_tree().quit(1 if failed > 0 else 0)
