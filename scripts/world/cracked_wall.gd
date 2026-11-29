extends Node3D








const PropModel: = preload("res://scripts/interiors/prop_model.gd")
const HGSS_ROOT: = "res://assets/models/"

@export var flag: = "mtmoon_den_open"
@export var target_spawn: = "mm_den_in"

var _block: StaticBody3D
var _face: Node3D
var _mouth: Node3D

var npc_name: String:
	get:
		return "Cracked wall"


func _ready() -> void :
	add_to_group("npc")
	add_to_group("cracked_wall")
	_face = get_parent().get_node_or_null("Props/CrackedWallFace")
	if Game.flags.get(flag, false):
		open()
	else:
		_block = StaticBody3D.new()
		_block.name = "Blocker"
		var cs: = CollisionShape3D.new()
		var sh: = BoxShape3D.new()
		sh.size = Vector3(0.9, 1.8, 0.9)
		cs.shape = sh
		cs.position = Vector3(0, 0.9, 0)
		_block.add_child(cs)
		add_child(_block)



func open() -> void :
	Game.flags[flag] = true

	AnalyticsBeats.beat_once("mtmoon_den_found")
	if is_instance_valid(_block):
		_block.queue_free()
		_block = null
	if is_instance_valid(_face):
		_face.visible = false
	if _mouth == null:
		_mouth = Node3D.new()
		_mouth.name = "Mouth"
		_mouth.set_script(PropModel)
		_mouth.base = HGSS_ROOT
		_mouth.model = "hgss/mt_moon/exit_mouth"
		_mouth.model_scale = 0.9
		_mouth.collide = false
		add_child(_mouth)


func prompt_verb() -> String:
	return "Check"


func prompt_anchor() -> Vector3:
	return global_position + Vector3(0, 1.5, 0)


func interact(_player: Node3D) -> void :
	var h: = Game.get_hud()
	if h == null:
		open()
		return
	if Game.flags.get(flag, false):
		h.open_dialog(npc_name, PackedStringArray(["The gap in the rock leads to the den."]))
		await h.dialog_closed
		return
	h.open_dialog(npc_name, PackedStringArray(["There's a gap in the rock…"]))
	await h.dialog_closed
	if await h.ask_yes_no("", "Squeeze through?"):
		open()
