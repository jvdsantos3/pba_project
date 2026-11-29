@tool
extends Node
class_name BeckettRuntimeBridge










var running: bool = false
var port: int = 8771



var expected_token: String = ""

var _tcp: = TCPServer.new()
var _peer: StreamPeerTCP = null
var _pending: StreamPeerTCP = null
var _pending_buf: = PackedByteArray()
var _pending_t0: = 0
var _seq: int = 0









var on_ready_queue: Array = []
var on_ready_report: Array = []
var _on_ready_deadline: = 0
const ON_READY_GRACE_MS: = 4000


func start(p_port: int, bind_address: String = "127.0.0.1") -> int:
	stop()
	var err: = _tcp.listen(p_port, bind_address)
	if err == OK:
		port = _tcp.get_local_port()
		running = true
	return err


func stop() -> void :
	running = false
	if _peer != null:
		_peer.disconnect_from_host()
		_peer = null
	if _pending != null:
		_pending.disconnect_from_host()
		_pending = null
	if _tcp.is_listening():
		_tcp.stop()


func _process(_delta: float) -> void :
	poll_once()











func poll_once() -> void :
	if not running:
		return
	if _tcp.is_connection_available():
		var p: = _tcp.take_connection()
		if p != null:
			p.set_no_delay(true)
			if _pending != null:
				_pending.disconnect_from_host()
			_pending = p
			_pending_buf = PackedByteArray()
			_pending_t0 = Time.get_ticks_msec()
	_pump_pending()
	if _peer != null:
		_peer.poll()
		var st: = _peer.get_status()
		if st == StreamPeerTCP.STATUS_ERROR or st == StreamPeerTCP.STATUS_NONE:
			_peer = null
	if not on_ready_queue.is_empty() and _peer != null:
		_drain_on_ready()






func _drain_on_ready() -> void :
	var still: Array = []
	for item in on_ready_queue:
		var d: Dictionary = item
		var cmd: = {"cmd": "set", "prop": str(d.get("property", "")), "value": d.get("value")}
		for k in ["path", "class", "name", "text", "nth", "under"]:
			if d.has(k):
				cmd[k] = d[k]
		var r: Dictionary = send_command(cmd)
		var err: = str(r.get("error", ""))
		var not_there: = err.contains("not found") or err.contains("no node matches")
		if not bool(r.get("ok", false)) and not_there and Time.get_ticks_msec() < _on_ready_deadline:
			still.append(d)
			continue
		on_ready_report.append(_on_ready_entry(d, r))
	on_ready_queue = still
	if not on_ready_queue.is_empty() and Time.get_ticks_msec() >= _on_ready_deadline:
		for d in on_ready_queue:
			on_ready_report.append(_on_ready_entry(d, {
				"ok": false, 
				"error": "target never appeared within %d ms of the game connecting" % ON_READY_GRACE_MS, 
			}))
		on_ready_queue = []


func _on_ready_entry(d: Dictionary, r: Dictionary) -> Dictionary:
	var entry: = {
		"target": str(d.get("path", d.get("name", d.get("class", "?")))), 
		"property": str(d.get("property", "")), 
		"ok": bool(r.get("ok", false)), 
	}
	if r.has("after"):
		entry["after"] = r.get("after")
	if r.has("error"):
		entry["error"] = str(r.get("error"))
	return entry



func queue_on_ready(items: Array) -> void :
	on_ready_queue = items.duplicate()
	on_ready_report = []
	_on_ready_deadline = Time.get_ticks_msec() + ON_READY_GRACE_MS




func on_ready_status() -> Dictionary:
	if on_ready_report.is_empty() and on_ready_queue.is_empty():
		return {}
	var failed: = 0
	for e in on_ready_report:
		if not bool((e as Dictionary).get("ok", false)):
			failed += 1
	return {
		"applied": on_ready_report, 
		"pending": on_ready_queue.size(), 
		"failed": failed, 
	}





