extends RefCounted








const League: = preload("res://scripts/league/league.gd")
const BracketUI: = preload("res://scripts/ui/league_bracket.gd")
const RankingUI: = preload("res://scripts/ui/league_ranking.gd")
const DESK: = "League Receptionist"
const CUP_DESK: = "Masters Cup Receptionist"
const LeagueNet: = preload("res://scripts/league/league_net.gd")


static func run(story: Node, source: Node3D, event: String) -> void :
	match event:
		"league_desk":
			await _desk(story)
		"league_online_desk":
			await _online_desk(story)
		"league_ranking":
			Analytics.track("league_board_viewed", {"board": "rankings", "source": "hall"})
			await story.begin(false)
			var ui = RankingUI.new()
			story.get_tree().current_scene.add_child(ui)
			await ui.closed
			story.end()
		"league_bracket":
			if League.running():
				Analytics.track("league_board_viewed", {"board": "bracket", "source": "hall", "league_mode": League.an_mode()})
			await story.begin(false)
			await show_bracket(story)
			story.end()
		"league_exit_guard":
			await _exit_guard(story, source)


static func show_bracket(story: Node) -> void :
	if League.run().is_empty():
		await story.say("", ["No tournament has been held yet."])
		return
	var ui = BracketUI.new()
	story.get_tree().current_scene.add_child(ui)
	await ui.closed



static func rules_lines() -> Array:
	var d: = League.data()
	var sz: Array = d["team_size"]
	var lv: Array = d["levels"]
	return ["The INDIGO LEAGUE: sixteen trainers, one bracket. Lose once and you are out.", 
		"Every round has a limit on how many POKéMON each trainer may use:", 
		"ROUND OF 16: %d POKéMON.\nQUARTER-FINAL and SEMI-FINAL: %d POKéMON." % [int(sz[0]), int(sz[1])], 
		"The FINAL: full teams of %d!" % int(sz[3]), 
		"Only the first POKéMON you send out, up to the limit, may fight. When they are all down, you lose.", 
		"Your opponents get stronger every round: their POKéMON go from Lv %d up to Lv %d in the FINAL." % [int(lv[0]), int(lv[3])], 
		"Between rounds you rest in this hall. You may use your items, but there is no healing,\nand you can't leave the stadium until you win or lose."]



static func next_match_lines() -> Array:
	var r: = League.round_i()
	var foe: = String(League.entrant(League.opponent()).get("name", ""))
	return ["Your next match is the %s, against %s." % [League.ROUND_NAMES[r], foe.to_upper()], 
		"You may use up to %d POKéMON." % int(League.data()["team_size"][r])]


static func _desk(story: Node) -> void :
	await story.begin(false)
	if League.running():
		await story.say(DESK, next_match_lines() + ["The arena gate is open. Good luck!"])
		if await story.ask(DESK, "Shall I explain the rules again?"):
			await story.say(DESK, rules_lines())
		if await story.ask(DESK, "Do you want to withdraw from the tournament?"):
			Analytics.track("league_withdraw", {"league_mode": League.an_mode(), "round": League.round_i(), "where": "desk"})
			League.end_run()
			await story.say(DESK, ["You have withdrawn. You may sign up again whenever you like."])
		story.end()
		return
	await story.say(DESK, ["Sixteen trainers, one bracket. Win four battles in a row and the title is yours."])
	if not await story.ask(DESK, "Would you like to enter the tournament?"):
		await story.say(DESK, ["Please come back when you are ready."])
		story.end()
		return
	await story.say(DESK, ["Before you sign up, here are the rules."] + rules_lines())
	if not await story.ask(DESK, "Sign up now?"):
		story.end()
		return
	League.start_run()
	Analytics.track("league_signup", {"league_mode": "league", "party_size": Game.state.party.size(), "title_n": int(Game.flags.get("league_titles", 0))})
	await story.say(DESK, ["You're in! Here is the bracket."])
	await show_bracket(story)
	await story.say(DESK, next_match_lines() + ["Go through the gate when you are ready!"])
	story.end()




