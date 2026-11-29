extends RefCounted




const Mon: = preload("res://scripts/stats/mon.gd")

const FOSSILS: = {"helix_fossil": ["Omanyte", "lab_revived_helix"], "dome_fossil": ["Kabuto", "lab_revived_dome"], "old_amber": ["Aerodactyl", "lab_revived_amber"]}
const STATE: = "lab_revive_state"
const WHICH: = "lab_revive_which"


static func blaine(story: Node) -> void :
	if Game.flags.get("blaine_lab_done", false):
		return
	await story.begin()
	var blaine: Node3D = story.find_npc("BLAINE")
	var p: Node3D = story.player()
	if blaine == null or p == null:
		Game.flags["blaine_lab_done"] = true
		story.end()
		return
	story.face_each_other(blaine, p)
	var doc = JSON.parse_string(FileAccess.get_file_as_string("res://data/blaine_lab.json"))
	for line in doc.get("lines", []):
		await story.say("BLAINE", [String(line).trim_prefix("BLAINE: ")])

	var door: Vector3 = blaine.global_position + Vector3(0, 0, 3.0)
	await blaine.walk_path([blaine.global_position + Vector3(1.5, 0, 1.0), door])
	Game.flags["blaine_lab_done"] = true
	blaine.queue_free()
	story.end()



static func revive_ready() -> void :
	if int(Game.flags.get(STATE, 0)) == 1:
		Game.flags[STATE] = 2


static func fossil_scientist(story: Node) -> void :
	await story.begin(false)
	var who: = "Scientist"
	var state: = int(Game.flags.get(STATE, 0))
	if state == 2:
		await _give(story, who)
		story.end()
		return
	if state == 1:
		await story.say(who, ["I take a little time!\nYou go for walk a little while!"])
		story.end()
		return
	var choices: Array = []
	for item in FOSSILS:
		if Game.item_count(item) > 0 and not Game.flags.get(FOSSILS[item][1], false):
			choices.append({"id": item, "label": String(item).replace("_", " ").to_upper()})
	await story.say(who, ["Hiya!", "I am important doctor.\nYes, very much so, indeed.", 
		"Here, I study rare POKéMON fossils.\nAll the time, I study.", "You!\nHave you a fossil for me?"])
	if choices.is_empty():
		await story.say(who, ["No!\nIs too bad!"])
		story.end()
		return
	var picked: String = await story.ask_choice(who, "Which fossil?", choices)
	if picked == "":
		await story.say(who, ["No!\nIs too bad!"])
		story.end()
		return
	var species: String = FOSSILS[picked][0]
	var label: = picked.replace("_", " ").to_upper()
	await story.say(who, ["Oh!\nThat is %s, it is!" % label, "It is fossil of %s,\na POKéMON that is already extinct!" % species.to_upper(), 
		"My Resurrection Machine will make\nthat POKéMON live again!"])
	if not await story.ask(who, "Shall I revive it?"):
		await story.say(who, ["Aiyah!\nYou come again!"])
		story.end()
		return
	await story.say("", ["So!\nYou hurry and give me that!", "%s handed over the %s to the weird doctor." % [Game.state.player_name, label]])
	Game.remove_item(picked, 1)
	Game.flags[STATE] = 1
	Game.flags[WHICH] = picked
	await story.say(who, ["I take a little time!\nYou go for walk a little while!"])
	story.end()


static func _give(story: Node, who: String) -> void :
	var item: = String(Game.flags.get(WHICH, ""))
	if not FOSSILS.has(item):
		Game.flags[STATE] = 0
		return
	var species: String = FOSSILS[item][0]
	await story.say(who, ["You late.\nWhere were you?", "Your fossil is back to life!\nIt was %s like I think!" % species.to_upper()])
	var m = Mon.create(species, 5)
	m.owner = "player"
	m.met_level = 5
	m.met_zone = "Cinnabar Lab"
	Game.state.mark_caught(species)
	var tail: = ""
	if Game.state.party.size() < Game.MAX_PARTY:
		Game.state.party.append(m)
	else:
		Game.state.box.append(m)
		tail = "\n%s was sent to the PC box." % species
	Game.party_changed.emit()
	Game.flags[FOSSILS[item][1]] = true
	Game.flags[STATE] = 0
	Game.flags.erase(WHICH)
	Audio.jingle("music/item_get")
	await story.say("", ["%s received the %s from the doctor!%s" % [Game.state.player_name, species.to_upper(), tail]])