func _pump_pending() -> void :
	if _pending == null:
		return
	_pending.poll()
	var st: = _pending.get_status()
	if st == StreamPeerTCP.STATUS_ERROR or st == StreamPeerTCP.STATUS_NONE:
		_pending = null
		return
	if st != StreamPeerTCP.STATUS_CONNECTED:
		if Time.get_ticks_msec() - _pending_t0 > 3000:
			_pending.disconnect_from_host()
			_pending = null
		return
	var avail: = _pending.get_available_bytes()
	if avail > 0:
		var res: Array = _pending.get_partial_data(avail)
		if res[0] == OK:
			_pending_buf.append_array(res[1])
	var nl: = _pending_buf.find(10)
	if nl == -1:



		if Time.get_ticks_msec() - _pending_t0 > 1500:
			if expected_token.is_empty():
				_promote()
			else:
				_pending.disconnect_from_host()
				_pending = null
		return
	var line: = _pending_buf.slice(0, nl).get_string_from_utf8()
	_pending_buf = _pending_buf.slice(nl + 1)
	var parsed: Variant = JSON.parse_string(line)
	var has_hello: bool = parsed is Dictionary and (parsed as Dictionary).has("hello")
	if expected_token.is_empty():
		_promote()
		return
	if has_hello and _secure_equals(str((parsed as Dictionary).get("hello", "")), expected_token):
		_promote()
		return
	push_warning("[beckett] runtime channel: rejected a peer with a missing/invalid handshake token")
	_pending.disconnect_from_host()
	_pending = null


func _promote() -> void :
	_peer = _pending
	_pending = null
	_pending_buf = PackedByteArray()


	if not on_ready_queue.is_empty():
		_on_ready_deadline = Time.get_ticks_msec() + ON_READY_GRACE_MS




static func _secure_equals(a: String, b: String) -> bool:
	var ab: = a.to_utf8_buffer()
	var bb: = b.to_utf8_buffer()
	var diff: = ab.size() ^ bb.size()
	for i in mini(ab.size(), bb.size()):
		diff |= ab[i] ^ bb[i]
	return diff == 0


func is_game_connected() -> bool:
	if _peer == null:
		return false
	_peer.poll()
	return _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED














const EMBED_MODE_SETTING: = "run/window_placement/game_embed_mode"




const GAME_VIEW_NOTE: = ("capture and input work in both modes (Beckett reads the game's own"
	+ " viewport and injects events in-process, never through the OS window). Embedded"
	+ " caveats: the Game workspace's Suspend button stops the whole SceneTree, so every"
	+ " runtime call times out until you resume; the game cannot go fullscreen or move/resize"
	+ " its window; and frames come back sized to the workspace, not to the project resolution.")




static func game_view_state() -> Dictionary:


	if not Engine.is_editor_hint():
		return _game_view("unknown", "unknown", "not running inside the editor, so the Game workspace settings are unreadable")





	if not ClassDB.class_has_integer_constant("DisplayServer", "FEATURE_WINDOW_EMBEDDING"):
		return _game_view("windowed", "own_window", 
			"this Godot build exposes no DisplayServer.FEATURE_WINDOW_EMBEDDING, so it cannot embed the game at all")
	if not DisplayServer.has_feature(ClassDB.class_get_integer_constant("DisplayServer", "FEATURE_WINDOW_EMBEDDING")):
		return _game_view("windowed", "own_window", 
			"this display server (%s) does not advertise window embedding, so the game always runs in its own window" % DisplayServer.get_name())

	var es: Object = EditorInterface.get_editor_settings()
	if es == null or not es.has_method("has_setting") or not bool(es.call("has_setting", EMBED_MODE_SETTING)):
		return _game_view("unknown", "unknown", "editor setting %s is not present on this build" % EMBED_MODE_SETTING)
	return _game_view_from_setting(es, int(es.call("get_setting", EMBED_MODE_SETTING)))








