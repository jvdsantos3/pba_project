extends RefCounted











const League: = preload("res://scripts/league/league.gd")
const INTERIORS: = "res://scenes/interiors/indigo_plateau_interiors.tscn"
const SIDE: = 0.6
const CLOSE: = 6.0
const PULL: = 15.0
const WIDE: = 17.0
const BATTLE: = 15.0



const MUSIC: = ["music/league_entrance", "music/pewter_gym"]
const MUSIC_FINAL: = "music/rival"
const BATTLE_MUSIC: = ["music/battle_gym_leader", "music/battle_trainer"]
const BATTLE_MUSIC_FINAL: = ["music/battle_champion", "music/battle_gym_leader"]
const ARENA: = Vector2(10.4, 7.0)


static func run(story: Node, source: Node3D, _event: String) -> void :
	var room: = source.get_parent() as Node3D
	if room == null or room.has_meta("walked_in"):
		return
	room.set_meta("walked_in", true)
	var live: = League.running()
	var r: = League.round_i() if live else 0
	var foe_id: = League.opponent() if live else "blue"
	var info: = League.entrant(foe_id)
	var foe_name: = String(info.get("name", "Blue"))
	var start: = _marker(room, "LeagueWalkStart")
	var centre: = _marker(room, "LeagueArenaCenter")
	var spot_p: = _marker(room, "LeagueSpotPlayer")
	var spot_f: = _marker(room, "LeagueSpotFoe")
	var crowd: = room.get_node_or_null("Crowd")
	if crowd:
		crowd.set_fill(float(League.data()["fill"][r]))
	await story.begin(false)
	var final: = r == 3
	Audio.push_music("league_entrance", MUSIC_FINAL if final else Audio.resolve(MUSIC), 0.3)
	var p: Node3D = story.player()
	var cam = Game.get_camera_rig()
	p.global_position = start + Vector3( - SIDE, 0, 0)
	var foe: Node3D = story.spawn_npc(foe_name, "res://assets/sprites/" + String(info.get("sprite", "npc_rival.png")), 
		start + Vector3(SIDE, 0, 0))

	if String(info.get("sprite", "")).begins_with("hd2d/"):
		(foe.get_node("Sprite3D") as Node3D).scale = Vector3.ONE * (20.0 / 26.0)
	var up: = Vector3(0, 0.8, 0)


	if cam:
		cam.focus_fixed(start + up + Vector3(0, 0, -1.2), CLOSE)
		cam.snap()
	await story.wait(0.4)
	var mid_z: = centre.z + 1.6
	await _walk_both(story, p, Vector3(start.x - SIDE, start.y, mid_z), foe, Vector3(start.x + SIDE, start.y, mid_z), cam, CLOSE, up)


	await _walk_both(story, p, spot_p, foe, spot_f, cam, PULL, up)
	_face(p, foe)


	if cam:
		cam.set_zone_camera(-14.0, 6.0)
		cam.focus_fixed(centre + Vector3(-4.0, 1.5, -2.0), WIDE)
		await story.wait(1.6)
		cam.set_zone_camera(14.0, 6.0)
		cam.focus_fixed(centre + Vector3(4.0, 1.5, -2.0), WIDE)
		await story.wait(2.4)
		cam.set_zone_camera(0.0, 0.0)
		cam.focus_fixed(centre + up, BATTLE)
		await story.wait(1.4)
	_face(p, foe)
	Audio.pop_music("league_entrance", 1.0)
	if not live:
		foe.queue_free()
		story.end()
		return


	var announcer: = "The %s! %s versus %s!" % [League.ROUND_NAMES[r], Game.hero_name().to_upper(), foe_name.to_upper()]
	var limit: = int(League.data()["team_size"][r])
	await story.say("", [announcer, "Each trainer may use %d POKéMON!" % limit if limit < 6 else "Full teams of six!"])
	Game.cutscene = false
	var opts: = {"center": centre, "arena": ARENA, "scripted": true, 
		"trainer_class": "rival" if foe_id == "blue" else "cooltrainer", 
		"music": Audio.resolve(BATTLE_MUSIC_FINAL if final else BATTLE_MUSIC), 
		"roster": limit}
	opts["versus"] = {"hero": "res://assets/ui/portraits/%s_battle.png" % Game.state.player_gender, 
		"foe": String(info.get("portrait", "res://assets/ui/portraits/blue_battle.png")), "hero_name": Game.state.player_name, 
		"foe_name": foe_name.to_upper(), "hero_theme": Game.state.player_gender}
	var t0: = Time.get_ticks_msec()
	var result: String = await Battle.start_trainer_battle(foe, foe_name, League.mons(foe_id, r), opts)
	var fight_ms: = Time.get_ticks_msec() - t0

	var weather: = story.get_tree().get_first_node_in_group("weather")
	if weather != null and weather.has_method("clear_move_weather"):
		weather.clear_move_weather()
	Game.cutscene = true
	p.controls_enabled = false
	if is_instance_valid(foe) and not (result == "won" and final):
		foe.queue_free()
	room.remove_meta("walked_in")
	print("[league] round ", r, " vs ", foe_id, ": ", result)
	if live:

		Analytics.track("league_match", {"league_mode": League.an_mode(), "round": r, "opponent": foe_id, 
			"result": result, "fight_s": int(fight_ms / 1000.0), "party_size": Game.state.party.size()})


	if result == "won":
		var champion: = League.win_round(fight_ms)
		if champion:
			await _crowned(story, room, p, foe, foe_name, cam, crowd, centre)
			return
		else:
			var next: = String(League.entrant(League.opponent()).get("name", ""))
			await story.say("", ["%s won the %s!" % [Game.hero_name().to_upper(), League.ROUND_NAMES[r]], 
				"Next: the %s, against %s." % [League.ROUND_NAMES[r + 1], next.to_upper()]])
		story.end()
		await story.goto(INTERIORS, "ip_league_gate")
		return
	League.end_run()
	await story.say("", ["%s was eliminated in the %s..." % [Game.hero_name().to_upper(), League.ROUND_NAMES[r]]])
	story.end()
	if Game.state.first_healthy() < 0:
		await Game.whiteout()
	else:
		await story.goto(INTERIORS, "ip_league_gate")





