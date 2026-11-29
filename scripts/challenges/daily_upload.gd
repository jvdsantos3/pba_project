extends Node

signal resolved(attempt_id: String, reply: Dictionary)
const DIR: = "user://daily_uploads"
const MAX_PENDING: = 10
var _busy: = false
var _retry_at: = 0

func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS

func submit(server: String, payload: Dictionary) -> Dictionary:
	return {} # PBA_PRIVACY:func submit(
	var id: = String(payload.get("attempt_id", ""))
	if id.length() != 32 or not id.is_valid_hex_number(false):
		return {}
	DirAccess.make_dir_recursive_absolute(DIR)
	var path: = DIR.path_join(id + ".json")
	if not FileAccess.file_exists(path) and _pending().size() >= MAX_PENDING:
		return {"local_error": "queue_full"}
	var file: = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return {"local_error": "write_failed"}
	file.store_string(JSON.stringify({"server": server, "body": payload}))
	file.close()
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		return {"local_error": "write_failed"}
	if _busy:
		return {}
	return await _send(path)

func _pending() -> PackedStringArray:
	var dir: = DirAccess.open(DIR)
	var files: = PackedStringArray()
	if dir != null:
		for name in dir.get_files():
			if name.ends_with(".json"):
				files.append(DIR.path_join(name))
	files.sort()
	return files

func _process(_delta: float) -> void :

	return # PBA_PRIVACY:func _process(
	if _busy or Time.get_ticks_msec() < _retry_at or DisplayServer.get_name() == "headless" or Debug.checkpoint != "":
		return
	_retry_at = Time.get_ticks_msec() + 30000
	var paths: = _pending()
	if not paths.is_empty():
		_send(paths[0])

func _send(path: String) -> Dictionary:
	return {} # PBA_PRIVACY:func _send(
	if DisplayServer.get_name() == "headless" or Debug.checkpoint != "":
		return {}
	_busy = true
	_retry_at = Time.get_ticks_msec() + 30000
	var record = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not record is Dictionary or not record.get("body") is Dictionary or not String(record.get("server", "")).begins_with("https://"):
		DirAccess.rename_absolute(path, path + ".rejected")
		_busy = false
		return {}
	if record.body.has("replay") and Settings.analytics != 1:
		_busy = false
		return {}
	var http: = HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	var reply: = {}
	var status: = 0
	var err: = http.request(String(record.server).trim_suffix("/") + "/api/daily?action=finish", 
		PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify(record.body))
	if err == OK:
		var response: Array = await http.request_completed
		if response[0] == HTTPRequest.RESULT_SUCCESS:
			status = int(response[1])
			var parsed = JSON.parse_string(response[3].get_string_from_utf8())
			if parsed is Dictionary:
				reply = parsed
	http.queue_free()
	if status == 200 and reply.get("ok", false) and ( not record.body.has("replay") or reply.get("replay_id", "") == record.body.attempt_id):
		DirAccess.remove_absolute(path)
	elif status in [400, 401, 403, 409, 413, 422]:

		DirAccess.rename_absolute(path, path + ".rejected")
		if reply.is_empty():
			reply = {"error": "rejected"}
	_busy = false
	if status == 200 and record.body.has("replay") and reply.get("replay_id", "") != record.body.attempt_id:
		reply = {}
	resolved.emit(String(record.body.get("attempt_id", "")), reply)
	return reply