static func _game_view_from_setting(es: Object, mode: int) -> Dictionary:
	var where: = "Editor Settings > Run > Window Placement > Game Embed Mode"





	if mode != -1 and OS.has_feature("android"):
		return _game_view("unknown", "unknown", 
			"%s = %d on the Android editor, which rebinds these values to its own hint set (Auto by screen size / Enabled); treat as unknown" % [where, mode])
	match mode:
		-1:
			return _game_view("windowed", "own_window", "%s = Disabled" % where)
		1:
			return _game_view("embedded", "main", "%s = Embed Game" % where)
		2:
			return _game_view("embedded", "floating", "%s = Make Game Workspace Floating" % where)
		0:
			return _game_view_per_project(es, where)
	return _game_view("unknown", "unknown", 
		"%s = %d, a value this build introduced; treat as unknown" % [where, mode])




static func _game_view_per_project(es: Object, where: String) -> Dictionary:
	if not es.has_method("get_project_metadata"):
		return _game_view("unknown", "unknown", 
			"%s = Use Per-Project Configuration, but EditorSettings on this build has no get_project_metadata to resolve it with" % where)
	var embed: = _game_view_flag(es, "embed_on_play")
	var floating: = _game_view_flag(es, "make_floating_on_play")
	var src: = "%s = Use Per-Project Configuration, resolved from this project's Game workspace metadata: embed_on_play=%s (%s), make_floating_on_play=%s (%s)" % [
		where, str(bool(embed["value"])).to_lower(), str(embed["origin"]), 
		str(bool(floating["value"])).to_lower(), str(floating["origin"]), 
	]
	if not bool(embed["value"]):
		return _game_view("windowed", "own_window", src)
	return _game_view("embedded", "floating" if bool(floating["value"]) else "main", src)







static func _game_view_flag(es: Object, key: String) -> Dictionary:
	var with_true: = bool(es.call("get_project_metadata", "game_view", key, true))
	var with_false: = bool(es.call("get_project_metadata", "game_view", key, false))
	if with_true == with_false:
		return {"value": with_true, "origin": "set in this project"}





	return {"value": true, "origin": "engine default, never set here"}


static func _game_view(mode: String, placement: String, source: String) -> Dictionary:
	return {"mode": mode, "placement": placement, "source": source, "note": GAME_VIEW_NOTE}








func send_command(cmd: Dictionary, timeout_ms: int = 4000) -> Dictionary:
	if not is_game_connected():
		return {"ok": false, "error": "game not running (no runtime connection). Call play_scene first, then wait_until condition=game_connected."}
	_seq += 1
	var id: = _seq
	var tagged: = cmd.duplicate()
	tagged["_id"] = id
	_peer.put_data((JSON.stringify(tagged) + "\n").to_utf8_buffer())

	var buf: = PackedByteArray()
	var t0: = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < timeout_ms:
		_peer.poll()
		if _peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			return {"ok": false, "error": "runtime disconnected mid-request"}
		var avail: = _peer.get_available_bytes()
		if avail > 0:
			var res: Array = _peer.get_partial_data(avail)
			if res[0] == OK:
				buf.append_array(res[1])
				while true:
					var nl: = buf.find(10)
					if nl == -1:
						break
					var s: = buf.slice(0, nl).get_string_from_utf8()
					buf = buf.slice(nl + 1)
					var parsed: Variant = JSON.parse_string(s)





					if parsed is Dictionary and (parsed as Dictionary).has("hello"):
						continue


					if parsed is Dictionary and int((parsed as Dictionary).get("_id", id)) == id:
						return parsed

		OS.delay_msec(4)
	return {"ok": false, "error": _timeout_error(timeout_ms)}







static func _timeout_error(timeout_ms: int) -> String:
	return _timeout_message(timeout_ms, game_view_state())





static func _timeout_message(timeout_ms: int, gv: Dictionary) -> String:
	var msg: = "runtime timeout after %d ms" % timeout_ms
	if str(gv.get("mode", "")) == "embedded":
		msg += (" - the game is running EMBEDDED in the editor's Game workspace (placement: %s),"
			+ " so the likeliest cause is its Suspend button: suspending stops the entire SceneTree,"
			+ " this channel included, and every runtime call then times out with no other symptom."
			+ " Press Suspend again (or Next Frame) and retry. This is NOT time_control op=freeze,"
			+ " which pauses the game and leaves the channel answering.") % str(gv.get("placement", "?"))
	return msg
