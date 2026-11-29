extends RefCounted



const MIN_VERSION: = [0, 4, 0]
const MIN_VERSION_TEXT: = "0.4.0"


static func game_version() -> String:
	return String(ProjectSettings.get_setting("application/config/version", "0.0.0"))


static func _parse(v: String) -> Array:
	var out: Array = []
	for part in v.split("."):
		out.append(int(part))
	while out.size() < 3:
		out.append(0)
	return out




static func compatible(d: Dictionary) -> bool:
	var v = d.get("game_version")
	if v == null:
		var st = d.get("state", {})
		return st is Dictionary and st.has("daycare")
	var have: = _parse(String(v))
	for i in 3:
		if have[i] != MIN_VERSION[i]:
			return have[i] > MIN_VERSION[i]
	return true
