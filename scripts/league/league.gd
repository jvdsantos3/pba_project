extends RefCounted



















const DATA: = "res://data/league.json"
const MonScript: = preload("res://scripts/stats/mon.gd")
const DexScript: = preload("res://scripts/dex.gd")
const ROUND_NAMES: = ["ROUND OF 16", "QUARTER-FINAL", "SEMI-FINAL", "FINAL"]
const RANK: = {"weak": 0, "mid": 1, "strong": 2}

static var _data: = {}
static var _bst: = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _data


static func run() -> Dictionary:
	var r = Game.flags.get("league_run", {})
	return r if r is Dictionary else {}


static func running() -> bool:
	return bool(Game.flags.get("league_running", false)) and not run().is_empty()


static func round_i() -> int:
	return int(run().get("round", 0))



static func start_run() -> void :
	var d: = data()
	var rng: = RandomNumberGenerator.new()
	rng.randomize()
	var tiers: = {}
	for t in d["tiers"]:
		var pool: Array = (d["tiers"][t] as Array).duplicate()
		_shuffle(pool, rng)
		tiers[t] = pool
	var boss: = "leroy" if Game.flags.get("league_champion", false) else "blue"
	var w: Array = tiers["weak"]
	var m: Array = tiers["mid"]
	var s: Array = tiers["strong"]
	var bracket: = ["player", w[0], m[0], m[1], s[0], w[1], s[1], w[2], 
		w[3], m[2], w[4], m[3], m[4], s[2], s[3], boss]
	Game.flags["league_run"] = {"bracket": bracket, "round": 0, "results": [], "boss": boss, "seed": rng.randi()}
	Game.flags["league_running"] = true
	Game.flags["league_arena_open"] = true



static func an_mode() -> String:
	return "cup" if cup() else "league"


static func cup() -> bool:
	return String(run().get("mode", "")) == "cup"



static func start_cup(reply: Dictionary) -> bool:
	var list: Array = reply.get("entrants", [])
	if list.size() < 15:
		return false
	var me: = String(BattleTower.player_id)
	var drop: = -1
	for i in list.size():
		if String((list[i] as Dictionary).get("id", "")) == me:
			drop = i
	if drop < 0 and list.size() > 15:
		drop = list.size() - 1
	var bracket: = ["player"]
	var entrants: = {}
	for i in list.size():
		if i == drop:
			continue
		var e: Dictionary = list[i]
		var id: = String(e.get("id", ""))
		var team = e.get("team")
		if team is Array and not valid_team(team):
			team = null
		entrants[id] = {"name": String(e.get("name", "Trainer")), "bst": int(e.get("bst", 0)), "team": team}
		bracket.append(id)
	Game.flags["league_run"] = {"mode": "cup", "week": String(reply.get("week", "")), "bracket": bracket.slice(0, 16), 
		"entrants": entrants, "round": 0, "results": [], "seed": 0}
	Game.flags["league_running"] = true
	Game.flags["league_arena_open"] = true
	return true



static func valid_team(team: Array) -> bool:
	if team.is_empty() or team.size() > 6:
		return false
	for m in team:
		if not (m is Dictionary) or DexScript.species(String(m.get("species", ""))).is_empty():
			return false
		for mv in (m.get("moves", []) as Array) + (m.get("moves2", []) as Array):
			if DexScript.move(String(mv)).is_empty():
				return false
	return true



static func end_run() -> void :
	Game.flags.erase("league_running")
	Game.flags.erase("league_arena_open")



static func lineup(r: = -1) -> Array:
	var st: = run()
	if r < 0:
		r = int(st.get("round", 0))
	if r == 0:
		return st.get("bracket", []).duplicate()
	var res: Array = st.get("results", [])
	return (res[r - 1] as Array).duplicate() if r - 1 < res.size() else []



static func opponent() -> String:
	var line: = lineup()
	var i: = line.find("player")
	if i < 0:
		return ""
	return String(line[i ^ 1])




static func win_round(ms: = 0) -> bool:
	var st: = run()
	var r: = int(st.get("round", 0))
	var beaten: Array = st.get("beaten", [])
	beaten.append(opponent())
	st["beaten"] = beaten
	st["ms"] = int(st.get("ms", 0)) + ms
	var line: = lineup(r)
	var rng: = RandomNumberGenerator.new()
	rng.seed = int(st.get("seed", 0)) + r * 7919
	var winners: = []
	for i in range(0, line.size(), 2):
		winners.append(_sim(String(line[i]), String(line[i + 1]), rng))
	(st["results"] as Array).append(winners)
	st["round"] = r + 1
	Game.flags["league_run"] = st
	return r + 1 >= 4


static func _sim(a: String, b: String, rng: RandomNumberGenerator) -> String:
	if a == "player" or b == "player":
		return "player"
	if cup():
		var en: Dictionary = run().get("entrants", {})
		return a if int(en.get(a, {}).get("bst", 0)) >= int(en.get(b, {}).get("bst", 0)) else b
	var ra: = _rank(a)
	var rb: = _rank(b)
	if ra == rb:
		return a if rng.randf() < 0.5 else b
	return a if ra > rb else b