static func _crowned(story: Node, room: Node3D, p: Node3D, foe: Node3D, foe_name: String, cam, crowd: Node, centre: Vector3) -> void :
	var d: = League.data()
	var cup: = League.cup()
	var prize: = 0
	if cup:

		var wk: = String(League.run().get("week", ""))
		var again: = String(Game.flags.get("cup_won_week", "")) == wk
		prize = int(d["cup"]["prize_week_repeat"] if again else d["cup"]["prize_week_first"])
		Game.flags["cup_won_week"] = wk
		Game.flags["cup_titles"] = int(Game.flags.get("cup_titles", 0)) + 1
	else:
		var first: = not bool(Game.flags.get("league_champion", false))
		prize = int(d["prize_first"] if first else d["prize_repeat"])
		Game.flags["league_champion"] = true
		Game.flags["league_titles"] = int(Game.flags.get("league_titles", 0)) + 1
	Game.state.money += prize
	var hero: = Game.hero_name().to_upper()
	if crowd:
		crowd.set_fill(1.0)
	Audio.jingle("music/victory_trainer")

	var up: = Vector3(0, 0.8, 0)
	if cam:
		cam.focus_fixed(centre + up, PULL)
	await p.walk_to(centre + Vector3(-0.7, 0, 0), 6.0)
	if is_instance_valid(foe):
		await foe.walk_to(centre + Vector3(0.9, 0, 0))
		_face(p, foe)
	if cam:
		cam.focus_fixed(centre + up + Vector3(0.1, 0, 0), CLOSE)
	await story.wait(0.6)
	var foe_lines: Array = ["...", "I can't believe it. You beat me fair and square.", "Congratulations, %s. You earned it." % hero]\
	if foe_name == Story.rival_display_name() else ["What a battle! You were the better trainer today.", "Congratulations, CHAMPION!"]
	await story.say(foe_name.to_upper(), foe_lines)
	await story.say("", ["%s defeated %s in the FINAL!" % [hero, foe_name.to_upper()], 
		("%s won this week's MASTERS CUP!" if cup else "%s is the new POKéMON LEAGUE CHAMPION!") % hero, 
		"%s received ₽%d!" % [hero, prize]])

	var HallOfFame: = preload("res://scripts/ui/hall_of_fame.gd")
	HallOfFame.record(Game.state.party)
	League.end_run()

	var sent: = {}
	var send: = func():
		sent["reply"] = await preload("res://scripts/league/league_net.gd").upload_pending()
	send.call()
	await Transitions.fade(1.0, 0.8)
	var hof = HallOfFame.new()
	story.get_tree().current_scene.add_child(hof)
	await Transitions.fade(0.0, 0.4)
	await hof.show_team(Game.state.party.duplicate())
	await _score_and_rank(story, sent, cup)
	await Transitions.fade(1.0, 0.6)
	hof.queue_free()
	if is_instance_valid(foe):
		foe.queue_free()
	story.end()
	await story.goto(INTERIORS, "ip_league_gate")




