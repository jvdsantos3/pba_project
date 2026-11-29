extends RefCounted




const Species: = preload("res://scripts/gift/gift_species.gd")

const ALPHABET: = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CODE_LEN: = 4
const USED_PATH: = "user://gift_fake_used.json"

const FAKE_CODES: = {"STR2": "starter", "ANY2": "any", "TST2": "any"}

static var use_fake: = false





static func check(code: String) -> Dictionary:
	if use_fake:
		return _fake_check(code)
	return await _post({"action": "check", "code": code})



static func redeem(code: String, species: String) -> Dictionary:
	if use_fake:
		return _fake_redeem(code, species)
	return await _post({"action": "redeem", "code": code, "species": species})


static func _post(body: Dictionary) -> Dictionary:
	return {"ok": false, "error": "offline"} # PBA_PRIVACY:static func _post(
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/net.json"))
	var http: = HTTPRequest.new()
	http.timeout = 8.0
	Engine.get_main_loop().root.add_child(http)
	var url: = String(cfg.server).trim_suffix("/") + "/api/gift"
	var err: = http.request(url, PackedStringArray(["Content-Type: application/json"]), 
		HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		http.queue_free()
		return {"ok": false, "error": "offline"}
	var reply: Array = await http.request_completed
	http.queue_free()
	if reply[0] != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "error": "offline"}
	var parsed = JSON.parse_string(reply[3].get_string_from_utf8())
	if not parsed is Dictionary:
		return {"ok": false, "error": "offline"}
	if int(reply[1]) == 200:
		return parsed
	return {"ok": false, "error": String(parsed.get("error", "offline"))}


static func _fake_check(code: String) -> Dictionary:
	var kind: String = FAKE_CODES.get(code, "")
	if kind == "":
		return {"ok": false, "error": "bad_code"}
	if _used().has(code):
		return {"ok": false, "error": "used"}
	return {"ok": true, "kind": kind}


static func _fake_redeem(code: String, species: String) -> Dictionary:
	var c: = _fake_check(code)
	if not c.ok:
		return c
	if not Species.allowed(String(c.kind)).has(species):
		return {"ok": false, "error": "bad_species"}
	var u: = _used()
	u[code] = species
	var f: = FileAccess.open(USED_PATH, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "offline"}
	f.store_string(JSON.stringify(u))
	f.close()
	return {"ok": true}


static func reset_fake() -> void :
	if FileAccess.file_exists(USED_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(USED_PATH))


static func _used() -> Dictionary:
	if not FileAccess.file_exists(USED_PATH):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(USED_PATH))
	return d if d is Dictionary else {}
