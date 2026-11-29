extends RefCounted





const Wire = preload("res://addons/duckpanel/wire.gd")
const Version = preload("res://addons/duckpanel/version.gd")

const SDK_NAME: = "godot"


const SESSION_TIMEOUT_MS: = 30 * 60 * 1000


const SAVE_INTERVAL_MS: = 1000

var _key: String
var _storage_dir: String
var _clock: Callable
var _flush_at: int
var _flush_interval_ms: int
var _max_queued_events: int

var _distinct: String

var _anon: String
var _session_id: String
var _last_track_at: int
var _last_build_at: int
var _super_props: = {}
var _auto_props: = {}
var _queue: Array = []
var _outbox: Array = []
var _dropped: = 0

var _opted_out: = false

var _in_flight: = ""

var _dirty: = false
var _last_save_at: = 0


func _init(key: String, opts: Dictionary, storage_dir: String, clock_ms: Callable) -> void :
	_key = key
	_storage_dir = storage_dir.trim_suffix("/")
	_clock = clock_ms
	_flush_at = clampi(int(opts.get("flush_at", 50)), 1, 500)
	_flush_interval_ms = int(opts.get("flush_interval_ms", 10000))
	_max_queued_events = int(opts.get("max_queued_events", 10000))
	_session_id = Wire.uuid4()
	_auto_props = _make_auto_props(str(opts.get("app_version", "")))
	_load()
	_last_track_at = _now()
	_last_build_at = _last_track_at


func track(event: String, props: Dictionary = {}) -> void :
	if _opted_out:
		return
	var now: = _now()
	if now - _last_track_at >= SESSION_TIMEOUT_MS:
		_session_id = Wire.uuid4()
	_last_track_at = now


	var merged: = _super_props.duplicate()
	merged.merge(_auto_props, true)
	merged["$session_id"] = _session_id
	merged.merge(props, true)


	merged = merged.duplicate(true)

	var reason: = Wire.invalid_reason(event, merged)
	if not reason.is_empty():
		push_warning("duckpanel: refused the event '%s': %s" % [event, reason])
		return

	_queue.append({"event": event, "time": now, "distinct_id": _distinct, "props": merged})
	_dirty = true
	_trim()
	if _queue.size() >= _flush_at:
		_build_batch()


func register(props: Dictionary) -> void :
	if _opted_out:
		return
	_super_props.merge(props.duplicate(true), true)
	_dirty = true




func identify(user_id: String) -> void :
	if _opted_out:
		return
	if user_id.is_empty():
		push_warning("duckpanel: identify() needs a user id, ignored")
		return
	if user_id == _distinct:
		return
	_distinct = user_id
	track("$identify", {"$anon_distinct_id": _anon})



func set_user_properties(props: Dictionary) -> void :
	track("$set", {"$set": props})


func set_user_properties_once(props: Dictionary) -> void :
	track("$set_once", {"$set_once": props})


func increment_user_property(name: String, by: float = 1.0) -> void :
	track("$add", {"$add": {name: by}})




func reset() -> void :
	_anon = Wire.uuid4()
	_distinct = _anon
	_super_props = {}
	_session_id = Wire.uuid4()
	_last_track_at = _now()
	_dirty = true


func distinct_id() -> String:
	return _distinct





func opt_out() -> void :
	_opted_out = true
	_queue = []
	_outbox = []
	_dropped = 0
	_dirty = true
	save_now()




func opt_in() -> void :
	_opted_out = false
	_dirty = true
	save_now()


func is_opted_out() -> bool:
	return _opted_out



func save_if_dirty() -> void :
	if not _dirty or _now() - _last_save_at < SAVE_INTERVAL_MS:
		return
	_save()



func save_now() -> void :
	_save()





func beacon_bodies() -> Array[String]:
	var bodies: Array[String] = []
	if _opted_out:
		return bodies
	_build_batch()
	for entry in _outbox:
		bodies.append(entry["body"])
	return bodies



func flush() -> void :
	_build_batch()



func tick() -> void :
	if _queue.is_empty():
		return
	if _now() - _last_build_at >= _flush_interval_ms:
		_build_batch()



func next_send() -> Dictionary:
	if _opted_out or not _in_flight.is_empty():
		return {}
	var now: = _now()
	for entry in _outbox:
		if entry["next_at"] <= now:
			_in_flight = entry["batch_id"]
			return {"batch_id": entry["batch_id"], "body": Wire.encode(entry["body"])}
	return {}


