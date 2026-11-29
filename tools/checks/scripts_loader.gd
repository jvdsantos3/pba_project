extends Node
# Loads every .gd under res:// (except addons/beckett test helpers are included too) and prints one line per failure.
func _ready() -> void:
	var files: Array[String] = []
	_collect("res://", files)
	var bad := 0
	print("SCRIPTS_CHECKED ", files.size())
	for f in files:
		var s = ResourceLoader.load(f, "", ResourceLoader.CACHE_MODE_IGNORE)
		if s == null or (s is GDScript and not (s as GDScript).can_instantiate()):
			print("SCRIPT_FAIL ", f)
			bad += 1
	get_tree().quit(1 if bad > 0 else 0)
func _collect(dir: String, out: Array[String]) -> void:
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or dir.path_join(d) == "res://tools/checks": continue
		_collect(dir.path_join(d), out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"): out.append(dir.path_join(f))
