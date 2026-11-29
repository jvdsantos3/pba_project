extends "res://scripts/npc.gd"





const CRATE: = preload("res://assets/models/hgss/common/crate.glb")


@export var loop_points: = PackedVector3Array()

@export var carry_index: = 1

@export var hatch_index: = 3

@export var inside_time: = 1.4

@export var start_delay: = 0.0

var _leg: = 1
var _delay: = 0.0
var _hidden: = false
var _wait: = 0.0
var _holding: = false
var _crate: Node3D


func _ready() -> void :
	super ()
	if is_queued_for_deletion() or loop_points.size() < 2:
		return
	add_to_group("pier_crew")
	set_collision_layer_value(1, false)
	_crate = CRATE.instantiate() as Node3D
	add_child(_crate)
	_crate.scale = Vector3.ONE * 0.33
	_crate.position = Vector3(0.38, 0.6, 0.0)
	_crate.visible = false
	_delay = start_delay
	if _delay <= 0.0:
		_walk_target = _v(loop_points[_leg])



func _process(delta: float) -> void :
	if Game.flags.get("vm_pokemon_freed", false):
		queue_free()
		return
	if _crate == null or Story.running or Game.cutscene:
		return




	_advance(delta)
	if _delay > 0.0:
		_delay -= delta
		if _delay <= 0.0:
			_walk_target = _v(loop_points[_leg])
		return
	if _hidden:
		_wait -= delta
		if _wait <= 0.0:
			_hidden = false
			visible = true
			_next()
		return
	if _holding:
		return
	if _walk_target != null:
		_pause_for_player()
		return
	if talking:
		return
	if _leg == hatch_index:
		_hidden = true
		_wait = inside_time
		visible = false
		return
	_next()



func _advance(delta: float) -> void :

	if Story.running or Game.cutscene:
		velocity = Vector3.ZERO
		_anim = 0.0
		sprite.frame = display_row() * walk_columns
		return
	super (delta)



func park_at_home() -> void :
	_holding = false
	global_position = _v(loop_points[0])
	_leg = 1
	_walk_target = _v(loop_points[_leg])
	_delay = start_delay
	_hidden = false
	_wait = 0.0
	visible = true
	_crate.visible = false



func _pause_for_player() -> void :
	var p: = get_tree().get_first_node_in_group("player") as Node3D
	if p == null or p.global_position.distance_to(Vector3(global_position.x, p.global_position.y, global_position.z)) > 1.1:
		return
	_holding = true
	var hold: Vector3 = _walk_target
	_walk_target = null
	while is_inside_tree():
		await get_tree().physics_frame
		if not _holding:
			return
		if p == null or p.global_position.distance_to(Vector3(hold.x, p.global_position.y, hold.z)) > 1.3:
			break
	_holding = false
	if is_inside_tree() and not _hidden and visible:
		_walk_target = hold


func _next() -> void :
	_leg = (_leg + 1) % loop_points.size()
	_walk_target = _v(loop_points[_leg])
	_crate.visible = _leg > carry_index and _leg <= hatch_index


func _v(p: Vector3) -> Vector3:
	return Vector3(p.x, global_position.y, p.z)
