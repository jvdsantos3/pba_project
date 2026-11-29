extends RefCounted

const DATA: = "res://data/natural_props.json"
static var _models: = {}

static func models() -> Dictionary:
	if _models.is_empty():
		_models = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _models