static func _rank(id: String) -> int:
	if id == "blue" or id == "leroy":
		return 9
	var tiers: Dictionary = data()["tiers"]
	for t in tiers:
		if id in tiers[t]:
			return RANK[t]
	return 0



static func entrant(id: String) -> Dictionary:
	var d: = data()
	if id == "player":
		return {"name": Game.hero_name(), "sprite": ""}
	if cup() and (run().get("entrants", {}) as Dictionary).has(id) and not d["aces"].has(id) and id != d["champion_ace"]["id"]:

		var e: Dictionary = run()["entrants"][id]
		var looks: Array = d["aces"].values()
		var look: Dictionary = looks[absi(hash(id)) % looks.size()]
		return {"name": e.get("name", "Trainer"), "sprite": look["sprite"], "portrait": look["portrait"]}
	if id == "blue":
		return {"name": Story.rival_display_name(), "sprite": d["blue"]["sprite"], "portrait": d["blue"]["portrait"], "bracket_portrait": d["blue"]["bracket_portrait"]}
	if id == d["champion_ace"]["id"]:
		return d["champion_ace"]
	return d["aces"].get(id, {"name": id, "sprite": "npc_cooltrainer_m.png"})




static func mons(id: String, r: int) -> Array:
	var d: = data()
	var e: = entrant(id)
	if cup():
		return _cup_mons(id, r)
	var specs: = []
	if id == "blue":
		var parties: Dictionary = d["blue"]["parties"]
		specs = parties.get(String(Game.flags.get("rival_starter", "")), parties["Squirtle"])
	else:
		var party: Array = (e.get("party", []) as Array).duplicate()
		var n: int = int(d["team_size"][r])
		var ranked: = range(party.size())
		ranked.sort_custom( func(a, b): return _species_bst(party[a]) > _species_bst(party[b]) or \
		(_species_bst(party[a]) == _species_bst(party[b]) and a < b))
		ranked = ranked.slice(0, n)
		ranked.sort()
		for k in ranked:
			specs.append([party[k], int(d["levels"][r])])
	var out: = []
	var slot: = 0
	for sp in specs:
		var rng: = RandomNumberGenerator.new()
		rng.seed = hash("league:%s:%d" % [id, slot])
		var m = MonScript.create(String(sp[0]), int(sp[1]), rng)
		m.owner = String(e.get("name", id))
		out.append(m)
		slot += 1
	return out




static func _cup_mons(id: String, r: int) -> Array:
	var d: = data()
	var c: Dictionary = d["cup"]
	var lv: = int(c["levels"][r])
	var team = (run().get("entrants", {}) as Dictionary).get(id, {}).get("team")
	var src: = []
	if team is Array:
		src = team
	else:
		var ace: Dictionary = d["aces"].get(id, d["champion_ace"])
		for sp in ace["party"]:
			src.append({"species": sp, "nature": "hardy"})
	var idx: = range(src.size())
	idx.sort_custom( func(a, b): return _species_bst(src[a].species) > _species_bst(src[b].species) or \
	(_species_bst(src[a].species) == _species_bst(src[b].species) and a < b))
	idx = idx.slice(0, int(d["team_size"][r]))
	idx.sort()
	var out: = []
	for k in idx:
		var p: Dictionary = src[k]
		var rng: = RandomNumberGenerator.new()
		rng.seed = hash("cup:%s:%d" % [id, k])
		var m = MonScript.create(String(p.species), lv, rng)
		m.nature = String(p.get("nature", "hardy"))
		for s in m.ivs:
			m.ivs[s] = int(c["ghost_iv"])
			m.evs[s] = int(c["ghost_ev"])
		if p.has("moves"):
			m.moves = (p.moves as Array).duplicate()
			m.moves2 = (p.get("moves2", []) as Array).duplicate()
			m.nickname = String(p.get("nickname", ""))
			m.shiny = bool(p.get("shiny", false))
			m.gender = String(p.get("gender", m.gender))
			var abil: Array = DexScript.species(m.species).get("abilities", [])
			m.ability_slot = maxi(abil.find(String(p.get("ability", ""))), 0)
		m.recalc()
		m.heal_full()
		m.owner = String(entrant(id).get("name", id))
		out.append(m)
	return out


static func _species_bst(sp: String) -> int:
	if not _bst.has(sp):
		var base: Dictionary = DexScript.species(sp).get("base", {})
		var t: = 0
		for k in base:
			t += int(base[k])
		_bst[sp] = t
	return _bst[sp]


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void :
	for k in range(a.size() - 1, 0, -1):
		var j: = rng.randi_range(0, k)
		var tmp = a[k]
		a[k] = a[j]
		a[j] = tmp




static func server_run() -> Dictionary:
	var st: = run()
	var ops: = []
	for id in st.get("beaten", []):
		ops.append("blue:" + String(Game.flags.get("rival_starter", "Squirtle")) if id == "blue" else String(id))
	if cup():
		return {"mode": "cup", "week": String(st.get("week", "")), "opponents": ops, "time_ms": int(st.get("ms", 0))}
	return {"mode": "league", "opponents": ops, "time_ms": int(st.get("ms", 0))}
