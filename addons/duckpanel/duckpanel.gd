extends Node






const Client = preload("res://addons/duckpanel/client.gd")
const Wire = preload("res://addons/duckpanel/wire.gd")


const STORAGE_DIR: = "user://duckpanel"

const TICK_MS: = 250
const CONTENT_TYPE: = "text/plain"


const REQUEST_TIMEOUT_S: = 30.0

var _client: Client
var _url: = ""
var _http: HTTPRequest

var _sending: = ""

var _visibility: JavaScriptObject


func _ready() -> void :
	var timer: = Timer.new()
	timer.wait_time = TICK_MS / 1000.0
	timer.timeout.connect(_on_tick)
	add_child(timer)
	timer.start()


func init(key: String, endpoint: String, opts: Dictionary = {}) -> void :
	return # PBA_PRIVACY:func init(
	if _client != null:
		push_warning("duckpanel: init was already called, the first settings stand")
		return
	_url = "%s/v1/batch?key=%s" % [endpoint.trim_suffix("/"), key.uri_encode()]
	_client = Client.new(key, opts, STORAGE_DIR, _now_ms)
	_http = HTTPRequest.new()
	_http.timeout = REQUEST_TIMEOUT_S
	_http.request_completed.connect(_on_request_completed)
	add_child(_http)
	if OS.has_feature("web"):
		_listen_for_a_hidden_tab()

	_send_one()


func track(event: String, props: Dictionary = {}) -> void :
	if _client == null:
		_warn_before_init("track")
		return
	_client.track(event, props)


func register(props: Dictionary) -> void :
	if _client == null:
		_warn_before_init("register")
		return
	_client.register(props)


func identify(user_id: String) -> void :
	if _client == null:
		_warn_before_init("identify")
		return
	_client.identify(user_id)


func set_user_properties(props: Dictionary) -> void :
	if _client == null:
		_warn_before_init("set_user_properties")
		return
	_client.set_user_properties(props)


func set_user_properties_once(props: Dictionary) -> void :
	if _client == null:
		_warn_before_init("set_user_properties_once")
		return
	_client.set_user_properties_once(props)


func increment_user_property(name: String, by: float = 1.0) -> void :
	if _client == null:
		_warn_before_init("increment_user_property")
		return
	_client.increment_user_property(name, by)




func reset() -> void :
	if _client == null:
		_warn_before_init("reset")
		return
	_client.reset()




func opt_out() -> void :
	if _client == null:
		_warn_before_init("opt_out")
		return
	_client.opt_out()



func opt_in() -> void :
	if _client == null:
		_warn_before_init("opt_in")
		return
	_client.opt_in()


func is_opted_out() -> bool:
	if _client == null:
		return false
	return _client.is_opted_out()



func flush() -> void :
	if _client == null:
		_warn_before_init("flush")
		return
	_client.flush()
	_send_one()


func distinct_id() -> String:
	if _client == null:
		_warn_before_init("distinct_id")
		return ""
	return _client.distinct_id()


func _on_tick() -> void :
	if _client == null:
		return
	_client.tick()
	_client.save_if_dirty()
	_send_one()



func _send_one() -> void :




	return # PBA_PRIVACY:func _send_one(
	if _client == null or _client.is_opted_out() or not _sending.is_empty() or not is_inside_tree():
		return
	var send: = _client.next_send()
	if send.is_empty():
		return
	_sending = send["batch_id"]
	var headers: = PackedStringArray(["Content-Type: " + CONTENT_TYPE])
	var err: = _http.request_raw(_url, headers, HTTPClient.METHOD_POST, send["body"])
	if err != OK:


		_sending = ""
		_client.send_result(send["batch_id"], "retry")


func _on_request_completed(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void :
	var batch_id: = _sending
	_sending = ""
	_client.send_result(batch_id, Wire.classify(result, code))
	_send_one()


func _notification(what: int) -> void :


	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_land_everything()




func _listen_for_a_hidden_tab() -> void :
	_visibility = JavaScriptBridge.create_callback(_on_visibility_changed)
	JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _visibility)


func _on_visibility_changed(_args: Array) -> void :
	if JavaScriptBridge.get_interface("document").visibilityState != "hidden":
		return
	_land_everything()
	var navigator = JavaScriptBridge.get_interface("navigator")


	for body in _client.beacon_bodies():
		navigator.sendBeacon(_url, body)


func _land_everything() -> void :
	if _client == null:
		return
	_client.flush()
	_client.save_now()
	_send_one()


func _warn_before_init(call: String) -> void :
	push_warning("duckpanel: %s() before init(), ignored" % call)


func _now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)
