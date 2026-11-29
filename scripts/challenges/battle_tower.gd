extends Node
signal prepared

const Mon: = preload("res://scripts/stats/mon.gd")
const DailyReplay: = preload("res://scripts/challenges/daily_replay.gd")
const DailyUpload: = preload("res://scripts/challenges/daily_upload.gd")
const DIFFICULTIES: = {
	"easy": {"iv": 0, "main_ev": 0, "speed_ev": 0, "hp_ev": 0, "brain": "low"}, 
	"medium": {"iv": 23, "main_ev": 128, "speed_ev": 128, "hp_ev": 128, "brain": "mid"}, 
	"hard": {"iv": 31, "main_ev": 252, "speed_ev": 252, "hp_ev": 4, "brain": "high"}}
var difficulty: = "easy"
var challenges: Array = []
var rental_pool: Array = []
var rental_team: Array[String] = []
var _rentals: Array = []
var story_state: GameState
var entry_snapshot: = {}
var current: = {}
var attempt: = {}
var result: = {}
var running: = false
var elapsed_ms: = 0.0
var timing: = false
var _last_tick: = 0
var _credential: = ""
var player_id: = ""
var _ticket: = ""
var daily_replay_record: = {}
var daily_upload: Node
var _rental: RefCounted

func _ready() -> void :
	daily_upload = DailyUpload.new()
	add_child(daily_upload)
	challenges = JSON.parse_string(FileAccess.get_file_as_string("res://data/challenges.json"))
	var rental_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rental_challenges.json"))
	rental_pool = rental_data.pool
	challenges.append_array(rental_data.challenges)
	Game.battle_started.connect(_started)

func _process(_delta: float) -> void :
	var now: = Time.get_ticks_usec()
	if timing and Battle.in_battle and not Battle._battle_paused and not Battle._ending:
		elapsed_ms += (now - _last_tick) / 1000.0
	_last_tick = now
	if story_state != null:
		story_state.play_time += _delta

func props() -> Dictionary:
	return {"challenge_id": current.get("id", ""), "challenge_revision": current.get("revision", 2), 
		"mode": current.get("mode", "underdog"), "arena_id": current.get("arena_id", "neutral"), 
		"arena_revision": current.get("arena_revision", 1), "pool_revision": current.get("pool_revision", 0), 
		"rental_species_ordered": rental_team.map( func(id): return rental_def(id).species) if is_rental(current) else [], 
		"enemy_species_ordered": current.teams[difficulty].map( func(d): return d.species) if is_rental(current) else [], "difficulty": difficulty, "rental_species": current.get("rental", {}).get("species", ""), 
		"opponent_species": current.get("opponent", {}).get("species", ""), 
		"battle_speed": "fast" if Settings.battle_speed == 1 else "slow"}.merged(attempt)

static func make_mon(def: Dictionary, level: int, opponent: = false, tier: = "easy", attack_stat: = "atk") -> RefCounted:
	var m: = Mon.create(String(def.species), level)
	var preset: Dictionary = DIFFICULTIES[tier]
	m.nature = "hardy"
	if opponent:
		var good_nature: = "modest" if attack_stat == "spa" else "adamant"
		var bad_nature: = "adamant" if attack_stat == "spa" else "modest"
		m.nature = bad_nature if tier == "easy" else good_nature
	for stat in m.ivs:
		m.ivs[stat] = int(preset.iv) if opponent else 15
		m.evs[stat] = 0 if opponent else 84
	if opponent:
		m.evs[attack_stat] = int(preset.main_ev)
		m.evs["spe"] = int(preset.speed_ev)
		m.evs["hp"] = int(preset.hp_ev)
	m.ability_slot = 0
	m.gender = "male"
	m.moves = def.moves.duplicate()
	m.recalc()
	m.heal_full()
	return m

func records(def: Dictionary, tier: = "") -> Dictionary:
	var st: GameState = story_state if story_state != null else Game.state
	return st.flags.get("tower_records", {}).get(record_key(def, tier), {})

static func format_time(ms: float) -> String:
	return "%02d:%06.3f" % [int(ms / 60000.0), fmod(ms / 1000.0, 60.0)]

