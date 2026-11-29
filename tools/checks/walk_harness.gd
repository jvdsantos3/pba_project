extends Node
# RECON-04 AC2 walk: boots the game's main scene, chooses NEW GAME in slot 0 and waits for the first overworld map.
# Run: godot --path . res://tools/checks/walk_harness.tscn [-- --shots <dir>]   (windowed: screenshots need a renderer)
class Watcher extends Node:
	var t := 0.0
	var step := 0
	var shots := ""
	var started := false
	var arrived := 0.0
	func _shot(name: String) -> void:
		if shots == "": return
		DirAccess.make_dir_recursive_absolute(shots)
		get_viewport().get_texture().get_image().save_png(shots.path_join(name + ".png"))
	func _process(delta: float) -> void:
		t += delta
		if int(t) != int(t - delta):
			print("tick ", int(t), " step ", step, " scene ", get_tree().current_scene.scene_file_path if get_tree().current_scene else "none", " state ", get_tree().current_scene.get("state") if get_tree().current_scene else "-")
		var scene := get_tree().current_scene
		if scene == null: return
		if step == 0 and scene.get_script() != null and "state" in scene and int(scene.state) == 2 and t > 2.0:
			print("walk: menu reached after ", snappedf(t, 0.1), "s")
			_shot("1_menu")
			step = 1
			scene.new_game(0)
		elif step == 0 and scene.get_script() != null and "state" in scene and int(scene.state) == 1 and not started:
			started = true
			print("walk: title reached after ", snappedf(t, 0.1), "s")
			_shot("0_title")
			scene._open_menu()
		elif step == 1 and scene.get_script() != null and "state" in scene and int(scene.state) == 4 and t > 8.0 and not scene._intro_skipped:
			print("walk: intro running, skipping")
			_shot("1b_intro")
			scene._skip_intro()
		elif step == 1 and scene.scene_file_path == "res://scenes/world/overworld.tscn" and Game.get_player() != null:
			step = 2
			arrived = t
		elif step == 2 and t - arrived > 8.0:
			var pos: Vector3 = Game.get_player().global_position
			_shot("2_overworld")
			if pos.length() > 0.01:
				print("walk ok: first overworld map loaded, player at ", pos)
				get_tree().quit(0)
			else:
				print("walk fail: player still at the origin")
				get_tree().quit(1)
			step = 3
		if t > 150.0:
			print("walk fail: timeout at step ", step, " scene ", scene.scene_file_path)
			get_tree().quit(1)
func _ready() -> void:
	var w := Watcher.new()
	var args := OS.get_cmdline_user_args()
	if "--shots" in args: w.shots = args[args.find("--shots") + 1]
	get_tree().root.add_child.call_deferred(w)
	get_tree().change_scene_to_file.call_deferred("res://scenes/front/boot.tscn")
