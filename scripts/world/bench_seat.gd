extends Node3D






const Picnic: = preload("res://scripts/world/picnic.gd")


const STAND_M: = 0.95
const RING_M: = 1.5


var rot: = 0.0
var _picnic: Node3D = null
var _player: Node3D = null
var npc_name: = "Bench"
var _stood_frame: = -1


func _ready() -> void :
	add_to_group("npc")


func front() -> Vector3:
	return Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(rot))


func ring_center() -> Vector3:
	return global_position + front() * RING_M


func focus_reach() -> float:
	return 2.2


func seated() -> bool:
	return _picnic != null


func prompt_verb() -> String:
	return "Rest"


func prompt_hidden() -> bool:
	var p: = Game.get_player()
	return seated() or p == null or p.mount != null or Game.biking



func sit_down(player: Node3D) -> void :

	if Engine.get_process_frames() == _stood_frame or seated() or Game.is_busy() or get_tree().get_first_node_in_group("picnic") != null:
		return
	_player = player
	player.global_position = global_position
	player.velocity = Vector3.ZERO
	player.seated = true
	player.row = 0 if front().z >= 0.0 else 3
	_picnic = Picnic.new()
	get_parent().add_child(_picnic)
	_picnic.ended.connect(_stand, CONNECT_ONE_SHOT)
	_picnic.begin(player, self)
	var hud: = Game.get_hud()
	if hud != null:
		hud.hide_interact_prompt()


func _stand() -> void :
	_stood_frame = Engine.get_process_frames()
	_picnic = null
	if is_instance_valid(_player):
		_player.seated = false
		_player.global_position = global_position + front() * STAND_M
	var hud: = Game.get_hud()
	if hud != null:
		hud.hide_interact_prompt()