func _started(_a, _b) -> void :
	if not running:
		return
	elapsed_ms = 0.0
	_last_tick = Time.get_ticks_usec()
	timing = true
	var r: = records(current).duplicate(true)
	r["attempts"] = int(r.get("attempts", 0)) + 1
	_store(r)
	attempt["attempt_n"] = r.attempts
	Analytics.track("challenge_started", props())

func stop_timer() -> void :
	if timing:
		if not Battle._battle_paused:
			elapsed_ms += (Time.get_ticks_usec() - _last_tick) / 1000.0
		timing = false

func _store(record: Dictionary) -> void :
	var st: GameState = story_state if story_state != null else Game.state
	if not st.flags.has("tower_records"):
		st.flags["tower_records"] = {}
	st.flags.tower_records[record_key(current)] = record

static func is_rental(def: Dictionary) -> bool:
	return def.get("mode", "underdog") == "rental"

func record_key(def: Dictionary, tier: = "") -> String:
	var key: = String(def.id) + ":" + str(def.revision) + ":" + (difficulty if tier == "" else tier)
	return key + (":" + ("fast" if Settings.battle_speed == 1 else "slow") if is_rental(def) else "")

func team_valid(ids: Array) -> bool:
	if ids.size() != 3:
		return false
	var seen: = {}
	for id in ids:
		if seen.has(id) or not rental_pool.any( func(d): return d.id == id):
			return false
		seen[id] = true
	return true

func rental_def(id: String) -> Dictionary:
	for d in rental_pool:
		if d.id == id:
			return d
	return {}

func restore_team_preference() -> void :
	var saved: Array = Game.flags.get("tower_rental_team", [])
	rental_team.clear()
	for id in saved:
		if not rental_def(String(id)).is_empty() and not rental_team.has(String(id)) and rental_team.size() < 3:
			rental_team.append(String(id))

