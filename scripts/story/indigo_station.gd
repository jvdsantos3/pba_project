extends RefCounted







const TICKET: = "indigo_ticket"
const ON_PLATFORM: = "indigo_on_platform"

const ARMS_HUB: = Vector3(0, 0.55, -0.347)
const OVERWORLD: = "res://scenes/world/overworld.tscn"
const VIRIDIAN_SPAWN: = "vc_center"

const TURNSTILE: = Vector3(-114.0, 0, -416.4)
const CITY_SIDE: = Vector3(-114.0, 0, -418.4)
const PLATFORM_SIDE: = Vector3(-114.0, 0, -413.8)
const DOOR: = Vector3(-116.4, 0, -408.1)
const ARCH_TEXT: = Vector3(-136.0, 3.6, -409.0)
const GUIDE_POST: = Vector3(-134.25, 0, -406.2)


static func run(story: Node, source: Node3D, event: String) -> void :
	match event:
		"indigo_turnstile":
			await _enter(story)
		"indigo_turnstile_out":
			await _leave(story)
		"indigo_train_board":
			await _board(story)
		"indigo_welcome":
			await _welcome(story)




static func _welcome(story: Node) -> void :
	if Game.is_busy() or Game.flags.get("indigo_welcome_done", false):
		return
	await story.begin(false)
	var p: Node3D = story.player()
	var guide: Node3D = story.find_npc("League Guide")
	p.show_alert(true)
	await story.say("LEAGUE GUIDE", ["Hold on there, trainer!"])
	p.show_alert(false)
	if guide != null:
		await guide.walk_to(p.global_position + Vector3(0, 0, -1.1))
		story.face_each_other(guide, p)

	var cam = Game.get_camera_rig()
	if cam:
		cam.focus_fixed(ARCH_TEXT, 14.0)
	await story.say("LEAGUE GUIDE", ["Welcome to INDIGO PLATEAU!"])
	if cam:
		cam.focus_follow(p)
	await story.say("LEAGUE GUIDE", [
		"Every trainer who makes it through VICTORY ROAD ends up here. This is where you get ready for the POKéMON LEAGUE.", 
		"The shops here sell the strongest TMs and battle gear in KANTO. Heal up at the POKéMON CENTER whenever you like.", 
		"The STADIUM is at the top of the city. The LEAGUE isn't taking challengers yet, but you can check in at the reception.", 
		"And this is for you."])

	Game.flags["indigo_welcome_done"] = true
	await story.receive_item(TICKET, 1, "the INDIGO TICKET", "the LEAGUE GUIDE")
	await story.say("LEAGUE GUIDE", ["With the INDIGO TICKET you can ride the express to VIRIDIAN CITY and back, as often as you like.", 
		"The station is at the end of the east lane. Take your time. A champion is made in the preparation!"])
	if guide != null:
		await guide.walk_to(GUIDE_POST)
		guide.face(Vector3(0, 0, 1))
	story.end()



static func _spin(story: Node) -> void :
	var t: = story.get_tree().get_first_node_in_group("indigo_turnstile") as Node3D
	if t != null:

		var base: = t.transform
		var pivot: = Transform3D(Basis.IDENTITY, ARMS_HUB)
		var tw: = t.create_tween()
		tw.tween_method( func(a: float):
			t.transform = base * pivot * Transform3D(Basis(Vector3(0, 0, 1), a), Vector3.ZERO) * pivot.affine_inverse(), 
			0.0, TAU / 3.0, 0.45).set_trans(Tween.TRANS_SINE)
	Audio.play("sfx/world/door")



static func _pass(p: Node3D, to: Vector3) -> void :
	var mask: int = p.collision_mask
	p.set_collision_mask_value(2, false)
	await p.walk_to(Vector3(TURNSTILE.x, p.global_position.y, TURNSTILE.z), 3.0)
	await p.walk_to(Vector3(to.x, p.global_position.y, to.z), 3.0)
	p.collision_mask = mask


static func _enter(story: Node) -> void :
	if Game.is_busy():
		return
	await story.begin(false)
	var p: Node3D = story.player()
	var guard: Node3D = story.find_npc("Station Guard")
	if guard != null:
		story.face_each_other(guard, p)
	if Game.item_count(TICKET) <= 0:
		p.show_alert(true)
		await story.say("GUARD", ["Hold it! The platform is for passengers only.", 
			"You need an INDIGO TICKET to ride the express. The LEAGUE GUIDE by the arch can help you."])
		p.show_alert(false)
		await p.walk_to(Vector3(CITY_SIDE.x, p.global_position.y, CITY_SIDE.z), 3.0)
		story.end()
		return
	await story.say("GUARD", ["Ticket, please."])
	await story.say("", ["%s showed the INDIGO TICKET." % Game.state.player_name])
	await story.say("GUARD", ["Thank you! The express to VIRIDIAN CITY is waiting at the platform.", "Have a good trip!"])
	_spin(story)
	await _pass(p, PLATFORM_SIDE)
	Game.flags[ON_PLATFORM] = true
	story.end()


static func _leave(story: Node) -> void :
	if Game.is_busy():
		return
	await story.begin(false)
	var p: Node3D = story.player()
	_spin(story)
	await _pass(p, CITY_SIDE)
	Game.flags[ON_PLATFORM] = false
	story.end()


static func _board(story: Node) -> void :
	if Game.is_busy():
		return
	await story.begin(false)
	var p: Node3D = story.player()
	if not await story.ask("", "Board the express to VIRIDIAN CITY?"):
		await p.walk_to(p.global_position + Vector3(0, 0, -1.2), 2.0)
		story.end()
		return
	await p.walk_to(Vector3(DOOR.x, p.global_position.y, DOOR.z), 3.0)
	p.visible = false
	await story.wait(0.6)
	var cars: = story.get_tree().get_nodes_in_group("indigo_train")
	for car in cars:
		var tw: = (car as Node3D).create_tween()
		tw.tween_property(car, "position:x", (car as Node3D).position.x + 28.0, 3.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not cars.is_empty():
		await story.wait(2.4)
	Game.flags[ON_PLATFORM] = false
	await story.goto(OVERWORLD, VIRIDIAN_SPAWN)
	p = story.player()
	if p != null:
		p.visible = true
	await story.say("", ["The express arrived in VIRIDIAN CITY."])
	story.end()