func send_result(batch_id: String, result: String) -> void :
	if _in_flight == batch_id:
		_in_flight = ""
	for entry in _outbox:
		if entry["batch_id"] != batch_id:
			continue
		_dirty = true
		match result:
			"ok":
				_outbox.erase(entry)


				_dropped = maxi(0, _dropped - int(entry["reported"]))
			"drop":
				_outbox.erase(entry)
			_:

				entry["next_at"] = _now() + Wire.backoff_ms(entry["attempts"], randf())
				entry["attempts"] += 1
		return



func pending_events() -> int:
	var total: = _queue.size()
	for entry in _outbox:
		total += entry["count"]
	return total


func outbox_size() -> int:
	return _outbox.size()


func _build_batch() -> void :
	if _queue.is_empty():
		return
	var events: = _queue.slice(0, _flush_at)
	var batch_id: = Wire.uuid4()
	var sdk: = {"name": SDK_NAME, "version": Version.VERSION}
	if _dropped > 0:
		sdk["dropped"] = _dropped
	var reported: = _dropped
	var body: = JSON.stringify({"batch_id": batch_id, "sdk": sdk, "events": events})
	if body.is_empty():

		_dropped += events.size()
		_queue = _queue.slice(events.size())
		return
	_queue = _queue.slice(events.size())

	_outbox.append({
		"batch_id": batch_id, 
		"body": body, 
		"attempts": 0, 
		"next_at": 0, 
		"count": events.size(), 
		"reported": reported, 
	})
	_dirty = true
	_last_build_at = _now()





func _trim() -> void :
	var total: = pending_events()
	while total > _max_queued_events and not _outbox.is_empty():
		var oldest: Dictionary = _outbox.pop_front()
		_dropped += oldest["count"]
		total -= oldest["count"]
	while total > _max_queued_events and not _queue.is_empty():
		_queue.pop_front()
		_dropped += 1
		total -= 1



func _file_path() -> String:
	return "%s/%s.json" % [_storage_dir, _key]




func _load() -> void :
	_distinct = Wire.uuid4()
	_anon = _distinct
	_super_props = {}
	_queue = []
	_outbox = []
	_dropped = 0
	_opted_out = false
	var path: = _file_path()
	if not FileAccess.file_exists(path):
		push_warning("duckpanel: no saved state at %s, starting fresh" % path)
		return


	var json: = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_warning("duckpanel: %s is not a saved state, starting fresh" % path)
		return
	var saved: Dictionary = json.data
	if typeof(saved.get("distinct_id")) == TYPE_STRING and not str(saved["distinct_id"]).is_empty():
		_distinct = saved["distinct_id"]
		_anon = str(saved.get("anon_id", _distinct))
	if typeof(saved.get("super")) == TYPE_DICTIONARY:
		_super_props = saved["super"]
	if typeof(saved.get("queue")) == TYPE_ARRAY:
		_queue = saved["queue"]
	if typeof(saved.get("outbox")) == TYPE_ARRAY:
		_outbox = saved["outbox"]
	_dropped = int(saved.get("dropped", 0))
	_opted_out = bool(saved.get("opted_out", false))

	for event in _queue:
		event["time"] = int(event["time"])
	for entry in _outbox:
		for field in ["attempts", "next_at", "count", "reported"]:
			entry[field] = int(entry.get(field, 0))



	if _opted_out:
		_queue = []
		_outbox = []
		_dropped = 0
		_dirty = true




func _save() -> void :
	_last_save_at = _now()
	DirAccess.make_dir_recursive_absolute(_storage_dir)
	var path: = _file_path()
	var text: = JSON.stringify({
		"distinct_id": _distinct, 
		"anon_id": _anon, 
		"super": _super_props, 
		"queue": _queue, 
		"outbox": _outbox, 
		"dropped": _dropped, 
		"opted_out": _opted_out, 
	})
	if text.is_empty():
		push_warning("duckpanel: cannot serialize the state at %s" % path)
		return
	var file: = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("duckpanel: cannot write %s (%s)" % [path + ".tmp", error_string(FileAccess.get_open_error())])
		return
	file.store_string(text)
	file.close()
	var err: = DirAccess.rename_absolute(path + ".tmp", path)
	if err != OK:
		push_warning("duckpanel: cannot replace %s (%s)" % [path, error_string(err)])
		return
	_dirty = false


func _make_auto_props(app_version: String) -> Dictionary:
	var screen: = DisplayServer.screen_get_size()
	var version: = app_version
	if version.is_empty():
		version = str(ProjectSettings.get_setting("application/config/version", ""))
	var props: = {
		"$platform": OS.get_name().to_lower(), 
		"$os": (OS.get_name() + " " + OS.get_version()).strip_edges(), 
		"$screen": "%dx%d" % [screen.x, screen.y], 
		"$locale": OS.get_locale(), 
	}
	if not version.is_empty():
		props["$app_version"] = version
	return props


func _now() -> int:
	return int(_clock.call())
