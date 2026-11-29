extends Node








const APP_ID: = 1572222411435413524

const MIN_PUSH_SEC: = 5.0
const POLL_SEC: = 1.0

const MAX_TEXT: = 128

var available: = false
var _rpc: Object
var _poll: = 0.0
var _since_push: = 99.0
var _pending: = {}
var _sent: = {}
var _streamer: Node



static func asset_key(species: String) -> String:
	var out: = ""
	for c in species.to_lower().replace("'", "").replace(".", ""):
		out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	return out.trim_prefix("_").trim_suffix("_")


func _ready() -> void :
	set_process(false) # PBA_PRIVACY:func _ready(
	return # PBA_PRIVACY:func _ready(
	if DisplayServer.get_name() == "headless" or not OS.has_feature("pc") or not Engine.has_singleton("DiscordRPC"):
		set_process(false)
		return
	_rpc = Engine.get_singleton("DiscordRPC")
	available = true
	_rpc.set_app_id(APP_ID)
	_rpc.set_start_timestamp(int(Time.get_unix_time_from_system()))
	Settings.changed.connect(_on_setting)


func _on_setting(key: String) -> void :
	if key == "discord":
		_sent = {}
		_since_push = MIN_PUSH_SEC


func _process(delta: float) -> void :
	_rpc.run_callbacks()
	_since_push += delta
	_poll += delta
	if _poll < POLL_SEC:
		return
	_poll = 0.0
	_pending = _compose() if Settings.discord else {"details": "", "state": "", "large_image": "", "large_text": "", "small_image": "", "small_text": ""}
	if _pending != _sent and _since_push >= MIN_PUSH_SEC:
		_push(_pending)


func _push(s: Dictionary) -> void :
	_rpc.set_details(String(s.details))
	_rpc.set_state(String(s.state))
	_rpc.set_large_image(String(s.large_image))
	_rpc.set_large_image_text(String(s.large_text))
	_rpc.set_small_image(String(s.small_image))
	_rpc.set_small_image_text(String(s.small_text))
	_rpc.refresh()
	print("[discord] ", s.details, " | ", s.state, " | img=", s.large_image, " | working=", _rpc.get_is_discord_working())
	_sent = s.duplicate()
	_since_push = 0.0


func _compose() -> Dictionary:
	var title: = String(ProjectSettings.get_setting("application/config/name", "Pokémon"))
	var s: = {"details": "In the main menu", "state": "", "large_image": "logo", "large_text": title, 
		"small_image": "", "small_text": ""}
	if Game.get_player() == null:
		return s
	s.details = _where()
	var team: Array = []
	var lead: = ""
	for m in Game.party:
		if m == null or m.egg:
			continue
		if lead == "":
			lead = "%s Lv%d" % [m.species, m.level]
			s.large_image = asset_key(String(m.species))
			s.large_text = "Lead: " + lead
			s.small_image = "logo"
			s.small_text = title
		team.append("%s Lv%d" % [m.species, m.level])
	s.state = _fit(team)
	return s



func _where() -> String:
	if Battle.in_battle:
		var tb = Battle.trainer_battle
		if tb is Dictionary and not tb.is_empty():
			return "Battle vs %s" % String(tb.get("name", "a trainer"))
		return "In a wild battle"
	if _streamer == null or not is_instance_valid(_streamer):
		_streamer = get_tree().get_first_node_in_group("zone_streamer")
	var zone: = String(_streamer.active_name()) if _streamer != null else ""
	return "Exploring %s" % zone.capitalize() if zone != "" else "Exploring"



func _fit(team: Array) -> String:
	var line: = ", ".join(team)
	if line.length() <= MAX_TEXT:
		return line
	return ", ".join(team.map( func(t: String): return t.get_slice(" Lv", 0))).left(MAX_TEXT)
