extends Node




























const IMPL_PATH: = "res://addons/beckett/runtime/mcp_runtime.gd"
const IMPL_NAME: = "BeckettRuntimeImpl"


func _ready() -> void :


	if not OS.has_feature("editor"):
		return










	for sib in get_tree().root.get_children():
		if sib != self and sib.get_script() == get_script() and sib.get_index() < get_index():
			push_warning("[beckett] duplicate runtime autoload '%s' (twin of '%s'), staying dormant; remove the stale autoload entry from project.godot" % [name, sib.name])
			return






	if not ResourceLoader.exists(IMPL_PATH):
		push_warning("[beckett] runtime implementation not present at %s, so the play/observe loop is off; this is expected in an exported pack and means a half-installed addon anywhere else" % IMPL_PATH)
		return
	var impl = load(IMPL_PATH)
	if impl == null:


		push_warning("[beckett] runtime implementation at %s failed to load, so the play/observe loop is off" % IMPL_PATH)
		return






	for sib in get_tree().root.get_children():
		if sib != self and sib.get_script() == impl:
			push_warning("[beckett] a legacy autoload ('%s') still points straight at %s, staying dormant; re-point it at %s so it stops shipping into your exports" % [sib.name, IMPL_PATH, get_script().resource_path])
			return





	process_mode = Node.PROCESS_MODE_ALWAYS

	var node = impl.new()
	node.name = IMPL_NAME
	add_child(node)
