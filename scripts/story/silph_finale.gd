extends Node


signal stage_changed(stage: String)
signal fight_ready
signal laboratory_revealed

const Controls: = preload("res://scripts/controls.gd")
const Mon: = preload("res://scripts/stats/mon.gd")
const CaptureFX: = preload("res://scripts/capture_fx.gd")
const Creature: = preload("res://scripts/creature.gd")
const HUD: = preload("res://scripts/hud.gd")
const ELEVATOR: = Vector3(12.0, 0.05, 8.5)
const PLAYER_MARK: = Vector3(0, 0.05, 5.5)
const LAB_ENTRANCE: = Vector3(0, 0, 7.4)
const CENTER_SCENE: = "res://scenes/interiors/saffron_interiors.tscn"
const CENTER_SPAWN: = "sf_center_in"
const FLOORS_SCENE: = "res://scenes/interiors/silph_co_interiors.tscn"
const LIFT_REACH: = 2.4
const MUSIC_KEY: = "silph_finale"
const FLAG_DONE: = "silph_finale_won"
const FLAG_SHOWDOWN: = "viridian_final_showdown_unlocked"
const ROCKET_SPEAKERS: = {"GIOVANNI": "Giovanni", "KOGA": "Koga", "LT. SURGE": "Surge", "SABRINA": "Sabrina"}
const OPENING: = [
	["GIOVANNI", ["So... you made it to the top, RED.", "You crossed Kanto collecting badges. Proof that powerful Pokemon would obey you.", "Silph has helped us take that principle one step further. Soon, the entire world will obey Team Rocket."]], 
	["KOGA", ["A world without discipline is a world of weakness. We will give it order."]], 
	["LT. SURGE", ["You can argue with an army, kid. Try arguing with a thunderstorm!"]], 
	["SABRINA", ["Ice, lightning, fire... three minds bound to one command. No one will be able to resist."]], 
	["GIOVANNI", ["Articuno. Zapdos. Moltres. With their power, even the sky belongs to us.", "You should have stayed downstairs."]], 
]

var arena: Node3D
var hud: CanvasLayer
var stage: = "arrival"
var running: = false
var auto: = false
var fight_bodies: Array = []
var guest_bodies: Array = []
var badges: Array[Node3D] = []
var friendly_leaders: Dictionary = {}
var _walkers: Array[Sprite3D] = []
var _t: = 0.0
var _old_party: Array = []
var _rental: = false
var _old_no_whiteout: = false
var _old_auto_dialog: = false
var _old_autopilot: = false
var _old_name: = ""
var _elevator_doors: Array[MeshInstance3D] = []
var _doors_open: = false
var _lift_busy: = false
var _lift_anchor: Node3D
var _lift_prompt_on: = false
var _objective: Label
var corridor: Node3D
var lab_cover: MeshInstance3D
var lab_fog: ShaderMaterial
var lab_revealed: = false
var lab_reveal_complete: = false
var _partition_cutaway: = false
var _partition: Array[GeometryInstance3D] = []
var _corridor_sign: Label3D

func _ready() -> void :
	arena = get_parent()
	auto = OS.get_cmdline_user_args().has("--auto-finale")
	_old_auto_dialog = Debug.auto_dialog
	_old_autopilot = Battle.autopilot
	_old_no_whiteout = Battle.no_whiteout
	_old_name = Game.state.player_name
	if not SaveGame.enabled and Game.party.is_empty():

		_rental = true
		_old_party = Game.party.duplicate()
		Game.party.clear()
		for species in ["Charizard", "Pikachu"]:
			Game.party.append(Mon.create(species, 60))
		Game.state.player_name = "RED"
	hud = HUD.new()
	hud.layer = 10
	arena.add_child(hud)
	Game.battle_started.connect(_battle_started)
	Game.battle_ended.connect(_battle_ended)
	arena.arena_revealed.connect(_rocket_observers)
	_build_corridor()
	_build_elevator()
	_lift_anchor = preload("res://scripts/interiors/lift_prompt_anchor.gd").new()
	_lift_anchor.name = "LiftPrompt"
	arena.add_child(_lift_anchor)
	_lift_anchor.position = Vector3(ELEVATOR.x, 0.0, 7.9)
	arena.blue.hide()
	arena.green.hide()
	arena.player.position = ELEVATOR
	arena.player.face_toward(Vector3(12, 0, 10.3))
	_elevator(true)
	_objective = Label.new()
	_objective.text = "SILPH CO. / EXECUTIVE FLOOR\nFollow the corridor to the laboratory.\n(Press %s at the lift to go back down.)" % Controls.key_label("interact")
	_objective.position = Vector2(24, 24)
	hud.add_child(_objective)
	if Game.flags.get(FLAG_DONE, false) and not _rental:
		lab_cover.hide()
		lab_revealed = true
		lab_reveal_complete = true
		arena.show_ruined()
		arena.enemies.hide()
		arena.blue.hide()
		arena.green.hide()
		for bird in arena.birds:
			bird.hide()
		_set_stage("won")
		_objective.text = "Giovanni awaits at VIRIDIAN CITY GYM.\nThe lift is open: press %s beside it to go back down to 10F." % Controls.key_label("interact")
	else:
		Audio.push_music(MUSIC_KEY, "music/silph_finale_approach", 1.5)
	if Game.flags.get("_silph_battle_checkpoint", false):
		Game.flags.erase("_silph_battle_checkpoint")
		_prepare_battle_checkpoint.call_deferred()
	if auto and stage == "arrival":
		Debug.auto_dialog = true
		Battle.autopilot = true
		_auto_approach()


func _prepare_battle_checkpoint() -> void :
	arena.show_ruined()
	lab_cover.hide()
	lab_revealed = true
	lab_reveal_complete = true
	_rocket_observers()
	arena.player.position = Vector3(TRAINER_X, 0.05, 0)
	arena.player.face_toward(Vector3(FOE_X, 0, 0))
	arena.blue.show()
	arena.green.show()
	arena.blue.position = Vector3(TRAINER_X, 0, -4.5)
	arena.green.position = Vector3(TRAINER_X, 0, 4.5)
	arena.blue.frame = 9
	arena.green.frame = 9
	for b in arena.birds:
		b.hide()
	_hold_camera()
	Game.cutscene = false
	arena.player.controls_enabled = true
	_objective.text = "SILPH CO. / ROOFTOP\nPress %s to start the legendary battle." % Controls.key_label("interact")
	_set_stage("retry")

