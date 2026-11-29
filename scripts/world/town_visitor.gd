extends "res://scripts/npc.gd"


@export var routine_stops: Array = []
@export var start_delay: = 0.0
@export var follower_species: = ""
@export var follower_level: = 4
var companion: Node3D
var current_stop: = 0
var _leg: = 0
var _wait: = 0.0

func _ready() -> void :
	super ()
	if is_queued_for_deletion() or routine_stops.size() < 2: return
	wander_radius = 0.0
	script_speed = 1.05

	set_collision_layer_value(1, false)
	_wait = float(routine_stops[0].get("wait", 2.0)) + start_delay
	row = int(routine_stops[0].get("facing", start_facing))
	if follower_species != "": preload("res://scripts/world/spawn_queue.gd").push(_spawn_companion)

func _spawn_companion() -> void :
	if not is_inside_tree() or is_queued_for_deletion(): return
	var buddy = load("res://scenes/creature.tscn").instantiate()
	buddy.set_script(load("res://scripts/world/npc_companion.gd"))
	buddy.name = String(name) + "Companion"
	buddy.species = follower_species
	buddy.level = follower_level
	buddy.trainer_owned = true
	buddy.owner_name = npc_name
	buddy.is_wild = false
	buddy.move_speed = 1.6
	buddy.trainer = self
	buddy.position = position + Vector3(0.7, 0, 0.6)

	get_parent().add_child(buddy)
	companion = buddy


func _advance(delta: float) -> void :
	if routine_stops.size() < 2:
		super (delta)
		return

	if scripted:
		super (delta)
		return
	var hold: = talking or Game.cutscene or Story.running
	var player = get_tree().get_first_node_in_group("player") as Node3D
	if not hold and player != null and _walk_target != null:
		var to_player: = Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z)
		var direction: = Vector2(_walk_target.x - global_position.x, _walk_target.z - global_position.z)
		hold = to_player.length() < 0.9 and to_player.dot(direction) > 0.0
	if hold:
		var target = _walk_target
		_walk_target = null
		super (delta)
		_walk_target = target
		return
	if _walk_target != null:
		super (delta)
		if _walk_target == null:
			current_stop = _leg
			_wait = float(routine_stops[_leg].get("wait", 2.0))
			row = int(routine_stops[_leg].get("facing", row))
		return
	_wait -= delta
	if _wait <= 0.0:
		_leg = (_leg + 1) % routine_stops.size()
		var at: Array = routine_stops[_leg].pos
		_walk_target = Vector3(float(at[0]), global_position.y, float(at[1]))
	super (delta)
