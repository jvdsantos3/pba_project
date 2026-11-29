extends Node3D





const Items: = preload("res://scripts/items.gd")

@export var item_id: = "tiny_mushroom"

var patch = null
var _taken: = false


func _ready() -> void :
	add_to_group("npc")



var npc_name: String:
	get:
		return ""


func prompt_verb() -> String:
	return "Pick up"


func prompt_hidden() -> bool:
	return _taken


func prompt_anchor() -> Vector3:
	return global_position + Vector3(0, 0.9, 0)


func talk_to(_player: Node3D) -> PackedStringArray:
	var n: = Items.item_name(item_id)
	return PackedStringArray(["You found %s!" % n, "You put the %s in the %s pocket." % [n, _pocket_name()]])


func _pocket_name() -> String:
	var pk: = Items.pocket_of(item_id)
	for p in Items.POCKETS:
		if p[0] == pk:
			return p[1]
	return "Items"


func finish_talk() -> void :
	if _taken:
		return
	_taken = true
	remove_from_group("npc")
	Game.add_item(item_id, 1)
	Audio.play("sfx/world/item_pickup")
	Audio.jingle("music/key_item" if Items.pocket_of(item_id) == "key" else "music/item_get")
	if patch != null and patch.has_method("notify_collected"):
		patch.notify_collected(self)
	queue_free()
