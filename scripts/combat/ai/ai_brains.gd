class_name AiBrains
extends RefCounted



const DATA: = "res://data/ai_brains.json"
const KINDS: = {
	"brawler": preload("res://scripts/combat/ai/ai_brawler.gd"), 
	"caster": preload("res://scripts/combat/ai/ai_caster.gd"), 
	"flyer": preload("res://scripts/combat/ai/ai_flyer.gd"), 
}

static var _rows: Dictionary = {}


static func _load() -> void :
	if not _rows.is_empty():
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if parsed is Dictionary:
		for k in parsed:
			if not String(k).begins_with("_"):
				_rows[k] = parsed[k]



static func ids() -> Array:
	_load()
	return _rows.keys()



static func make(id: String) -> AiBrain:
	_load()
	var row: Dictionary = _rows.get(id, {})
	var kind = KINDS.get(String(row.get("kind", "")), AiBrain)
	var b: AiBrain = kind.new()
	b.id = id if not row.is_empty() else "default"
	b.p = Dictionary(row.get("params", {})).duplicate()
	return b


const WILD_DATA: = "res://data/wild_ai.json"
static var _wild: Dictionary = {}





static func wild_tier(zone: String, level: int, boss: = false) -> String:
	if _wild.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(WILD_DATA))
		_wild = parsed if parsed is Dictionary else {"zones": []}
	if boss:
		return String(_wild.get("boss_tier", "mid")) if _zone_in(zone, _wild.get("boss_zones", [])) else ""
	if not _zone_in(zone, _wild.get("zones", [])):
		return ""
	for row in _wild.get("levels", []):
		if level <= int(row.max):
			return String(row.tier)
	return ""


static func _zone_in(zone: String, list: Array) -> bool:
	for z in list:
		if z == "*" or zone == z or zone.begins_with(String(z) + "_"):
			return true
	return false