static func _online_desk(story: Node) -> void :
	await story.begin(false)
	if League.running():
		var which: = "the MASTERS CUP" if League.cup() else "the INDIGO LEAGUE"
		await story.say(CUP_DESK, ["You are already entered in %s." % which] + next_match_lines())
		story.end()
		return

	if not bool(Game.flags.get("league_champion", false)):
		await story.say(CUP_DESK, ["The MASTERS CUP is open to CHAMPIONS only.", "Win the INDIGO LEAGUE first, then come back!"])
		story.end()
		return
	if not await story.ask(CUP_DESK, "Would you like to enter this week's MASTERS CUP?"):
		await story.say(CUP_DESK, ["Please come back when you are ready."])
		story.end()
		return
	var reply: Dictionary = await LeagueNet.request("cup")
	if int(reply.get("_status", 0)) != 200 or (reply.get("entrants", []) as Array).size() < 15:
		await story.say(CUP_DESK, ["I'm sorry, I can't reach the POKéMON LEAGUE network right now.", "Please try again later."])
		story.end()
		return
	await story.say(CUP_DESK, ["Before you sign up, here are the rules."] + cup_rules_lines())
	var party: Array = []
	for m in Game.state.party:
		if m != null and not m.egg:
			party.append(LeagueNet.mon_payload(m))
	if LeagueNet.legendary(party):
		await story.say(CUP_DESK, ["One more thing: your team has a legendary POKéMON.", 
			"You may play, but your result won't enter the ranking."])
	elif party.size() < int(League.data()["cup"]["ranked_size"]):
		await story.say(CUP_DESK, ["One more thing: the ranking only counts full teams of %d POKéMON." % int(League.data()["cup"]["ranked_size"]), 
			"You may play, but your result won't enter the ranking."])
	if not await story.ask(CUP_DESK, "Sign up now?"):
		story.end()
		return
	League.start_cup(reply)
	Analytics.track("league_signup", {"league_mode": "cup", "party_size": party.size(), "legendary": LeagueNet.legendary(party), 
		"title_n": int(Game.flags.get("cup_titles", 0))})
	await story.say(CUP_DESK, ["You're in! Here is this week's bracket."])
	await show_bracket(story)
	await story.say(CUP_DESK, next_match_lines() + ["Go through the gate when you are ready!"])
	story.end()



static func cup_rules_lines() -> Array:
	var d: = League.data()
	var c: Dictionary = d["cup"]
	var sz: Array = d["team_size"]
	var lv: Array = c["levels"]
	return ["Your opponents are the HALL OF FAME teams of other CHAMPIONS, the same bracket for everyone this week.", 
		"Their POKéMON are brought to the same strength: Lv %d, %d, %d and %d in the four rounds, fully trained." % [int(lv[0]), int(lv[1]), int(lv[2]), int(lv[3])], 
		"Your POKéMON fight as they are.", 
		"The limits are the tournament's: %d POKéMON in the ROUND OF 16, %d in the QUARTER and SEMI-FINAL, %d in the FINAL." % [int(sz[0]), int(sz[1]), int(sz[3])], 
		"Win all four and your team enters the HALL OF FAME and this week's ranking.", 
		"The stronger your opponents and the weaker your own team, the more points you score!", 
		"Same score? The faster CHAMPION ranks higher.", 
		"Legendary POKéMON may play, but their teams don't enter the ranking.", 
		"Between rounds you rest in this hall: items yes, healing no, and no leaving the stadium."]


static func _exit_guard(story: Node, _source: Node3D) -> void :
	if not League.running():
		return
	await story.begin(false)
	var p: Node3D = story.player()
	await story.say(DESK, ["You can't leave the stadium during the tournament!"])
	if await story.ask(DESK, "Withdraw from the tournament?"):
		Analytics.track("league_withdraw", {"league_mode": League.an_mode(), "round": League.round_i(), "where": "exit"})
		League.end_run()
		await story.say(DESK, ["You have withdrawn. Come back any time."])
	else:
		await p.walk_to(p.global_position + Vector3(0, 0, -1.4), 2.0)
	story.end()
