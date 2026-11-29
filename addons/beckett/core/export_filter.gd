@tool
extends EditorExportPlugin





















const ADDON_PREFIX: = "res://addons/beckett/"
const SETTING: = "beckett/strip_from_exports"




const KEEP: = "res://addons/beckett/runtime/beckett_autoload.gd"

var _skipped: = 0
var _bytes: = 0


func _get_name() -> String:
	return "Beckett"


func _export_begin(_features, _is_debug, _path, _flags) -> void :
	_skipped = 0
	_bytes = 0


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void :
	if path == KEEP or not path.begins_with(ADDON_PREFIX):
		return
	if not bool(ProjectSettings.get_setting(SETTING, true)):
		return

	var f: = FileAccess.open(path, FileAccess.READ)
	if f != null:
		_bytes += f.get_length()
		f.close()
	_skipped += 1
	skip()


func _export_end() -> void :
	if _skipped > 0:
		print("[beckett] kept %d editor-only file(s) (%s) out of the export; only the inert runtime autoload ships"
			%[_skipped, String.humanize_size(_bytes)])
