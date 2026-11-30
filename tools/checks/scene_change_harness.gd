extends Node
# Goes into the player's house and back out three times and saves a screenshot after each return,
# to look for marks that stay on screen after a scene change.
# usage: godot --path . res://tools/checks/scene_change_harness.tscn -- <out dir>
var out := ""


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _wait(60)
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("SC shot ", name)


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://sc_harness"))
	for f in DirAccess.get_files_at("user://sc_harness"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sc_harness/" + f))
	SaveGame._platform_done = true
	SaveGame.legacy_path = ""
	SaveGame.path = "user://sc_harness/save.json"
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
	var before := _census()
	for k in 3:
		await Transitions.go_to("res://scenes/interiors/pallet_town_interiors.tscn", "lab", true)
		await _wait(20)
		await Transitions.go_to("res://scenes/world/overworld.tscn", "lab_door", true)
		for f in [1, 4, 10, 25, 60]:
			await _wait(f if f == 1 else 3 if f == 4 else 6 if f == 10 else 15 if f == 25 else 35)
			get_viewport().get_texture().get_image().save_png(out.path_join("lab_%d_f%d.png" % [k, f]))
	var after := _census()
	for k in after:
		if int(after[k]) > int(before.get(k, 0)):
			print("SC grew ", k, " ", before.get(k, 0), " -> ", after[k])
	print("SC done")
	get_tree().quit(0)


# counts nodes by "parent path class : node class" so growth across scene changes shows up
func _census() -> Dictionary:
	var c := {}
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		var owner_scene := "autoload/other"
		var cs := get_tree().current_scene
		if cs != null and (n == cs or cs.is_ancestor_of(n)):
			owner_scene = "scene"
		var key := "%s:%s" % [owner_scene, n.get_class()]
		c[key] = int(c.get(key, 0)) + 1
	return c
