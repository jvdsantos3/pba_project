extends RefCounted


const Mon: = preload("res://scripts/stats/mon.gd")
const DEFAULT_NPC: = "Move Tutor"

const ARENA_CENTER: = Vector3(312, 0, -442)
const ARENA_SIZE: = Vector2(12, 5)


static func tutors() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/move_tutors.json"))


static func eligible(mon: RefCounted, tutor: Dictionary) -> bool:
	return mon.species in tutor.eligible and not mon.moves.has(tutor.move)




static func _gift(story: Node, tutor: Dictionary) -> void :
	await story.begin(false)
	var lines: Dictionary = tutor.get("lines", {})
	var who: = String(tutor.get("npc", DEFAULT_NPC))
	var choices: Array = []
	for i in Game.party.size():
		var mon = Game.party[i]
		if eligible(mon, tutor):
			choices.append({"id": str(i), "label": "%s  Lv %d" % [mon.display_name, mon.level]})
	if choices.is_empty():
		var compatible: bool = Game.party.any( func(mon): return mon.species in tutor.eligible)
		var line: = String(lines.get("already" if compatible else "none", ""))
		await story.say(who, [line])
		story.end()
		return

	var cost: Dictionary = tutor.get("cost", {})
	if not cost.is_empty() and Game.item_count(String(cost.get("item", ""))) < int(cost.get("n", 1)):
		await story.say(who, lines.get("nocost", []))
		story.end()
		return
	await story.say(who, lines.get("intro", []))
	if not await story.ask(who, String(lines.get("ask", ""))):
		await story.say(who, lines.get("declined", []))
		story.end()
		return
	var picked: String = await story.ask_choice(who, String(lines.get("which", "")), choices)
	if picked == "":
		story.end()
		return
	var learner = Game.party[int(picked)]
	if await Progression.teach_move(learner, tutor.move):
		if not cost.is_empty():
			Game.remove_item(String(cost.get("item", "")), int(cost.get("n", 1)))
		await story.say(who, lines.get("taught", []))
	story.end()


static func run(story: Node, npc: Node3D, id: String) -> void :
	var tutor: Dictionary = tutors().get(id, {})
	if tutor.is_empty() or not is_instance_valid(npc):
		return
	if not tutor.has("partner"):

		await _gift(story, tutor)
		return
	await story.begin(false)
	var label: String = String(tutor.move).replace("_", " ").to_upper()
	var choices: Array = []
	for i in Game.party.size():
		var mon = Game.party[i]
		if eligible(mon, tutor):
			choices.append({"id": str(i), "label": "%s  Lv %d" % [mon.display_name, mon.level]})
	if choices.is_empty():
		var compatible: bool = Game.party.any( func(mon): return mon.species in tutor.eligible)
		var line: = "All your compatible POKéMON already know %s." if compatible else "None of your POKéMON can learn %s."
		await story.say("Black Belt", [line % label])
		story.end()
		return
	if not await story.ask("Black Belt", "One POKéMON each, at the same level. No items. Ready to spar?"):
		await story.say("Black Belt", ["You'll be back when you understand the worth of %s." % label])
		story.end()
		return
	var picked: String = await story.ask_choice("Black Belt", "Who wants to learn %s?" % label, choices)
	if picked == "":
		story.end()
		return
	var slot: = int(picked)
	var learner = Game.party[slot]
	learner.heal_full()
	if Game.is_out(slot):
		Game.companions[slot].sync_from_mon()
	var foe = Mon.create(String(tutor.partner), int(learner.level))

	if not foe.moves.has(tutor.move):
		if foe.moves.size() >= 4:
			foe.replace_move(0, tutor.move)
		else:
			foe.moves.append(tutor.move)
	var home: = npc.global_position
	var spectator: Node3D
	var spectator_home: = Vector3.ZERO
	for other in npc.get_parent().get_children():
		if other != npc and other.get("story_event") in ["mega_punch_tutor", "mega_kick_tutor"]:
			spectator = other
			spectator_home = other.global_position
			spectator.global_position = Vector3(315, home.y, -445)
			Transitions.reset_interp(spectator)
			break
	npc.scripted = true
	var result: String = await Battle.start_trainer_battle(npc, "Black Belt", [foe], 
		{"learner": slot, "scripted": true, "trainer_class": "black_belt", 
		"center": ARENA_CENTER, "arena": ARENA_SIZE})
	if is_instance_valid(npc):
		npc.global_position = home
		Transitions.reset_interp(npc)
		npc.scripted = false
	if is_instance_valid(spectator):
		spectator.global_position = spectator_home
		Transitions.reset_interp(spectator)
	learner.heal_full()
	if Game.is_out(slot):
		Game.companions[slot].sync_from_mon()
	Game.party_changed.emit()
	if result == "won":
		await story.say("Black Belt", ["A fine victory! Now for %s." % label])
		await Progression.teach_move(learner, tutor.move)
	elif result == "lost":
		await story.say("Black Belt", ["Keep training! Your POKéMON is healed. Come back for another spar."])
	story.end()
