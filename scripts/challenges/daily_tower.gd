extends Node3D
















const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
const Dex: = preload("res://scripts/dex.gd")
const Picker: = preload("res://scripts/ui/pc_panel.gd")
const ProfileScreen: = preload("res://scripts/ui/daily_profile.gd")
const ResultScreen: = preload("res://scripts/ui/daily_result.gd")

const LEVEL: = 20
const POOL_SIZE: = 30
const RARE_COUNT: = 2
const TRAINER_CLASS: = "youngster"
const TRAINER_NAME: = "Daily Challenger"
const ARENA: = Vector3(0, 0, -2)
const RATING_WORDS: = ["FRUSTRATING", "MEEH", "OK", "GREAT", "EPIC"]
const W: = 760.0
const H: = 620.0

var day: = ""
var level: = LEVEL
var pool: Array = []
var foe: Array = []
var _trainer: Node3D
var _rng: = RandomNumberGenerator.new()

var panel: Control
var picker: Control
var status: Label
var choose_button: ClubUi.ClubButton
var board_rows: VBoxContainer
var board_status: Label
var board_tabs: = {}
var board_kind: = "time"
var busy: = false
var last_result: = {}
var _profiling: = false
var _load_version: = 0
var credential: = ""
var player_id: = ""

var difficulty: = "medium"
var difficulty_buttons: = {}
var _armed_frame: = -1


func _ready() -> void :
	add_to_group("daily_tower_room")
	_roll()
	_build_ui()


	var ring: = get_tree().get_first_node_in_group("tower_ring") as Node
	if ring != null:
		ring.set("cam_area", Vector2(14, 10))
	_spawn_opponent()

	if not Game.flags.get("daily_profile", false):
		var profile: = ProfileScreen.new()
		profile.done.connect(_on_profile)
		panel.add_child(profile)
		_profiling = true
		panel.show()
		Game.menu_open = true
		Game.get_player().controls_enabled = false





static func today_seed() -> String:
	return Time.get_date_string_from_system(true)


func _roll() -> void :
	day = today_seed()
	_rng.seed = hash("daily_tower:" + day)
	level = LEVEL
	pool = []
	foe = []
	var roster: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/daily_roster.json"))
	var eligible: = func(species): return not rental_moves(String(species)).is_empty()
	var common: Array = (roster.get("common", []) as Array).filter(eligible)
	var rare: Array = (roster.get("rare", []) as Array).filter(eligible)
	_shuffle(common)
	_shuffle(rare)

	var picks: Array = rare.slice(0, RARE_COUNT)
	var leftovers: Array = rare.slice(RARE_COUNT) + common
	_shuffle(leftovers)
	picks.append_array(leftovers.slice(0, POOL_SIZE - picks.size()))
	for i in picks.size():
		pool.append(_rental("d%02d" % i, String(picks[i])))

	var rest: Array = leftovers.slice(picks.size() - RARE_COUNT)
	_shuffle(rest)
	for i in 3:
		foe.append(_rental("f%d" % i, String(rest[i])))


func _shuffle(a: Array) -> void :
	for i in range(a.size() - 1, 0, -1):
		var j: = _rng.randi_range(0, i)
		var swap = a[i]
		a[i] = a[j]
		a[j] = swap



func _rental(id: String, species: String) -> Dictionary:
	var base: Dictionary = Dex.species(species).get("base", {})
	return {"id": id, "species": species, "level": level, 
		"moves": rental_moves(species), 
		"attack_stat": "spa" if int(base.get("spa", 0)) > int(base.get("atk", 0)) else "atk"}




static func rental_moves(species: String) -> Array:
	var sp: = Dex.species(species)
	var candidates: Array = []
	for entry in sp.get("learnset", []):
		if int(entry[0]) <= LEVEL and not candidates.has(entry[1]):
			candidates.append(entry[1])
	for id in sp.get("tm", []):
		if not candidates.has(id):
			candidates.append(id)
	candidates = candidates.filter( func(id): return not Dex.move(String(id)).is_empty())
	candidates.sort_custom( func(a, b):
		var ap: = int(Dex.move(String(a)).get("power", 0))
		var bp: = int(Dex.move(String(b)).get("power", 0))
		return ap > bp if ap != bp else String(a) < String(b))
	var attacks: = candidates.filter( func(id):
		var move: = Dex.move(String(id))
		return move.get("category", "status") != "status" and int(move.get("power", 0)) > 0)
	var stab: = attacks.filter( func(id): return Dex.move(String(id)).get("type", "") in sp.get("types", []))
	if attacks.size() < 2 or stab.is_empty():
		return []
	var selected: Array = [stab[0]]
	for id in attacks:
		if not selected.has(id):
			selected.append(id)
		if selected.size() == 4:
			return selected
	for id in candidates:
		if not selected.has(id):
			selected.append(id)
		if selected.size() == 4:
			break
	return selected



