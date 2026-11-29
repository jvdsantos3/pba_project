extends SceneTree
# usage: godot --headless --script res://tools/checks/viewer_harness.gd -- <species>
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var sp: String = args[0] if args.size() > 0 else "pikachu"
	var v: Control = load("res://tools/sprite_viewer.gd").new()
	root.add_child(v)
	var ok: bool = v.check(sp)
	quit(0 if ok else 1)