func _set_stage(value: String) -> void :
	stage = value
	stage_changed.emit(stage)
	print("[silph] ", stage)

func _build_corridor() -> void :
	corridor = Node3D.new()
	corridor.name = "AccessCorridor"
	arena.intact.add_child(corridor)
	var wall: Material = arena._structure(Color(0.29, 0.37, 0.4), 2)
	var trim: Material = arena._structure(Color(0.16, 0.23, 0.28), 0)
	var light: Material = arena._material(Color(0.6, 0.82, 0.9), 0.7)
	arena._box(corridor, Vector3(0, 0.015, 10.2), Vector3(31.5, 0.025, 5.2), arena._material(Color(0.13, 0.19, 0.21)))

	for side in [-1.0, 1.0]:
		_partition.append(arena._box(corridor, Vector3(side * 8.8, 1.55, LAB_ENTRANCE.z), Vector3(14.4, 3.1, 0.35), wall, true))
		arena._box(corridor, Vector3(side * 8.8, 0.25, LAB_ENTRANCE.z + 0.2), Vector3(14.4, 0.09, 0.04), light)
		_partition.append(arena._box(corridor, Vector3(side * 1.7, 0.85, LAB_ENTRANCE.z + 0.05), Vector3(0.18, 1.7, 0.5), trim, true))
	_partition.append(arena._box(corridor, Vector3(0, 2.4, LAB_ENTRANCE.z), Vector3(3.2, 1.4, 0.35), wall, true))
	var sign: = Label3D.new()
	_corridor_sign = sign
	sign.text = "LABORATORY"
	sign.font_size = 32
	sign.pixel_size = 0.007
	sign.position = Vector3(0, 2.3, LAB_ENTRANCE.z + 0.2)
	corridor.add_child(sign)

	arena._box(corridor, Vector3(6, 0.035, 10.3), Vector3(12, 0.012, 0.07), light)
	arena._box(corridor, Vector3(0, 0.035, 9.0), Vector3(0.07, 0.012, 2.6), light)
	for x in [-9.5, 6.0]:
		arena._furniture(corridor, "gym_kit/server2", Vector3(x, 0.03, 8.25))
		arena._furniture(corridor, "ship_kit/table01", Vector3(x, 0.03, 9.2), 0.0, 0.4)
	for x in [-12.4, -6.4, 3.5, 8.5]:
		arena._furniture(corridor, "ship_kit/plant01", Vector3(x, 0.03, 8.25), 0.0, 0.85)
	lab_fog = ShaderMaterial.new()
	lab_fog.shader = preload("res://shaders/silph_lab_fog.gdshader")
	lab_fog.set_shader_parameter("reveal", 0.0)
	lab_fog.render_priority = 120
	lab_cover = arena._box(arena.intact, Vector3(0, 4.7, -2.8), Vector3(31.9, 9.6, 20), lab_fog)
	lab_cover.name = "UnexploredLaboratory"
	lab_cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _reveal_laboratory() -> void :
	if lab_revealed:
		return
	lab_revealed = true
	_objective.text = "SILPH CO. / LABORATORY"
	var tween: = create_tween()
	tween.tween_method( func(value: float): lab_fog.set_shader_parameter("reveal", value), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	await tween.finished
	lab_cover.hide()
	lab_reveal_complete = true
	laboratory_revealed.emit()

func _cut_away_partition() -> void :
	_partition_cutaway = true
	var tween: = create_tween().set_parallel(true)
	for piece in _partition:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tween.tween_property(piece, "transparency", 0.92, 0.3)
	_corridor_sign.hide()

func _build_elevator() -> void :
	var metal: Material = arena._structure(Color(0.18, 0.25, 0.28), 0)
	var doors: Material = arena._structure(Color(0.42, 0.5, 0.52), 2)
	var panel: Material = arena._material(Color(0.22, 0.8, 0.9), 1.2)
	var root: = Node3D.new()
	root.name = "ArrivalElevator"
	arena.add_child(root)

	for x in [10.95, 13.05]:
		arena._box(root, Vector3(x, 1.05, 7.57), Vector3(1.0, 2.1, 0.18), metal, true)
	arena._box(root, Vector3(12, 1.85, 7.57), Vector3(1.1, 0.6, 0.18), metal, true)

	arena._box(root, Vector3(12, 1.05, 6.72), Vector3(3.0, 2.1, 1.16), metal, true)

	arena._box(root, Vector3(12, 0.665, 7.61), Vector3(1.1, 1.33, 0.02), arena._material(Color(0.015, 0.025, 0.04)))
	for x in [11.38, 12.62]:
		arena._box(root, Vector3(x, 0.7, 7.7), Vector3(0.12, 1.4, 0.16), metal)
	arena._box(root, Vector3(12, 1.48, 7.7), Vector3(2.2, 0.16, 0.2), metal)
	for x in [11.75, 12.25]:
		_elevator_doors.append(arena._box(root, Vector3(x, 0.625, 7.66), Vector3(0.48, 1.25, 0.08), doors, true))
	arena._box(root, Vector3(12.88, 0.85, 7.74), Vector3(0.12, 0.22, 0.06), panel)
	var label: = Label3D.new()
	label.text = "11F"
	label.font_size = 28
	label.position = Vector3(12, 1.65, 7.76)
	label.pixel_size = 0.006
	root.add_child(label)



func _elevator(open: bool) -> void :
	_doors_open = open
	var tween: = create_tween().set_parallel(true)
	for i in _elevator_doors.size():
		if not open:
			_elevator_doors[i].show()
		var x: = 11.75 if i == 0 else 12.25
		if open:
			x += -0.5 if i == 0 else 0.5
		tween.tween_property(_elevator_doors[i], "position:x", x, 0.45)
	await tween.finished
	if open and _doors_open:
		for door in _elevator_doors:
			door.hide()

func _process(delta: float) -> void :
	_t += delta
	_update_lift_prompt()
	for sprite in _walkers:
		sprite.frame = int(sprite.get_meta("walk_row", 3)) * sprite.hframes + 1 + int(_t * 8) % 2
	if stage == "arrival":
		if _doors_open and arena.player.position.z > 10.0:
			_elevator(false)
		_follow_camera()
		if not lab_revealed and absf(arena.player.position.x) < 1.7 and arena.player.position.z <= LAB_ENTRANCE.z + 1.8:
			_reveal_laboratory()
		if lab_revealed and not _partition_cutaway and arena.player.position.z < LAB_ENTRANCE.z + 0.4:
			_cut_away_partition()
		if lab_reveal_complete and absf(arena.player.position.x) < 2.2 and arena.player.position.z < 6.5 and arena.player.position.z > 2:
			confrontation()
	elif stage == "won":

		_follow_camera()
	elif stage in AFTERMATH or stage == "retry":
		_hold_camera()
	elif stage == "battle" and Battle.in_battle:

		arena.camera.position = arena.CAMERA_WIDE
		arena.camera.look_at(arena.AIM_WIDE)
		_watch_legend()
		_ally_ai(delta)
		_legend_ai(delta)


func _follow_camera() -> void :
	var focus: Vector3 = arena.player.position + Vector3(0, 0.6, 0)
	focus.x = clampf(focus.x, -12, 12)
	focus.z = minf(focus.z, 6.5)
	arena.camera.fov = 35.0
	arena.camera.position = focus + arena.GAME_CAMERA_OFFSET
	arena.camera.look_at(focus)


func _update_lift_prompt() -> void :
	var near: bool = stage in ["arrival", "won"] and not _lift_busy and not Battle.in_battle and not hud.is_dialog_open()\
	and _near_lift()
	if near:
		hud.show_interact_prompt(_lift_anchor)
	elif _lift_prompt_on:
		hud.hide_interact_prompt()
	_lift_prompt_on = near

func _near_lift() -> bool:
	return Vector2(arena.player.position.x - ELEVATOR.x, arena.player.position.z - ELEVATOR.z).length() <= LIFT_REACH



func _use_elevator() -> void :
	if _lift_busy or Battle.in_battle or hud.is_dialog_open():
		return
	_lift_busy = true
	arena.player.controls_enabled = false

	var choices: Array = [{"id": "10", "label": "10F"}, {"id": "cancel", "label": "CANCEL"}]
	var chosen: String = await hud.ask_choice("SILPH ELEVATOR", "Which floor?", choices)
	if chosen == "" or chosen == "cancel":
		arena.player.controls_enabled = true
		_lift_busy = false
		return
	Audio.play("sfx/world/door")

	Transitions.go_to(FLOORS_SCENE, "silph_10f_exec", true)

func _auto_approach() -> void :
	await get_tree().process_frame
	await _walk_player(Vector3(12, 0.05, 10.3))
	await _walk_player(Vector3(0, 0.05, 10.3))
	await _walk_player(PLAYER_MARK)

func _walk_player(target: Vector3) -> void :
	arena.player.controls_enabled = false
	var deadline: = Time.get_ticks_msec() + 12000
	while arena.player.position.distance_to(target) > 0.15 and Time.get_ticks_msec() < deadline:
		var direction: Vector3 = target - arena.player.position
		arena.player.script_move = Vector2(direction.x, direction.z).normalized()
		await get_tree().physics_frame
	arena.player.script_move = Vector2.ZERO
	arena.player.velocity = Vector3.ZERO
	if stage == "arrival":
		arena.player.controls_enabled = true

func _say(speaker: String, lines: Array) -> void :
	var actor: Sprite3D
	if ROCKET_SPEAKERS.has(speaker):
		actor = arena.enemies.get_node(ROCKET_SPEAKERS[speaker])
	elif friendly_leaders.has(speaker):
		actor = friendly_leaders[speaker]
	elif speaker == "BLUE":
		actor = arena.blue
	elif speaker == "GREEN":
		actor = arena.green
	if actor != null:
		var direction: Vector3 = arena.player.global_position - actor.global_position
		actor.frame = arena.SpriteLook.facing_row(Vector2(direction.x, direction.z), 0) * actor.hframes
		arena.player.face_toward(actor.global_position)
	hud.open_dialog(speaker, PackedStringArray(lines))
	await hud.dialog_closed

func confrontation() -> void :
	if running or stage != "arrival" or not lab_reveal_complete:
		return
	running = true
	_set_stage("confrontation")
	_objective.hide()
	Game.cutscene = true
	arena.player.controls_enabled = false
	await _walk_player(PLAYER_MARK)
	arena.player.face_toward(arena.giovanni.global_position)
	arena.camera.position = arena.CAMERA_CLOSE
	arena.camera.look_at(arena.AIM_CLOSE)
	for beat in OPENING:
		await _say(beat[0], beat[1])
	_set_stage("reinforcements")
	await _arrive_rivals()
	await _say("BLUE", ["RED! You weren't planning to take all the credit, were you?", "We're helping you stop Team Rocket. Try to keep up!"])
	await _say("GREEN", ["You're not facing them alone, RED. We'll finish this together."])
	await _say("GIOVANNI", ["Three children. How touching.", "Leaders. Your badges. Let us show them what real power looks like."])
	_set_stage("badge_activation")
	await _frame_tubes()
	_show_badges()
	await _say("KOGA", ["The Soul Badge binds their spirits."])
	await _say("LT. SURGE", ["The Thunder Badge supplies the charge!"])
	await _say("SABRINA", ["And the Marsh Badge links their minds. Three wills... silenced."])
	await _say("GIOVANNI", ["The Earth Badge is the master key. My command is absolute.", "Articuno! Zapdos! Moltres! Awaken! Let this city witness the birth of our new world!"])
	await _power_tubes()
	_set_stage("destruction")
	Audio.pop_music(MUSIC_KEY, 0.4)
	arena.release()
	while arena.phase != arena.Phase.RUINED:
		await get_tree().process_frame
	_clear_badges()
	arena.player.controls_enabled = false
	await _say("BLUE", ["He blew the whole roof off! Those things are out of control!"])
	await _say("GREEN", ["They're fighting the machine's command. We have to break its hold on them!"])
	await _say("BLUE", ["One at a time, RED! Switch in when yours goes down. We'll hold the left side!"])
	Game.cutscene = false
	running = false
	await start_fight()

func _arrive_rivals() -> void :
	await _elevator(true)
	for i in 2:
		var sprite: Sprite3D = arena.blue if i == 0 else arena.green
		sprite.position = ELEVATOR + Vector3(0, 0, -0.7 * i)
		sprite.show()
		sprite.set_meta("walk_row", 0)
		_walkers.append(sprite)
		var walk: = create_tween()
		walk.tween_property(sprite, "position", Vector3(12, 0, 10.3), 0.45)
		walk.tween_callback( func(): sprite.set_meta("walk_row", 1))
		walk.tween_property(sprite, "position", Vector3(-0.6 if i == 0 else 0.6, 0, 10.3), 1.5)
		walk.tween_callback( func(): sprite.set_meta("walk_row", 3))
		walk.tween_property(sprite, "position", Vector3(-0.6 if i == 0 else 0.6, 0, 5.0), 1.1)
		walk.tween_callback( func(): sprite.set_meta("walk_row", 1 if i == 0 else 2))
		walk.tween_property(sprite, "position", Vector3(-2 if i == 0 else 2, 0, 5), 0.4)
		await walk.finished
		_walkers.erase(sprite)
		sprite.frame = 3 * sprite.hframes
	await _elevator(false)

func _frame_tubes() -> void :
	var from_position: Vector3 = arena.camera.position
	var from_focus: Vector3 = arena.AIM_CLOSE
	var target: Vector3 = arena.AIM_WIDE + arena.GAME_CAMERA_OFFSET * 1.65
	var tween: = create_tween()
	tween.tween_method( func(weight: float):
		arena.camera.position = from_position.lerp(target, weight)
		arena.camera.look_at(from_focus.lerp(arena.AIM_WIDE, weight))
		arena.camera.fov = lerpf(35, 42, weight), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	await tween.finished

func _show_badges() -> void :
	var leaders: Array[Node] = arena.enemies.get_children()
	for i in 4:
		var owner_index: int = [1, 2, 3, 0][i]
		var badge: = Node3D.new()
		badge.position = leaders[owner_index].position + Vector3(0, 1.5, 0)
		arena.add_child(badge)
		var color: Color = [Color(0.75, 0.55, 0.95), Color(1, 0.85, 0.15), Color(1, 0.45, 0.75), Color(0.35, 0.85, 0.5)][i]
		var medal: MeshInstance3D = arena._cylinder(badge, Vector3.ZERO, 0.22, 0.07, arena._material(color, 2))
		medal.rotation_degrees.x = 70
		var label: = Label3D.new()
		label.text = ["SOUL", "THUNDER", "MARSH", "EARTH"][i]
		label.position.y = 0.35
		label.pixel_size = 0.006
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		badge.add_child(label)
		badges.append(badge)

func _power_tubes() -> void :
	var rays: = Node3D.new()
	arena.add_child(rays)
	for i in 3:
		var a: = badges[i].position
		var b: = Vector3((i - 1) * 8, 3.5, -6)
		var ray: MeshInstance3D = arena._cylinder(rays, (a + b) * 0.5, 0.06, a.distance_to(b), arena._material(arena.COLORS[i], 3))
		ray.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
		Vfx.burst(a, arena.COLORS[i], 12, 0.6, 1.2, 0.08)
		var key: Vector3 = badges[3].position
		var link: MeshInstance3D = arena._cylinder(rays, (key + a) * 0.5, 0.035, key.distance_to(a), arena._material(Color(0.65, 1, 0.7), 2))
		link.quaternion = Quaternion(Vector3.UP, (a - key).normalized())
	Audio.play("sfx/moves/beam_charge", -4, 0.8)
	Audio.play("sfx/moves/thunder", -10, 1.4)
	await get_tree().create_timer(0.5).timeout
	Audio.play("sfx/moves/beam_fire", -6, 0.7)
	await get_tree().create_timer(0.5).timeout
	rays.queue_free()

func _clear_badges() -> void :
	for badge in badges:
		badge.queue_free()
	badges.clear()

func _healthy_slots() -> Array[int]:
	var slots: Array[int] = []
	for i in Game.party.size():
		if Game.party[i].hp > 0 and not Battle.sea_barred(Game.party[i]):
			slots.append(i)
	return slots





const BLUE_TEAM: = {
	"Charizard": [["", 4], ["Pidgeot", 0], ["Alakazam", -2], ["Rhydon", 0], ["Exeggutor", 0], ["Gyarados", 0]], 
	"Blastoise": [["", 4], ["Pidgeot", 0], ["Alakazam", -2], ["Rhydon", 0], ["Arcanine", 0], ["Exeggutor", 0]], 
	"Venusaur": [["", 4], ["Pidgeot", 0], ["Alakazam", -2], ["Rhydon", 0], ["Gyarados", 0], ["Arcanine", 0]], 
}
const GREEN_TEAM: = [["", 4], ["Clefable", -1], ["Pidgeot", 0], ["Ninetales", 0], ["Nidoqueen", 0], ["Jolteon", 0]]

const ALLY_LEVEL_CUT: = 3
const FinaleAi: = preload("res://scripts/story/finale_ai.gd")
const DexData: = preload("res://scripts/dex.gd")
const FINAL_FORM: = {"Bulbasaur": "Venusaur", "Charmander": "Charizard", "Squirtle": "Blastoise"}

const ALLY_X: = -6.5
const FOE_X: = 7.0
const TRAINER_X: = -11.5
const ROCKET_X: = 12.5
const ROCKET_Z: = [-4.5, -1.5, 1.5, 4.5]
const ASIDE: = [Vector3(9.5, 0.1, -6.0), Vector3(9.5, 0.1, 0.0), Vector3(9.5, 0.1, 6.0)]

const THIRDS: = 3

const LEGEND_HP_MULT: = 2
const TERRAIN_KINDS: = ["ice", "thunder", "fire"]
const ENTRANCE: = [
	"ARTICUNO uses ICE BEAM! The roof freezes over.", 
	"ZAPDOS calls down THUNDER! Watch the marked ground.", 
	"MOLTRES uses FLAMETHROWER! The roof is ablaze.", 
]
const Terrain: = preload("res://scripts/story/finale_terrain.gd")


const AFTERMATH: = ["liberation", "epilogue", "departure", "friends_arrival", "farewell", "farewell_departure", "return_to_center"]

func _hold_camera() -> void :
	arena.camera.position = arena.CAMERA_WIDE
	arena.camera.fov = 42.0
	arena.camera.look_at(arena.AIM_WIDE)

var _stint: = [0, 0, 0]
var _down: = [false, false, false]
var _swapping: = false
var _terrain: Node3D

func _starters() -> Array:
	var blue_start: = String(Game.flags.get("rival_starter", "Squirtle"))
	if not FINAL_FORM.has(blue_start):
		blue_start = "Squirtle"
	var mine: = ""
	for name in FINAL_FORM:
		if Game.flags.get("starter_" + String(name).to_lower(), false):
			mine = name
	var green_start: = ""
	for name in FINAL_FORM:
		if name != blue_start and name != mine:
			green_start = name
	if green_start == "":
		green_start = "Bulbasaur" if blue_start != "Bulbasaur" else "Squirtle"
	return [FINAL_FORM[blue_start], FINAL_FORM[green_start]]

func _team(trainer_name: String, roster: Array, starter: String, level: int) -> Array:
	var team: Array = []
	for entry in roster:
		var mon = Mon.create(starter if entry[0] == "" else entry[0], clampi(level + int(entry[1]) - ALLY_LEVEL_CUT, 5, 100))
		mon.owner = trainer_name
		team.append(mon)
	return team

func _bench(body: Node3D, benched: bool) -> void :
	body.visible = not benched
	body.process_mode = Node.PROCESS_MODE_DISABLED if benched else Node.PROCESS_MODE_INHERIT
	var shape: = body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape != null:
		shape.set_deferred("disabled", benched)

func start_fight() -> void :
	if Battle.in_battle:
		return
	var healthy: = _healthy_slots()
	if healthy.is_empty():
		await _say("GREEN", ["We need a healthy Pokemon on your side, RED. Heal your team, then talk to us."])
		_set_stage("retry")
		arena.player.controls_enabled = true
		return
	_set_stage("battle_intro")
	Game.cutscene = false
	Battle.no_whiteout = true
	Battle.max_fighters = 3
	Battle.wild_arena = Vector2(22, 14)
	Battle.wild_arena_center = Vector3(0, 0, 0)
	Battle.wild_music = "music/silph_finale_boss"
	Battle.boss_hook = _legend_fell
	_stint = [0, 0, 0]
	_down = [false, false, false]
	_swapping = false

	arena.player.position = Vector3(TRAINER_X, 0.05, 0)
	arena.player.face_toward(Vector3(FOE_X, 0, 0))
	arena.blue.position = Vector3(TRAINER_X, 0, -4.5)
	arena.green.position = Vector3(TRAINER_X, 0, 4.5)
	arena.blue.frame = 9
	arena.green.frame = 9
	var level: = 0
	for i in healthy:
		level += int(Game.party[i].level)
	level = clampi(roundi(float(level) / healthy.size()), 5, 95)

	for i in 3:
		arena.birds[i].hide()
		var foe = Encounters.spawn_mon(Mon.create(arena.SPECIES[i], mini(level + 5, 100)), arena, 
			Vector3(FOE_X, 0.1, 0), true)
		foe.mon.stats["hp"] = int(foe.mon.stats["hp"]) * LEGEND_HP_MULT
		foe.mon.hp = foe.mon.max_hp
		foe.sync_from_mon()
		foe.mode = Creature.Mode.IDLE
		foe.remove_from_group("wild")
		foe.set_meta("capture_blocked", true)
		foe.set_meta("persist_fainted", true)
		foe.facing = Vector3.LEFT
		fight_bodies.append(foe)
		if i > 0:
			_bench(foe, true)
	if _terrain == null:
		_terrain = Terrain.new()
		_terrain.name = "FinaleTerrain"
		arena.add_child(_terrain)
		_terrain.floor_material = arena.floor_material

	var starters: = _starters()
	var lines: Array = []
	for g in 2:
		var trainer: Sprite3D = arena.blue if g == 0 else arena.green
		var roster: Array = BLUE_TEAM[starters[0]] if g == 0 else GREEN_TEAM
		var team: = _team("BLUE" if g == 0 else "GREEN", roster, starters[g], level)
		var first = team.pop_front()
		var at: = Vector3(ALLY_X, 0.05, -4.5 if g == 0 else 4.5)
		await CaptureFX.send_out(self, arena, trainer.global_position + Vector3(0, 1, 0), at, "poke_ball")
		var guest = Encounters.spawn_mon(first, arena, at, false)
		guest.mode = Creature.Mode.IDLE
		guest.remove_from_group("wild")
		guest.facing = Vector3.RIGHT
		guest.set_meta("battle_deploy_at", at)
		guest_bodies.append(guest)
		guest.set_meta("guest_line", {"queue": team, "trainer": trainer})
		lines.append(guest.get_meta("guest_line"))
		Audio.cry(first.species, at)
		var reveal: Tween = Vfx.send_out_reveal(guest)
		if reveal != null:
			await reveal.finished
	fight_bodies[0].set_meta("battle_deploy_at", Vector3(FOE_X, 0.1, 0))
	Battle.guest_allies = guest_bodies.duplicate()
	Battle.guest_lines = lines
	Battle.guest_tier = "high"
	Battle.guest_item = "full_restore"
	Battle.ai_hazard = _terrain.ai_hazard
	Battle.start_battle(fight_bodies[0])

func _battle_started(_lead, _foe) -> void :
	if stage != "battle_intro":
		return
	arena.player.position = Vector3(TRAINER_X, 0.05, 0)
	arena.player.face_toward(Vector3(FOE_X, 0, 0))
	if is_instance_valid(Battle.partner):
		Battle.partner.global_position = Vector3(ALLY_X, 0.1, 0)
		Transitions.reset_interp(Battle.partner)
		Battle.partner.facing = Vector3.RIGHT
	arena.blue.frame = 9
	arena.green.frame = 9
	for i in guest_bodies.size():
		if is_instance_valid(guest_bodies[i]):
			guest_bodies[i].global_position = Vector3(ALLY_X, 0.1, -4.5 if i == 0 else 4.5)
			Transitions.reset_interp(guest_bodies[i])
			guest_bodies[i].facing = Vector3.RIGHT
	fight_bodies[0].global_position = Vector3(FOE_X, 0.1, 0)
	Transitions.reset_interp(fight_bodies[0])
	fight_bodies[0].facing = Vector3.LEFT
	_set_stage("battle")
	_legend_arrives(0, false)
	fight_ready.emit()
	print("[silph] fight ready: %d allies / %d foes" % [Battle.allies.size(), Battle.foes().size()])

var _ai_t: = 0.0
var _target_t: = 0.0
var _last_target: Node = null

func _damaging_types(moves: Array) -> Array:
	var out: Array = []
	for id in moves:
		var mv: Dictionary = DexData.move(String(id))
		if float(mv.get("power", 0.0)) > 0.0 and not out.has(String(mv.get("type", ""))):
			out.append(String(mv.get("type", "")))
	return out



func _ally_ai(delta: float) -> void :
	_ai_t -= delta
	for line in Battle.guest_lines:
		line["wait"] = maxf(float(line.get("wait", 0.0)) - delta, 0.0)
	if _ai_t > 0.0 or _swapping or Battle._intro or not is_instance_valid(Battle.wild) or not Battle.wild.alive():
		return
	_ai_t = 0.5
	var foe_types: Array = Battle.wild.types
	var foe_moves: = _damaging_types(Battle.wild.moves)
	for g in Battle.guest_allies.duplicate():
		if not is_instance_valid(g) or not g.alive():
			continue
		var line: Dictionary = Battle._guest_line(g)
		if float(line.get("wait", 0.0)) > 0.0 or line.queue.is_empty():
			continue
		var entries: Array = [{"types": g.types, "move_types": _damaging_types(g.moves), "hp": g.hp, "max_hp": g.max_hp}]
		for mon in line.queue:
			entries.append({"types": mon.types, "move_types": _damaging_types(mon.moves), "hp": mon.hp, "max_hp": mon.max_hp})
		var pick: = FinaleAi.pick(entries, foe_types, foe_moves)
		if pick > 0:
			line["wait"] = FinaleAi.SWAP_GAP
			Battle.swap_guest(g, line, line.queue[pick - 1])


func _legend_ai(delta: float) -> void :
	_target_t -= delta
	if _target_t > 0.0 or _swapping or Battle._intro or not is_instance_valid(Battle.wild) or not Battle.wild.alive():
		return
	_target_t = 4.0
	var foe_moves: = _damaging_types(Battle.wild.moves)
	var best: Node = null
	var best_score: = -99.0
	for a in Battle.allies:
		if not is_instance_valid(a) or not a.alive():
			continue
		var score: = FinaleAi.target_score(a.types, float(a.hp) / maxf(float(a.max_hp), 1.0), foe_moves, a == _last_target, randf() * 0.5)
		if score > best_score:
			best_score = score
			best = a
	if best != null:
		Battle.wild.opponent = best
		_last_target = best


func _watch_legend() -> void :
	if _swapping or Battle._intro or not is_instance_valid(Battle.wild):
		return
	var i: = fight_bodies.find(Battle.wild)
	var foe = Battle.wild
	if i < 0 or not foe.alive() or _stint[i] >= THIRDS - 1:
		return
	if foe.hp > _stint_floor(i):
		return
	_stint[i] += 1
	var nxt: = _next_legend(i)
	if nxt >= 0:
		_legend_arrives(nxt, true, i)


func _stint_floor(i: int) -> int:
	if _stint[i] >= THIRDS - 1:
		return 0
	return int(ceil(float(fight_bodies[i].max_hp) * (1.0 - float(_stint[i] + 1) / THIRDS)))

func _next_legend(from: int) -> int:
	for k in range(1, 4):
		var j: = (from + k) % 3
		if not _down[j] and j != from:
			return j
	return -1


func _legend_fell(fallen) -> bool:
	var i: = fight_bodies.find(fallen)
	if i < 0:
		return false
	_down[i] = true
	var nxt: = _next_legend(i)
	if nxt < 0:
		return false

	var side: = create_tween()
	side.tween_property(fallen, "global_position", ASIDE[i], 0.9)
	await _legend_arrives(nxt, false)
	return true


func _legend_arrives(nxt: int, swap: bool, leaving: = -1) -> void :
	_swapping = true
	if swap and leaving >= 0:
		var old = fight_bodies[leaving]
		old.mode = Creature.Mode.IDLE
		old.process_mode = Node.PROCESS_MODE_DISABLED
		Audio.cry(old.species, old.global_position, 0.9)
		var out: = create_tween().set_parallel(true)
		out.tween_property(old, "global_position", old.global_position + Vector3(10, 7, 0), 0.9)
		out.tween_property(old.sprite, "modulate:a", 0.0, 0.9)
		await out.finished
		_bench(old, true)
		old.sprite.modulate.a = 1.0
	var bird = fight_bodies[nxt]
	bird.hp_floor = _stint_floor(nxt)
	bird.combat.auto_brain("high", "", "")
	bird.ai_think_scale = 0.8
	_target_t = 0.0
	print("[silph] %s enters: stint %d, hp %d/%d, locked at %d" % [bird.species, _stint[nxt] + 1, bird.hp, bird.max_hp, bird.hp_floor])
	_terrain.apply("")
	if swap or _down.has(true):
		_bench(bird, false)
		Battle.swap_wild(bird)
	Audio.cry(bird.species, bird.global_position, 0.85, 3.0)
	Dialogue.msg(ENTRANCE[nxt], 5.4, "info")
	await _signature_move(nxt, bird)
	_swapping = false



func _signature_move(i: int, bird) -> void :
	var paused: Array = []
	for fighter in Battle.allies + Battle.foes():
		if is_instance_valid(fighter):
			paused.append([fighter, fighter.process_mode])
			fighter.process_mode = Node.PROCESS_MODE_DISABLED
	var hit_pause_before: bool = Battle.pause_for_evolution
	Battle.pause_for_evolution = true
	var controls_before: bool = arena.player.controls_enabled
	arena.player.controls_enabled = false
	_terrain.apply(TERRAIN_KINDS[i])
	_terrain.cinematic = true
	_terrain.weather.bird = bird
	_terrain.weather.progress = 0.0
	Audio.play_at(["sfx/moves/pack/ice-beam", "sfx/moves/thunder", "sfx/moves/pack/flamethrower"][i], Vector3.ZERO, -4.0)
	var clock: = {"last": 0.0}
	var fly: = create_tween()
	fly.tween_method( func(t: float):
		if not is_instance_valid(bird):
			return
		var delta: = t - float(clock.last)
		clock.last = t
		var pose: = signature_pose(t)
		var before: Vector3 = bird.global_position
		bird.global_position = pose.position
		Transitions.reset_interp(bird)
		var facing: Vector3 = bird.global_position - before
		facing.y = 0.0
		if facing.length() > 0.001:
			bird.facing = facing.normalized()
		bird._animate(delta, true)
		bird._status_roll(pose.bank)
		_terrain.weather.casting = t > 0.55 and t < 2.9
		_terrain.weather.progress = clampf((t - 0.55) / 2.4, 0.0, 1.0)
	, 0.0, 5.4, 5.4)
	await fly.finished
	if is_instance_valid(bird):
		bird.global_position = Vector3(FOE_X, 0.1, 0)
		Transitions.reset_interp(bird)
		bird.facing = Vector3.LEFT
		bird._status_roll(0.0)
	_terrain.weather.casting = false
	_terrain.weather.bird = null
	_terrain.weather.progress = 1.0
	_terrain.cinematic = false
	for state in paused:
		if is_instance_valid(state[0]):
			state[0].process_mode = state[1]
	Battle.pause_for_evolution = hit_pause_before
	arena.player.controls_enabled = controls_before

static func signature_pose(t: float) -> Dictionary:
	var f: = clampf((t - 0.5) / 2.4, 0, 1)
	var r: = clampf((t - 2.9) / 2.5, 0, 1)
	var q: = 1.0 - r
	if t < 2.9:
		return {"position": Vector3(13 - 26 * f, 2.8 + sin(f * TAU) * 0.8, sin(f * TAU) * 1.8), 
			"bank": -0.1 + cos(f * TAU) * 0.23}

	return {"position": Vector3(-13 * q * q * q - 57 * q * q * r + 51 * q * r * r + FOE_X * r * r * r, 
		lerpf(2.8, 0.1, r) + sin(r * PI) * 1.5, -24 * q * q * r - 36 * q * r * r), 
		"bank": sin(r * TAU) * 0.42}

func _rocket_observers() -> void :

	for i in arena.enemies.get_child_count():
		var sprite: Sprite3D = arena.enemies.get_child(i)
		sprite.position = Vector3(ROCKET_X, 0, ROCKET_Z[i])
		sprite.frame = 0

func _rocket_return() -> void :

	await _walk_player(PLAYER_MARK)
	var positions: = [Vector3(0, 0, 1), Vector3(-3, 0, -0.5), Vector3(3, 0, -0.5), Vector3(5, 0, -0.5)]
	var walk: = create_tween().set_parallel(true)
	for i in arena.enemies.get_child_count():
		var sprite: Sprite3D = arena.enemies.get_child(i)
		sprite.set_meta("walk_row", 0)
		_walkers.append(sprite)
		walk.tween_property(sprite, "position", positions[i], 2.4)
	for i in 2:
		var rival: Sprite3D = arena.blue if i == 0 else arena.green
		rival.set_meta("walk_row", 2 if i == 0 else 1)
		_walkers.append(rival)
		walk.tween_property(rival, "position", Vector3(-2 if i == 0 else 2, 0, 5), 2.4)
	await walk.finished
	for sprite in _walkers:
		sprite.frame = 0
	_walkers.clear()
	arena.blue.frame = 9
	arena.green.frame = 9

func _rocket_depart() -> void :
	await _leave_via_elevator(arena.enemies.get_children())
	arena.enemies.hide()
	await _rooftop_camera()

func _leave_via_elevator(actors: Array) -> void :
	await _elevator(true)
	for i in actors.size():
		var sprite: Sprite3D = actors[i]
		_walkers.append(sprite)
		sprite.set_meta("walk_row", 2)
		var walk: = create_tween()
		walk.tween_interval(maxf(0.0, (sprite.position.x + 4.0) / 3.5) + i * 0.8)
		walk.tween_property(sprite, "position:x", 7.5, absf(7.5 - sprite.position.x) / 3.5)
		walk.tween_callback( func(): sprite.set_meta("walk_row", 0))
		walk.tween_property(sprite, "position:z", 10.3, absf(10.3 - sprite.position.z) / 3.5)
		walk.tween_callback( func(): sprite.set_meta("walk_row", 2))
		walk.tween_property(sprite, "position:x", 12.0, 4.5 / 3.5)
		walk.tween_callback( func(): sprite.set_meta("walk_row", 3))
		walk.tween_property(sprite, "position:z", 7.3, 3.0 / 3.5)
		walk.tween_callback( func():

			sprite.hide()
			_walkers.erase(sprite))
	while not _walkers.is_empty():
		await get_tree().process_frame
	await _elevator(false)

func _rooftop_camera() -> void :
	_hold_camera()

func _friendly_epilogue() -> void :

	for slot in Game.companions.keys():
		Game.recall(slot)
	await get_tree().create_timer(Game.RECALL_SECS).timeout
	_set_stage("friends_arrival")
	await _elevator(true)
	var names: = ["MISTY", "BROCK", "ERIKA"]
	var textures: = ["NPC_149_Gym_Leader_Misty", "NPC_148_Gym_Leader_Brock", "NPC_151_Gym_Leader_Erika"]
	var stations: = [Vector3(-3, 0, 2), Vector3(0, 0, 1), Vector3(3, 0, 2)]
	for i in 3:
		var sprite: Sprite3D = arena._person(arena, "res://assets/sprites/hd2d/%s.png" % textures[i], Vector3(12, 0, 7.3))
		sprite.name = names[i].capitalize()
		friendly_leaders[names[i]] = sprite
		_walkers.append(sprite)
		sprite.set_meta("walk_row", 0)
		var walk: = create_tween()
		walk.tween_interval(i * 0.55)
		walk.tween_property(sprite, "position:z", 10.3, 3.0 / 3.5)
		walk.tween_callback( func(): sprite.set_meta("walk_row", 1))
		walk.tween_property(sprite, "position:x", 7.5, 4.5 / 3.5)
		walk.tween_callback( func(): sprite.set_meta("walk_row", 3))
		walk.tween_property(sprite, "position:z", stations[i].z, (10.3 - stations[i].z) / 3.5)
		walk.tween_callback( func(): sprite.set_meta("walk_row", 1))
		walk.tween_property(sprite, "position:x", stations[i].x, (7.5 - stations[i].x) / 3.5)
		walk.tween_callback( func():
			sprite.frame = 0
			_walkers.erase(sprite))
	while not _walkers.is_empty():
		await get_tree().process_frame
	await _elevator(false)
	_set_stage("farewell")
	await _say("MISTY", ["RED! BLUE! GREEN! We saw the roof come down! Are you all right?", "You saved those Pokemon... and the whole city. Thank you."])
	await _say("BROCK", ["The Rocket grunts downstairs are retreating. Silph's staff are safe.", "You three stood together when it mattered. I'm proud of you."])
	await _say("ERIKA", ["The city feels peaceful again. Those beautiful birds are finally free.", "Silph's staff have arranged a teleport to Saffron's Pokemon Center. Let Nurse Joy look after your team."])
	await _say("BLUE", ["We make a pretty good team. Don't get used to me saying that!", "See you around, RED. Keep training."])
	await _say("GREEN", ["Next time, let's pick somewhere with a roof.", "Take care, RED. We'll see each other again soon."])
	await _say("MISTY", ["We'll help everyone get downstairs. See you soon, RED!"])
	await _say("BROCK", ["Rest up before you face Giovanni. Good luck, my friend."])
	await _say("ERIKA", ["Until we meet again, RED."])
	_set_stage("farewell_departure")
	var friends: Array = [arena.blue, arena.green]
	friends.append_array(friendly_leaders.values())
	await _leave_via_elevator(friends)
	await _rooftop_camera()

func _teleport_to_center() -> void :
	var at: Vector3 = arena.player.global_position
	var color: = Color(0.75, 0.55, 1.0)
	Vfx.shockwave(at + Vector3.UP * 0.05, 1.2, color, 0.7)
	Vfx.burst(at + Vector3.UP * 0.6, color, 18, 0.7, 1.6, 0.08)
	var blink: = create_tween().set_parallel(true)
	blink.tween_property(arena.player.sprite, "scale", Vector3(0.08, 1.6, 1), 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	blink.tween_property(arena.player.sprite, "transparency", 1.0, 0.3).set_delay(0.4)
	await blink.finished

	_rental = false

	Transitions.go_to(CENTER_SCENE, CENTER_SPAWN, true)

func _legendary_departure() -> void :

	await get_tree().create_timer(0.7).timeout
	var rise: = create_tween().set_parallel(true)
	for i in 3:
		var bird: Sprite3D = arena.birds[i]
		var body = fight_bodies[i]
		bird.position = body.global_position if is_instance_valid(body) else ASIDE[i]
		bird.transparency = 1.0
		bird.scale = Vector3(0.8, 0.4, 1)
		bird.show()
		if is_instance_valid(body):
			body.set_physics_process(false)
			rise.tween_property(body.sprite, "modulate:a", 0.0, 0.4)
		rise.tween_property(bird, "transparency", 0.0, 0.4)
		rise.tween_property(bird, "scale", Vector3.ONE, 0.9)
		rise.tween_property(bird, "position:y", 3.6 + i * 0.35, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await rise.finished
	for body in fight_bodies:
		if is_instance_valid(body):
			body.hide()
	fight_bodies.clear()
	await _say("BLUE", ["Look! They're free from Team Rocket's control!"])
	arena.player.face_toward(Vector3(0, 0, -5))
	arena.blue.frame = 9
	arena.green.frame = 9
	var flight: = create_tween().set_parallel(true)
	for i in 3:
		var bird: Sprite3D = arena.birds[i]
		var destination: = Vector3((i - 1) * 30, 12 + i, -75)
		bird.set_meta("flight_direction", destination - bird.position)
		Audio.cry(arena.SPECIES[i], bird.global_position)
		flight.tween_property(bird, "position", destination, 5.0)
	await flight.finished
	for bird in arena.birds:
		bird.hide()

func _battle_ended(result: String) -> void :
	if stage not in ["battle", "battle_intro"]:
		return
	if _terrain != null:
		_terrain.clear()
	Battle.boss_hook = Callable()
	Battle.no_whiteout = _old_no_whiteout
	Battle.wild_arena = Vector2.ZERO
	Battle.wild_arena_center = Vector3.INF
	Battle.wild_music = ""
	guest_bodies.clear()
	if result != "won":
		for body in fight_bodies:
			if is_instance_valid(body):
				body.queue_free()
		fight_bodies.clear()
	Game.cutscene = true
	arena.player.controls_enabled = false
	if result == "won":
		hud.results_log.dismiss()
		hud.level_card.set_process(false)
		hud.level_card.hide()
		_set_stage("liberation")
		await _legendary_departure()
		_set_stage("epilogue")
		await _say("GREEN", ["They're safe now. Giovanni... it's over."])
		await _rocket_return()
		await _say("KOGA", ["Their spirits could not be bound. We underestimated them... and you."])
		await _say("LT. SURGE", ["You stood your ground against all three. I'll give you that, kid."])
		await _say("SABRINA", ["Their minds are free. There is nothing left for us here."])
		await _say("GIOVANNI", ["Enjoy your victory, RED. You have stopped my plan. You have not defeated me.", "Come to the VIRIDIAN CITY GYM. I'll be waiting for you.", "No machines. No borrowed power. You and me. One final showdown.", "Enough. We're leaving."])
		Game.flags[FLAG_SHOWDOWN] = true
		await _say("SABRINA", ["We will meet again, RED."])
		_set_stage("departure")
		await _rocket_depart()
		await _friendly_epilogue()
		Game.flags[FLAG_DONE] = true
		_set_stage("return_to_center")
		await _teleport_to_center()
		return
	else:
		_set_stage("retry")
		await _say("BLUE", ["We're still with you, RED. Regroup and press %s when you're ready to try again." % Controls.key_label("interact")])
	Game.cutscene = false
	arena.player.controls_enabled = true

func _unhandled_key_input(event: InputEvent) -> void :
	if stage in ["arrival", "won"] and event.is_pressed() and not event.is_echo() and event.is_action_pressed("interact")\
	and _near_lift():
		_use_elevator()
		return
	if stage == "retry" and event.is_pressed() and not event.is_echo() and event.is_action_pressed("interact"):
		start_fight()

func _exit_tree() -> void :
	Audio.pop_music(MUSIC_KEY, 0.5)
	Battle.wild_music = ""
	Battle.boss_hook = Callable()
	Game.cutscene = false
	Debug.auto_dialog = _old_auto_dialog
	Battle.autopilot = _old_autopilot
	Battle.no_whiteout = _old_no_whiteout
	if _rental:
		for body in Game.companions.values():
			if is_instance_valid(body):
				body.queue_free()
		Game.companions.clear()
		Game.party.clear()
		Game.party.append_array(_old_party)
		Game.state.player_name = _old_name