func run(def: Dictionary, trainer: Node3D, center: Vector3, ranked: bool, source: = "selection") -> Dictionary:
	if is_rental(def) and not team_valid(rental_team):
		return {}
	if running or Battle.in_battle or Game.state.menu_open or not (Game.daily_build or Game.flags.get("thunder_badge", false)):
		return {}
	running = true
	Game.cutscene = true
	current = def
	attempt = {"attempt_id": Crypto.new().generate_random_bytes(16).hex_encode(), "source": source, "attempt_n": int(records(def).get("attempts", 0)) + 1}
	if is_rental(def):
		Analytics.track("challenge_rental_team_confirmed", props().merged({"rental_ids": rental_team.duplicate()}))
	_ticket = ""
	var ranked_status: = "Practice — local record only."
	if ranked:
		var start_body: = {"challenge_id": def.id, "revision": def.revision, "difficulty": difficulty, 
			"speed": "fast" if Settings.battle_speed == 1 else "slow"}
		if is_rental(def):
			start_body.merge({"mode": "rental", "pool_revision": def.pool_revision, "team": rental_team.duplicate(), 
				"arena_id": def.arena_id, "arena_revision": def.arena_revision})
		var response: = await request("start", start_body)
		_ticket = String(response.get("token", ""))
		if _ticket != "":
			player_id = String(response.get("player_id", ""))
			ranked_status = "Ranked attempt."
		else:

			running = false
			Game.cutscene = false
			return {"result": "unavailable", "time_ms": 0, "new_best": false, 
				"ranking_status": "Leaderboard unavailable. Choose Practice to play offline."}
	prepared.emit()

	for k in Game.companions.keys().duplicate():
		Game.recall(k)
	await get_tree().create_timer(Game.RECALL_SECS).timeout
	var ring: = get_tree().get_first_node_in_group("tower_ring")
	if ring != null:

		var ready: bool = await ring.deploy(String(def.get("arena_id", "neutral")), bool(ring.get_meta("quick", false)))
		if not ready:
			running = false
			Game.cutscene = false
			Dialogue.msg("Clear the court before changing the arena.")
			return {}
	entry_snapshot = SaveGame.snapshot()
	story_state = Game.state
	var scratch: = GameState.new()
	scratch.from_dict(story_state.to_dict())
	_rentals = []
	if is_rental(def):
		for id in rental_team:
			_rentals.append(make_mon(rental_def(id), int(def.level)))
	else:
		_rentals.append(make_mon(def.rental, int(def.level)))
	_rental = _rentals[0]
	scratch.party = _rentals
	scratch.companions = {}
	scratch.bag = {}
	Game.state = scratch
	Game.cutscene = true
	Game.party_changed.emit()
	result = {}
	var enemy_team: Array = []
	if is_rental(def):
		for loadout in def.teams[difficulty]:
			enemy_team.append(make_mon(loadout, int(def.level), true, difficulty, String(loadout.attack_stat)))
	else:
		enemy_team.append(make_mon(def.opponent, int(def.level), true, difficulty, String(def.attack_stat)))
	var original_sheet = trainer.get("sprite_sheet")
	var klass: = String(def.get("trainer_class", "youngster"))
	var sheet_path: = "res://assets/sprites/hd2d/NPC_033_Sailor.png" if klass == "sailor" else "res://assets/sprites/npc_" + klass + ".png"
	if ResourceLoader.exists(sheet_path):
		trainer.set("sprite_sheet", load(sheet_path))
		var spr: = trainer.get_node_or_null("Sprite3D") as Sprite3D
		if spr:
			spr.texture = trainer.get("sprite_sheet")
	daily_replay_record = {}
	var replay: Node = null
	if source == "daily" and Settings.analytics == 1 and not true:
		replay = DailyReplay.new()
		add_child(replay)
		replay.begin(Game, Battle, Moves, difficulty)
	var outcome: String = await Battle.start_trainer_battle(trainer, String(def.name), enemy_team, 
		{"challenge": true, "scripted": true, "center": center, "arena": Vector2(14, 10), "music": "music/tower_pulse", 
		"ai_tier": DIFFICULTIES[difficulty].brain, "trainer_class": klass, 
		"intro_text": String(def.name), "trainer_id": "", "foe_offset": Vector2(2.08, 0) if def.get("arena_id", "") == "water" else Vector2.ZERO})
	trainer.set("sprite_sheet", original_sheet)
	var trainer_sprite: = trainer.get_node_or_null("Sprite3D") as Sprite3D
	if trainer_sprite:
		trainer_sprite.texture = original_sheet
	stop_timer()
	if outcome == "won" and not _rentals.any( func(m): return m.hp > 0):
		outcome = "lost"
	var r: = records(def).duplicate(true)
	var speed_key: = "fast" if Battle.speed == Battle.SPEED_FAST else "slow"
	var best: = int(r.get(speed_key, 0))
	var won: = outcome == "won"
	var ms: = maxi(1, int(round(elapsed_ms)))
	if replay != null:
		daily_replay_record = replay.finish(outcome, ms)
		replay.queue_free()
	result = {"result": "abandoned" if outcome == "aborted" else outcome, "time_ms": ms, 
		"attempt_id": String(attempt.attempt_id), 
		"duration_s": ms / 1000.0, "first_clear": won and int(r.get("wins", 0)) == 0, 
		"new_best": not is_rental(def) and won and (best == 0 or ms < best), "player_hp_pct_end": 100.0 * _rental.hp / _rental.max_hp, 
		"ranking_status": ranked_status}
	if won:
		r["wins"] = int(r.get("wins", 0)) + 1
		if result.new_best:
			r[speed_key] = ms
	if not won:
		var result_key: = "abandons" if outcome == "aborted" else "losses"
		r[result_key] = int(r.get(result_key, 0)) + 1
	r["arena_id"] = def.get("arena_id", "neutral")
	r["arena_revision"] = def.get("arena_revision", 1)
	_store(r)
	for k in Game.companions.keys().duplicate():
		Game.recall(k)
	await get_tree().create_timer(Game.RECALL_SECS).timeout
	Game.state = story_state
	Game.cutscene = true
	story_state = null
	Game.party_changed.emit()
	var lobby_pos: Array = entry_snapshot.get("pos", [])
	if lobby_pos.size() == 3:
		Game.get_player().global_position = Vector3(lobby_pos[0], lobby_pos[1], lobby_pos[2])
		Transitions.reset_interp(Game.get_player())
	if is_instance_valid(ring):

		trainer.global_position = center + Vector3(9, 0, 0)
		Transitions.reset_interp(trainer)
		await ring.retract(bool(ring.get_meta("quick", false)))
	if _ticket != "" and (won or is_rental(def)):
		result["submission_state"] = "pending"
		Dialogue.msg("Submitting result…", 6.0)
		var finish_body: = {"token": _ticket, "time_ms": ms, "name": public_name()}
		if is_rental(def):
			finish_body.merge({"mode": "rental", "result": result.result})
		var response: = await request("finish", finish_body)
		if response.is_empty():
			response = await request("finish", finish_body)
		var confirmed: bool = response.get("ok", false)
		result["submission_state"] = "confirmed" if confirmed else "not_submitted"
		result.ranking_status = ("Result confirmed on today's and this week's boards." if confirmed else "Submission unconfirmed — local result kept.")
		if confirmed and won and is_rental(def):
			r["ranked_wins"] = int(r.get("ranked_wins", 0)) + 1
			_store(r)
		Analytics.track("challenge_submission_resolved", props().merged({"submission_state": result.submission_state}))
	else:
		result["submission_state"] = "practice"
	Analytics.track("challenge_ended", props().merged(result))
	Game.get_player().controls_enabled = false
	running = false
	Game.cutscene = false
	SaveGame.autosave()
	return result

