extends RefCounted





const Mon: = preload("res://scripts/stats/mon.gd")
const Dex: = preload("res://scripts/dex.gd")
const Director: = preload("res://scripts/ui/water_lesson_director.gd")
const COACH: = "Coach Nerissa"
const LESSON_FLAG: = "water_lesson_seen"




static func can_take_pad(mon: RefCounted) -> bool:
	var sp: Dictionary = Dex.species(String(mon.species))
	return not bool(sp.get("swimmer", false)) or bool(sp.get("pad", false))





static func can_cross(mon: RefCounted) -> bool:
	return can_hop(mon) or bool(Dex.species(String(mon.species)).get("swimmer", false))


static func can_hop(mon: RefCounted) -> bool:
	var sp: = String(mon.species)
	return Dex.locomotion(sp) != "hover" and Dex.jump_height(sp) > 0.0\
	and Dex.weight_kg(sp) <= Combatant.JUMP_MAX_KG


static func run(story: Node, npc: Node3D) -> void :
	if not is_instance_valid(npc):
		return
	await story.begin(false)
	var choices: Array = []
	var heavy: = false
	for i in Game.party.size():
		var mon = Game.party[i]
		if can_take_pad(mon) and can_cross(mon):
			choices.append({"id": str(i), "label": "%s  Lv %d" % [mon.display_name, mon.level]})
		elif can_take_pad(mon):
			heavy = true

	var practice: = bool(Game.flags.get(LESSON_FLAG, false))
	if not practice:
		await story.say(COACH, ["Battling on water is a whole different game.", 
			"Platforms, deep water, POKéMON leaping out at you…"])
	if choices.is_empty():
		var why: = ["You need a POKéMON that can hop from one platform to the next for this."]
		if heavy:
			why.append("A POKéMON that's too heavy or can't jump stays put on its stone. It can't hop across!")
		why.append("And WATER POKéMON that only swim can't climb onto the stones. Come back with another!")
		await story.say(COACH, why)
		story.end()
		return
	var question: = "Up for a practice battle against my GOLDEEN?" if practice\
	else "Want me to show you how to use your moves around the platforms?"
	if not await story.ask(COACH, question):
		await story.say(COACH, ["Any time you want a round, I'm right here."])
		story.end()
		return
	var picked: String = await story.ask_choice(COACH, "Which POKéMON will stand on the platform?", choices)
	if picked == "":
		story.end()
		return
	var slot: = int(picked)
	var mon = Game.party[slot]
	mon.heal_full()
	if Game.is_out(slot):
		Game.companions[slot].sync_from_mon()
	await story.say(COACH, ["I'll fully heal it first. Win or lose, nothing is at stake here."] if practice
		else ["I'll fully heal it first. Win or lose, nothing is at stake here.", 
			"My GOLDEEN and I will go easy… at first!"])
	var foe = Mon.create("Goldeen", int(mon.level))
	if not foe.moves.has("aqua_jet"):
		if foe.moves.size() >= 4:
			foe.replace_move(0, "aqua_jet")
		else:
			foe.moves.append("aqua_jet")
	var pads: = _pads(npc)
	var center: = _pool_center(pads, npc)


	var director: CanvasLayer = Director.new()
	director.coach = COACH
	director.pads = pads
	director.pool_center = center
	director.practice = practice
	story.get_tree().current_scene.add_child(director)
	Game.flags[LESSON_FLAG] = true
	var home: = npc.global_position
	npc.scripted = true
	var result: String = await Battle.start_trainer_battle(npc, COACH, [foe], 
		{"learner": slot, "scripted": true, "trainer_class": "swimmer", 
		"center": center, "arena": Vector2(11.0, 8.4), "axis": Vector3.RIGHT})
	if director != null and is_instance_valid(director):
		director.queue_free()
	if is_instance_valid(npc):
		npc.global_position = home
		Transitions.reset_interp(npc)
		npc.scripted = false
	mon.heal_full()
	if Game.is_out(slot):
		Game.companions[slot].sync_from_mon()
	Game.party_changed.emit()
	if result == "won":
		await story.say(COACH, ["Ha! You got the hang of it fast.", "Come back whenever you want another round."])
	elif result == "lost":
		await story.say(COACH, ["Water fights take practice. Your POKéMON is healed.", 
			"Come back whenever you want another round."])
	story.end()



static func _pads(npc: Node3D) -> Array:
	var near: Array = []
	for p in npc.get_tree().get_nodes_in_group("water_platform"):
		if p is Node3D and (p as Node3D).global_position.distance_to(npc.global_position) < 16.0:
			near.append(p)
	near.sort_custom( func(a, b): return a.global_position.x < b.global_position.x)
	return near.slice(0, 2)


static func _pool_center(pads: Array, npc: Node3D) -> Vector3:
	if pads.size() < 2:
		return npc.global_position
	var c: Vector3 = (pads[0].global_position + pads[1].global_position) * 0.5
	return Vector3(c.x, 0.0, c.z)
