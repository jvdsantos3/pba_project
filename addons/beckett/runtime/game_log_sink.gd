extends RefCounted













const CAP: = 800

var _ring: Array = []
var _dropped: = 0
var _seq: = 0
var _mutex: = Mutex.new()
var _logger: Object = null



func install() -> void :
	if not ClassDB.class_exists("Logger") or not OS.has_method("add_logger"):
		return
	var src: = "\n".join([
		"extends Logger", 
		"var host", 
		"func _log_message(message, error):", 
		"\tif host != null: host._on_message(message, error)", 
		"func _log_error(function, file, line, code, rationale, editor_notify, error_type, script_backtraces):", 
		"\tif host != null: host._on_error(function, file, line, code, rationale, error_type, script_backtraces)", 
	])
	var gd: = GDScript.new()
	gd.source_code = src
	if gd.reload() != OK:
		return
	var sink: Object = gd.new()
	if sink == null:
		return
	sink.set("host", self)
	_logger = sink
	OS.call("add_logger", _logger)


func uninstall() -> void :
	if _logger != null:


		OS.call("remove_logger", _logger)
		_logger = null



func _on_message(message: String, error: bool) -> void :
	_push({"type": "stderr" if error else "print", "t": Time.get_ticks_msec(), "text": message})




func _on_error(function: String, file: String, line: int, code: String, rationale: String, error_type: int, script_backtraces: Array) -> void :
	var bt: = ""
	for b in script_backtraces:



		if b is Object and b.has_method("format") and b.has_method("is_empty") and not b.is_empty():
			bt += b.format(0, 2)
	_push({
		"type": _err_type_name(error_type), 
		"t": Time.get_ticks_msec(), 
		"function": function, "file": file, "line": line, 
		"rationale": rationale if str(rationale) != "" else code, 
		"backtrace": bt, 
	})


func _err_type_name(t: int) -> String:


	match t:
		1:
			return "warning"
		2:
			return "script"
		3:
			return "shader"
		_:
			return "error"


func _push(e: Dictionary) -> void :
	_mutex.lock()
	_seq += 1
	e["seq"] = _seq
	_ring.append(e)
	if _ring.size() > CAP:
		_ring.pop_front()
		_dropped += 1
	_mutex.unlock()



func snapshot(msg: Dictionary) -> Dictionary:
	var level: = str(msg.get("level", "error")).to_lower()
	var needle: = str(msg.get("filter", ""))
	var limit: int = maxi(1, int(msg.get("limit", 100)))
	_mutex.lock()
	var snap: Array = _ring.duplicate()
	var dropped: = _dropped
	if bool(msg.get("clear", false)):
		_ring.clear()
		_dropped = 0
	_mutex.unlock()
	var out: Array = []
	for e in snap:
		if not _level_pass(str(e.get("type", "")), level):
			continue
		if needle != "" and _entry_text(e).findn(needle) == -1:
			continue
		out.append(e)
	if out.size() > limit:
		out = out.slice(out.size() - limit, out.size())


	return {"ok": true, "entries": out, "count": out.size(), "dropped": dropped, "buffer_size": snap.size(), "capture_active": _logger != null}


func _level_pass(ty: String, level: String) -> bool:
	if level == "all":
		return true
	var is_err: = ty == "error" or ty == "script" or ty == "shader"
	if level == "warning":
		return is_err or ty == "warning"
	return is_err


func _entry_text(e: Dictionary) -> String:
	if e.has("text"):
		return str(e["text"])
	return "%s %s %s" % [str(e.get("file", "")), str(e.get("rationale", "")), str(e.get("backtrace", ""))]






func mark() -> int:
	_mutex.lock()
	var s: = _seq
	_mutex.unlock()
	return s



func capture_active() -> bool:
	return _logger != null






func echo_since(m: int, cap: int = 8) -> Array:
	_mutex.lock()
	var snap: Array = _ring.duplicate()
	_mutex.unlock()
	var out: Array = []
	var total: = 0
	for e in snap:
		if int(e.get("seq", 0)) <= m:
			continue
		var ty: = str(e.get("type", ""))
		if ty == "print" or ty == "stderr":
			continue
		total += 1
		if out.size() < cap:
			var entry: = {
				"severity": ty, 
				"message": str(e.get("rationale", "")), 
				"where": "%s:%d in %s" % [str(e.get("file", "")), int(e.get("line", 0)), str(e.get("function", ""))], 
			}
			var bt: = str(e.get("backtrace", ""))
			if not bt.is_empty():
				entry["backtrace"] = bt.substr(0, 400)
			out.append(entry)
	if total > out.size():
		out.append({"severity": "note", "message": "+%d more engine error(s) in this window - see logs_read (editor) / game_logs (game)" % (total - out.size())})
	return out
