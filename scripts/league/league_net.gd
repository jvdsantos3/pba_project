extends RefCounted






const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const League: = preload("res://scripts/league/league.gd")


static func rules() -> Dictionary:
	return League.data().get("cup", {})



static func mon_payload(m) -> Dictionary:
	var st: = {}
	for s in StatCalc.STATS:
		st[s] = int(m.stats.get(s, 0))
	var iv: = {}
	var ev: = {}
	for s in StatCalc.STATS:
		iv[s] = int(m.ivs.get(s, 0))
		ev[s] = int(m.evs.get(s, 0))
	return {"species": String(m.species), "nickname": String(m.nickname), "level": int(m.level), 
		"nature": String(m.nature), "ability": String(m.ability), "gender": String(m.gender), 
		"shiny": bool(m.shiny), "ivs": iv, "evs": ev, "stats": st, "moves": (m.moves as Array).duplicate(), 
		"moves2": (m.moves2 as Array).duplicate()}


static func legendary(team: Array) -> bool:
	var names: Array = rules().get("legendary", [])
	for m in team:
		if names.has(String(m.get("species", ""))):
			return true
	return false







static func upload_pending() -> Dictionary:
	var q: Array = Game.flags.get("hof_upload_queue", [])
	if q.is_empty():
		return {"_status": 0, "_why": "empty"}
	var entry: Dictionary = q[q.size() - 1]
	var team: Array = entry.get("team", [])
	if legendary(team) or not (team.size() > 0 and team[0] is Dictionary and team[0].has("stats")):
		Game.flags["hof_upload_queue"] = []
		return {"_status": 0, "_why": "legendary" if legendary(team) else "old"}

	var dry: = Debug.checkpoint != "" and not Debug.league_live
	var reply: = await request("score" if dry else "hof", {"name": BattleTower.public_name(), 
		"rules": int(rules().get("rules_version", 0)), "team": team, "run": entry.get("run", {})})
	if int(reply.get("_status", 0)) in [200, 422, 426] and not dry:
		Game.flags["hof_upload_queue"] = []
	if int(reply.get("_status", 0)) not in [0, 200]:
		push_warning("League: team refused: %s" % JSON.stringify(reply))
	return reply




static func request(action: String, body: = {}, query: = "") -> Dictionary:
	return {"_status": 0} # PBA_PRIVACY:static func request(
	var get: = action == "board" or action == "cup"
	if DisplayServer.get_name() == "headless" or (Debug.checkpoint != "" and not get and action != "score" and not Debug.league_live):
		return {"_status": 0}
	BattleTower._identity()
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/net.json"))
	var http: = HTTPRequest.new()
	http.timeout = 8.0
	BattleTower.add_child(http)
	var payload: Dictionary = body.duplicate()
	payload["credential"] = BattleTower._credential
	var url: = String(cfg.get("server", "")).trim_suffix("/") + "/api/league?action=" + action + query
	if http.request(url, PackedStringArray(["Content-Type: application/json"]), 
			HTTPClient.METHOD_GET if get else HTTPClient.METHOD_POST, "" if get else JSON.stringify(payload)) != OK:
		http.queue_free()
		return {"_status": 0}
	var reply: Array = await http.request_completed
	http.queue_free()
	if reply[0] != HTTPRequest.RESULT_SUCCESS:
		return {"_status": 0}
	var parsed = JSON.parse_string(reply[3].get_string_from_utf8())
	var out: Dictionary = parsed if parsed is Dictionary else {}
	out["_status"] = int(reply[1])
	return out




static func board(type: String) -> Dictionary:
	BattleTower._identity()
	return await request("board", {}, "&type=%s&player_id=%s" % [type, BattleTower.player_id])