func _challenge() -> Dictionary:
	var teams: = {}
	for tier in ["easy", "medium", "hard"]:
		teams[tier] = foe
	return {"id": "daily_tower_" + day, "revision": 1, "mode": "rental", "name": TRAINER_NAME, 
		"trainer_class": TRAINER_CLASS, "level": level, "pool_revision": 2, 
		"arena_id": "neutral", "arena_revision": 1, "teams": teams}




func _spawn_opponent() -> void :
	_trainer = preload("res://scenes/npc.tscn").instantiate()
	_trainer.name = "DailyOpponent"
	_trainer.position = ARENA + Vector3(9, 0, 0)
	_trainer.set("npc_name", TRAINER_NAME)
	_trainer.set("lines", PackedStringArray(["Same three for everyone today.", "Beat them before the day ends."]))
	_trainer.set("sprite_sheet", load("res://assets/sprites/npc_%s.png" % TRAINER_CLASS))
	get_parent().add_child.call_deferred(_trainer)




func _build_ui() -> void :
	UiKit.setup_input()
	var layer: = CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	panel = Control.new()
	panel.theme = UiKit.theme()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(panel)
	var shade: = ColorRect.new()
	shade.color = Color(UiKit.SLATE_950, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(shade)


	var center: = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var frame: = Panel.new()
	frame.custom_minimum_size = Vector2(W, H)
	frame.add_theme_stylebox_override("panel", ClubUi.card_box(UiKit.WHITE, UiKit.SLATE_300, 14))
	center.add_child(frame)
	_label(frame, "DAILY TOWER", 26, UiKit.pixel_font(), Vector2(32, 22)).add_theme_color_override("font_color", UiKit.INK)
	_label(frame, day + " · UTC · SAME CHALLENGE FOR EVERYONE", 12, UiKit.small_font(), Vector2(32, 56)).add_theme_color_override("font_color", UiKit.SLATE_500)
	var level_label: = _label(frame, "LEVEL %d" % level, 18, UiKit.header_font(), Vector2(W - 172, 24))
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	level_label.size.x = 140
	level_label.add_theme_color_override("font_color", UiKit.accent_dark())

	_label(frame, "DIFFICULTY", 12, UiKit.small_font(), Vector2(32, 92)).add_theme_color_override("font_color", UiKit.SLATE_500)
	var bx: = 32.0
	for tier in ["easy", "medium", "hard"]:
		var b: = ClubUi.ClubButton.new()
		b.setup(String(tier).to_upper(), "", tier == difficulty)
		b.position = Vector2(bx, 110)
		b.size = Vector2(112, 40)
		b.custom_minimum_size = b.size
		b.pressed.connect(_set_difficulty.bind(String(tier)))
		frame.add_child(b)
		difficulty_buttons[tier] = b
		bx += 120.0
	_label(frame, "THIRTY RENTALS · TWO OF THEM RARE · PICK THREE", 12, UiKit.small_font(), Vector2(32, 158)).add_theme_color_override("font_color", UiKit.SLATE_500)
	var tabs: = HBoxContainer.new()
	tabs.position = Vector2(32, 186)
	tabs.size = Vector2(W - 64, 36)
	tabs.add_theme_constant_override("separation", 8)
	frame.add_child(tabs)
	for pair in [["time", "TODAY'S FASTEST"], ["streak", "WIN STREAK"]]:
		var t: = ClubUi.ClubButton.new()
		t.setup(String(pair[1]), "", board_kind == pair[0])
		t.custom_minimum_size = Vector2(196, 36)
		t.pressed.connect(_set_board_kind.bind(String(pair[0])))
		tabs.add_child(t)
		board_tabs[pair[0]] = t
	board_rows = VBoxContainer.new()
	board_rows.position = Vector2(32, 226)
	board_rows.size = Vector2(W - 64, 190)
	board_rows.add_theme_constant_override("separation", 2)
	frame.add_child(board_rows)
	board_status = _label(frame, "", 11, UiKit.small_font(), Vector2(32, 418))
	board_status.add_theme_color_override("font_color", UiKit.SLATE_500)
	status = _label(frame, _rules_text(), 13, UiKit.body_font(), Vector2(32, 442))
	status.size = Vector2(W - 64, 44)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color", UiKit.SLATE_500)
	choose_button = ClubUi.ClubButton.new()
	choose_button.setup("CHOOSE 3 OF 30", "pk_ok", true)
	choose_button.position = Vector2(32, H - 100)
	choose_button.size = Vector2(W - 64, 44)
	choose_button.pressed.connect(_choose)
	frame.add_child(choose_button)
	var hints: = ClubUi.hint_bar([
		[["pk_left", "pk_right"], "Difficulty"], [["pk_up", "pk_down"], "Boards"], 
		["pk_ok", "Choose"], ["pk_back", "Back"]])
	hints.show_background = true
	hints.position = Vector2(32, H - 42)
	frame.add_child(hints)
	picker = Picker.new()
	layer.add_child(picker)
	picker.selection_confirmed.connect(_team_confirmed)
	picker.selection_cancelled.connect(_cancel_picker)
	panel.hide()


func _label(parent: Node, value: String, font_size: int, font: Font, at: Vector2) -> Label:
	var l: = Label.new()
	l.text = value
	l.position = at
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_font_override("font", font)
	parent.add_child(l)
	return l


func _set_difficulty(tier: String) -> void :
	if busy or Battle.in_battle:
		return
	difficulty = tier
	for key in difficulty_buttons:
		difficulty_buttons[key].primary = key == tier
		difficulty_buttons[key].queue_redraw()
	BattleTower.difficulty = tier
	if status != null and last_result.is_empty():
		status.text = _rules_text()
	load_board()


func _set_board_kind(kind: String) -> void :
	board_kind = kind
	for key in board_tabs:
		board_tabs[key].primary = key == kind
		board_tabs[key].queue_redraw()
	load_board()


func _rules_text() -> String:
	return {"easy": "Easy: the opponent has no IVs or EVs, a hindering nature and low AI.", 
		"medium": "Medium: IV 23, 384 EVs, a helpful nature and mid AI.", 
		"hard": "Hard: IV 31, 508 EVs, a helpful nature and high AI."}[difficulty]


func _on_profile(profile_name: String, gender: String) -> void :
	_profiling = false
	panel.hide()
	Game.menu_open = false
	var p: = Game.get_player()
	if p and not Battle.in_battle:
		p.controls_enabled = true
	Game.state.player_name = profile_name
	Game.state.player_gender = gender
	if last_result.is_empty():
		status.text = "%s · %s.\n%s" % [profile_name.to_upper(), gender.to_upper(), _rules_text()]


func open() -> void :
	if busy or _profiling or Battle.in_battle or BattleTower.running:
		return
	Game.menu_open = true
	Game.get_player().controls_enabled = false
	panel.show()
	Game.menu_open = true
	load_board()
	_armed_frame = Engine.get_process_frames()


func close() -> void :
	if picker.visible or busy:
		return
	panel.hide()
	Game.menu_open = false
	var p: = Game.get_player()
	if p and not Battle.in_battle:
		p.controls_enabled = true


func _choose() -> void :
	if busy or Battle.in_battle:
		return
	panel.hide()
	var mons: Array = pool.map( func(d): return BattleTower.make_mon(d, level))
	picker.open_selection(mons, [], "TODAY'S RENTALS", 3)


func _cancel_picker() -> void :
	picker.set("_open", false)
	picker.hide()
	open()


func _team_confirmed(team: Array) -> void :
	picker.set("_open", false)
	picker.hide()
	var ids: Array[String] = []
	for mon in team:
		for d in pool:
			if String(d.species) == String(mon.species):
				ids.append(String(d.id))
	_fight(ids)






func _fight(ids: Array[String]) -> void :
	_fight_async(ids)


func _fight_async(ids: Array[String]) -> void :
	busy = true

	panel.hide()
	picker.hide()
	BattleTower.rental_pool = pool
	BattleTower.rental_team = ids
	BattleTower.difficulty = difficulty
	Game.menu_open = false
	status.text = "Preparing the court…"
	var team_names: = []
	for id in ids:
		for d in pool:
			if String(d.id) == id:
				team_names.append(String(d.species))
	var ticket: = String(( await _net("start", {"tier": difficulty, "team": team_names})).get("token", ""))


	last_result = await BattleTower.run(_challenge(), _trainer, get_parent().global_position + ARENA, false, "daily")
	if last_result.is_empty():
		last_result = {"result": "unavailable"}
	busy = false
	Game.menu_open = true
	var p: = Game.get_player()
	if p and not Battle.in_battle:
		p.controls_enabled = false
	_trainer.position = ARENA + Vector3(9, 0, 0)

	if String(last_result.get("result", "")) != "unavailable":
		_submit(ticket, team_names, last_result)
	await _show_results(team_names)
	panel.show()
	status.text = _summary()
	choose_button.text = "FIGHT AGAIN"
	choose_button.queue_redraw()
	load_board()
	_armed_frame = Engine.get_process_frames()




func _show_results(team_names: Array) -> void :
	var screen: Control = ResultScreen.new()
	var layer: = CanvasLayer.new()
	layer.layer = 31
	add_child(layer)
	layer.add_child(screen)
	var team: = team_names.duplicate()
	screen.setup(day, level, difficulty, last_result, team)
	await screen.confirmed
	await screen.closed
	layer.queue_free()


func _submit(ticket: String, team: Array, result: Dictionary) -> void :
	if ticket == "" or daily_server() == "":
		result["submission"] = "offline"
		return
	var outcome: = String(result.get("result", ""))
	var payload: = {"credential": credential, "tier": difficulty, "token": ticket, 
		"attempt_id": String(result.attempt_id), "time_ms": int(result.get("time_ms", 0)), 
		"result": "win" if outcome == "won" else ("abandoned" if outcome == "abandoned" else "loss"), 
		"team": team, "name": Game.state.player_name}
	if not BattleTower.daily_replay_record.is_empty():
		payload["replay"] = BattleTower.daily_replay_record
	result["submission"] = "pending"
	var reply: Dictionary = await BattleTower.daily_upload.submit(daily_server(), payload)
	if not reply.get("ok", false):
		result["submission"] = "unsent" if reply.has("error") or reply.has("local_error") else "pending"
		return
	result["submission"] = "sent"
	result["replay_id"] = String(reply.get("replay_id", ""))
	result["streak_days"] = int(reply.get("days", 0))


func _summary() -> String:
	if last_result.is_empty():
		return _rules_text()
	if String(last_result.get("result", "")) == "unavailable":
		return "Could not start the challenge. Pick your team again."
	var won: = String(last_result.get("result", "")) == "won"
	var submission: = String(last_result.get("submission", "offline"))
	var sent: String = {"sent": "Board updated.", "unsent": "Board unreachable — result not sent.", 
		"pending": "Result saved locally — upload pending.", 
		"offline": "Offline build — result kept locally."}.get(submission, "")
	if won and int(last_result.get("streak_days", 0)) > 0:
		sent += " Streak: %d day%s." % [int(last_result.streak_days), "" if int(last_result.streak_days) == 1 else "s"]
	return "%s on %s · %s\n%s" % [String(last_result.result).to_upper(), difficulty.to_upper(), 
		BattleTower.format_time(float(last_result.get("time_ms", 0))), sent]


func _unhandled_input(e: InputEvent) -> void :
	if not panel.is_visible_in_tree() or picker.visible or busy or _profiling\
	or Engine.get_process_frames() == _armed_frame:
		return
	if e.is_action_pressed("pk_left", true) or e.is_action_pressed("pk_right", true):
		var tiers: = ["easy", "medium", "hard"]
		var direction: = -1 if e.is_action_pressed("pk_left", true) else 1
		_set_difficulty(tiers[wrapi(tiers.find(difficulty) + direction, 0, tiers.size())])
		UiKit.sfx("cursor")
	elif e.is_action_pressed("pk_up", true) or e.is_action_pressed("pk_down", true):
		_set_board_kind("streak" if board_kind == "time" else "time")
		UiKit.sfx("cursor")
	elif e.is_action_pressed("pk_ok"):
		choose_button.press()
	elif e.is_action_pressed("pk_back"):
		UiKit.sfx("cancel")
		close()
	else:
		return
	get_viewport().set_input_as_handled()




func daily_server() -> String:
	if OS.has_feature("web") and OS.has_feature("daily_tower_build"):
		return String(JavaScriptBridge.eval("window.location.origin")).trim_suffix("/")
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/net.json"))
	return String(cfg.get("daily_server", "")).trim_suffix("/")




func load_board() -> void :
	_load_version += 1
	var version: = _load_version
	if board_rows == null:
		return
	for c in board_rows.get_children():
		c.queue_free()
	if daily_server() == "":
		board_status.text = "Offline build — boards need the daily relay."
		return
	board_status.text = "Loading…"
	var reply: Dictionary = await _net("board" if board_kind == "time" else "streak", {}, 
		"&tier=" + difficulty + "&player_id=" + player_id)
	if version != _load_version or board_rows == null:
		return
	if reply.is_empty():
		board_status.text = "Board unavailable — the challenge still works offline."
		return
	var entries: Array = reply.get("entries", [])
	if entries.is_empty():
		board_status.text = "Nobody has finished %s today. First place is open." % difficulty.to_upper()
		return
	for i in entries.size():
		board_rows.add_child(_entry_row(entries[i], i + 1))
	var personal: Dictionary = reply.get("personal", {})
	board_status.text = ("You: #%d · %s" % [int(personal.get("rank", 0)), _value_text(personal)]) if not personal.is_empty() else "Not on today's board yet."


func _entry_row(entry: Dictionary, rank: int) -> Control:
	var row: = HBoxContainer.new()
	row.custom_minimum_size.y = 28
	var is_me: bool = String(entry.get("player_id", "")) == player_id
	var rank_label: = _label(row, "%2d" % rank, 13, UiKit.small_font(), Vector2.ZERO)
	rank_label.custom_minimum_size.x = 30
	rank_label.add_theme_color_override("font_color", UiKit.accent_dark() if is_me else UiKit.SLATE_500)
	var name_label: = _label(row, String(entry.get("name", "Trainer")), 13, UiKit.header_font(), Vector2.ZERO)
	name_label.custom_minimum_size.x = 150
	name_label.add_theme_color_override("font_color", UiKit.INK)
	var id_label: = _label(row, String(entry.get("player_id", "")).left(8), 11, UiKit.small_font(), Vector2.ZERO)
	id_label.custom_minimum_size.x = 86
	id_label.add_theme_color_override("font_color", UiKit.SLATE_300)
	if board_kind == "time":
		var team: Array = entry.get("team", [])
		var team_label: = _label(row, " · ".join(team), 11, UiKit.small_font(), Vector2.ZERO)
		team_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		team_label.add_theme_color_override("font_color", UiKit.SLATE_500)
	var value: = _label(row, _value_text(entry), 13, UiKit.header_font(), Vector2.ZERO)
	value.custom_minimum_size.x = 92
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_color_override("font_color", UiKit.INK if board_kind == "time" else UiKit.accent_dark())
	return row


func _value_text(entry: Dictionary) -> String:
	if entry.is_empty():
		return "—"
	if board_kind == "time":
		return BattleTower.format_time(float(entry.get("time_ms", 0)))
	var days: = int(entry.get("days", 0))
	return "%d day%s" % [days, "" if days == 1 else "s"]



func _net(action: String, body: = {}, query: = "") -> Dictionary:
	return {} # PBA_PRIVACY:func _net(
	if DisplayServer.get_name() == "headless" or Debug.checkpoint != "":
		return {}
	BattleTower._identity()
	credential = String(BattleTower._credential)
	player_id = String(BattleTower.player_id)
	var http: = HTTPRequest.new()
	http.timeout = 6.0
	add_child(http)
	var url: = daily_server() + "/api/daily?action=" + action + query
	var payload: = body.duplicate()
	payload["credential"] = credential
	var read_only: = action == "board" or action == "streak"
	var err: = http.request(url, PackedStringArray(["Content-Type: application/json"]), 
		HTTPClient.METHOD_GET if read_only else HTTPClient.METHOD_POST, 
		"" if read_only else JSON.stringify(payload))
	if err != OK:
		http.queue_free()
		return {}
	var reply: Array = await http.request_completed
	http.queue_free()
	if reply[0] != HTTPRequest.RESULT_SUCCESS or int(reply[1]) != 200:
		return {}
	var parsed = JSON.parse_string(reply[3].get_string_from_utf8())
	return parsed if parsed is Dictionary else {}
