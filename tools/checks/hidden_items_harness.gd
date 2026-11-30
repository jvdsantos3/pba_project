extends Node
# Stands next to each hidden item of Pallet Town and screenshots it (the twinkling star must be visible).
# usage: godot --path . res://tools/checks/hidden_items_harness.tscn -- <out dir>
var out := ""


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _wait(60)
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("HI shot ", name)


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://hi_harness"))
	for f in DirAccess.get_files_at("user://hi_harness"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://hi_harness/" + f))
	SaveGame._platform_done = true
	SaveGame.legacy_path = ""
	SaveGame.path = "user://hi_harness/save.json"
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
	var p = Game.get_player()
	var spots := {"pt1": Vector3(-6.0, 0, 13.2), "pt2": Vector3(17.8, 0, 16.6)}
	for n in spots:
		p.global_position = spots[n]
		await _wait(60)
		get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))
		print("HI shot ", n)
	var cnt := 0
	for n in get_tree().get_nodes_in_group("npc"):
		if n.get_script() != null and "hidden" in n and n.hidden:
			cnt += 1
	print("HI hidden items in group: ", cnt)
	print("HI done")
	get_tree().quit(0)