func public_name() -> String:
	var regex: = RegEx.new()
	regex.compile("[^A-Za-z0-9 _.-]")
	var n: = regex.sub(Game.state.player_name, "", true).strip_edges().left(16)
	return n if n != "" else "Trainer"

func _identity() -> void :
	var st: GameState = story_state if story_state != null else Game.state
	var uid: = String(st.flags.get("tower_trainer_uid", ""))
	if _credential != "" and uid == player_id:
		return
	var cfg: = ConfigFile.new()
	cfg.load("user://tower_identity.cfg")
	_credential = String(cfg.get_value("trainers", uid, "")) if uid != "" else ""
	if _credential.length() != 64:
		_credential = Crypto.new().generate_random_bytes(32).hex_encode()
		uid = _credential.sha256_text().left(24)
		cfg.set_value("trainers", uid, _credential)
		cfg.save("user://tower_identity.cfg")
	st.flags["tower_trainer_uid"] = uid
	player_id = uid

func request(action: String, body: = {}, query: = "") -> Dictionary:

	return {} # PBA_PRIVACY:func request(
	if DisplayServer.get_name() == "headless" or Debug.checkpoint != "":
		return {}
	_identity()
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/net.json"))
	var http: = HTTPRequest.new()
	http.timeout = 6.0
	add_child(http)
	var url: String = String(config.server).trim_suffix("/") + "/api/challenge?action=" + action + query
	var payload: Dictionary = body.duplicate()
	payload["credential"] = _credential
	var err: = http.request(url, PackedStringArray(["Content-Type: application/json"]), 
		HTTPClient.METHOD_GET if action == "board" else HTTPClient.METHOD_POST, 
		"" if action == "board" else JSON.stringify(payload))
	if err != OK:
		http.queue_free()
		return {}
	var reply: Array = await http.request_completed
	http.queue_free()
	if reply[0] != HTTPRequest.RESULT_SUCCESS or int(reply[1]) != 200:
		return {}
	var parsed = JSON.parse_string(reply[3].get_string_from_utf8())
	return parsed if parsed is Dictionary else {}

func board(def: Dictionary, period: String) -> Dictionary:
	_identity()
	var extra: = "&revision=1&arena_revision=1&arena_id=" + String(def.arena_id).uri_encode() if is_rental(def) else ""
	return await request("board", {}, extra + "&challenge_id=" + String(def.id).uri_encode() + "&difficulty=" + difficulty + "&speed=" + ("fast" if Settings.battle_speed == 1 else "slow") + "&period=" + period + "&player_id=" + player_id)