static func _score_and_rank(story: Node, sent: Dictionary, cup: bool) -> void :
	var t: = 0.0
	while not sent.has("reply") and t < 10.0:
		await story.get_tree().process_frame
		t += story.get_process_delta_time()
	var reply: Dictionary = sent.get("reply", {"_status": 0})
	Analytics.track("league_title", {"league_mode": "cup" if cup else "league", 
		"title_n": int(Game.flags.get("cup_titles" if cup else "league_titles", 0)), 
		"ranked": int(reply.get("_status", 0)) == 200 and bool(reply.get("ranked", false)), 
		"score": float(reply.get("score", 0.0)), "rank": int(reply.get("rank", 0)), 
		"reason": String(reply.get("_why", reply.get("reason", reply.get("error", "")))), "server_status": int(reply.get("_status", 0)), 
		"time_s": int(int(reply.get("time_ms", League.run().get("ms", 0))) / 1000.0)})
	var names: = []
	for id in League.run().get("beaten", []):
		names.append(String(League.entrant(String(id)).get("name", id)))
	var score = preload("res://scripts/ui/league_score.gd").new()
	story.get_tree().current_scene.add_child(score)
	await score.show_score(reply, names, cup)
	if int(reply.get("_status", 0)) == 200 and bool(reply.get("ranked", false)):
		var board = preload("res://scripts/ui/league_ranking.gd").new()
		board.focus = {"type": String(reply.get("type", "online" if cup else "offline")), "rank": int(reply.get("rank", 1)), 
			"name": BattleTower.public_name(), "score": float(reply.get("score", 0)), "time_ms": int(reply.get("time_ms", 0)), 
			"player_id": String(reply.get("player_id", ""))}
		board.layer = 68
		story.get_tree().current_scene.add_child(board)
		await board.closed
	score.queue_free()



static func _walk_both(story: Node, p: Node3D, to_p: Vector3, foe: Node3D, to_f: Vector3, cam, dist: float, up: Vector3) -> void :
	var state: = {"walking": true}
	foe.walk_to(to_f)
	var walker: = func():
		await p.walk_to(to_p, 8.0)
		state["walking"] = false
	walker.call()
	while state["walking"]:
		if cam:
			cam.focus_fixed((p.global_position + foe.global_position) * 0.5 + up, dist)
		await story.get_tree().process_frame
	await story.wait(0.2)



static func _face(p: Node3D, foe: Node3D) -> void :
	if p.has_method("face_toward"):
		p.face_toward(foe.global_position)
	if foe.has_method("face"):
		foe.face(p.global_position - foe.global_position)


static func _marker(room: Node3D, n: String) -> Vector3:
	var m: = room.find_child(n, true, false) as Node3D
	return m.global_position if m else room.global_position
