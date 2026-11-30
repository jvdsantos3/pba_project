extends Node3D
# The Mew hunt of the Pallet Woods (feature mew-quest). Once the three clues are found, a glowing Mew waits in the
# woods at night. Walking up to it the first time makes it flee to another spot; the second time it can be fought
# (a StaticMon, uid pw_mew). If the fight ends as fled or lost it waits at a new spot; won or caught sets the static flag
# and the hunt ends for good.
const StaticMonScript: = preload("res://scripts/world/static_mon.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")

const UID: = "pw_mew"
const APPROACH: = 4.0
const FIGHT_RANGE: = 3.0
const FLEE_SECS: = 1.2
const CHECK_EVERY: = 1.0

# Local positions of the places Mew can wait at; spot 0 is where it first shows up, spot 1 is where it flees to.
@export var spots: PackedVector3Array = PackedVector3Array()
@export var level: = 30

var stage: = "none"           # none | decoy | fled | fight
var spot: = 0
var decoy: Creature
var fighter: Node3D
var _moving: = false
var _t: = 0.0


func _ready() -> void :
	Game.battle_ended.connect(_on_battle_ended)
	refresh.call_deferred()


func _process(delta: float) -> void :
	_t += delta
	if _t >= CHECK_EVERY:
		_t = 0.0
		refresh()
	if stage == "decoy" or stage == "fled":
		var p: = Game.get_player()
		if p != null:
			step(p.global_position)


func active() -> bool:
	if spots.size() < 2 or Game.flags.get("static_" + UID, false) or not Game.flags.get("mew_quest_started", false):
		return false
	if Game.state != null and Game.state.dex_caught.has("Mew"):
		return false
	for i in [1, 2, 3]:
		if not Game.flags.get("mew_clue_%d" % i, false):
			return false
	var clock: = get_node_or_null("/root/Clock")
	return clock != null and clock.period() == "night"


func refresh() -> void :
	if Battle.in_battle:
		return
	if active():
		if stage == "none":
			# Mew only flees the very first time: on later nights it waits at the second spot, ready to be fought.
			var fled_before: bool = Game.flags.get("mew_fled_once", false)
			spot = 1 if fled_before else 0
			_spawn_decoy(spot)
			stage = "fled" if fled_before else "decoy"
	elif stage != "none":
		_clear()


func step(player_pos: Vector3) -> void :
	if stage == "decoy" and _flat(player_pos, spots[0]) < APPROACH:
		_flee()
	elif stage == "fled" and not _moving and _flat(player_pos, spots[spot]) < FIGHT_RANGE:
		_start_fight()


func _flat(from: Vector3, local_spot: Vector3) -> float:
	var at: Vector3 = to_global(local_spot)
	return Vector2(from.x - at.x, from.z - at.z).length()


func _spawn_decoy(index: int) -> void :
	var m = MonScript.create("Mew", level)
	var at: Vector3 = to_global(spots[index])
	decoy = Encounters.spawn_mon(m, get_parent(), at, true, Creature.Behaviour.PASSIVE)
	decoy.remove_from_group("wild")
	decoy.mode = Creature.Mode.IDLE
	decoy.peace_timer = 0.0
	decoy.set_physics_process(false)
	var spr: = decoy.get("sprite") as Sprite3D
	if spr != null:
		spr.shaded = false
		spr.modulate = Color(1.25, 1.2, 1.35, 1.0)
	var glow: = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.95)
	glow.light_energy = 1.4
	glow.omni_range = 6.0
	decoy.add_child(glow)
	Audio.cry("Mew", at)


func _flee() -> void :
	spot = 1
	stage = "fled"
	Game.flags["mew_fled_once"] = true
	_move_decoy_to(spot)


func _move_decoy_to(index: int) -> void :
	if decoy == null or not is_instance_valid(decoy):
		return
	_moving = true
	var from: Vector3 = decoy.global_position
	var to: Vector3 = to_global(spots[index])
	var tw: = create_tween()
	tw.tween_method( func(k: float) -> void :
		if is_instance_valid(decoy):
			var pos: = from.lerp(to, k)
			pos.y += 1.2 * sin(PI * k)
			decoy.global_position = pos, 0.0, 1.0, FLEE_SECS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback( func() -> void : _moving = false)


func _start_fight() -> void :
	_free_decoy()
	var parent: = get_parent()
	var at: Vector3 = parent.to_local(to_global(spots[spot]))
	var st: = Node3D.new()
	st.set_script(StaticMonScript)
	st.uid = UID
	st.species = "Mew"
	st.level = level
	st.touch = true
	st.arena_center = at
	st.arena_size = Vector2(10, 10)
	st.ai_tier = "high"
	st.position = at
	parent.add_child(st)
	fighter = st
	stage = "fight"


func _on_battle_ended(result: String) -> void :
	if stage != "fight":
		return
	if result == "won" or result == "caught":
		_clear()
		return
	if result == "fled" or result == "lost":
		_free_fighter()
		var options: Array = []
		for i in spots.size():
			if i != spot:
				options.append(i)
		spot = options[randi() % options.size()]
		_spawn_decoy(spot)
		stage = "fled"


func _free_decoy() -> void :
	if decoy != null and is_instance_valid(decoy):
		decoy.queue_free()
	decoy = null


func _free_fighter() -> void :
	if fighter != null and is_instance_valid(fighter):
		var pet = fighter.get("_pet")
		if pet != null and is_instance_valid(pet):
			pet.queue_free()
		fighter.queue_free()
	fighter = null


func _clear() -> void :
	_free_decoy()
	_free_fighter()
	_moving = false
	stage = "none"
	spot = 0
