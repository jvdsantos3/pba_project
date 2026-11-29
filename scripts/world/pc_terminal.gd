extends Node3D











@export var npc_name: = "PC"


@export var action: = 0

@export var story_event: = ""

@export var story_requires_flag: = ""

@export var story_done_flag: = ""

@export var story_lines: PackedStringArray = PackedStringArray()

func _ready() -> void :
	add_to_group("npc")


func prompt_verb() -> String:
	return "Use"



func prompt_anchor() -> Vector3:
	return global_position + Vector3(0, 1.6, 0)


func _story_pending() -> bool:
	if story_event == "":
		return false
	if story_requires_flag != "" and not Game.flags.get(story_requires_flag, false):
		return false
	return not (story_done_flag != "" and Game.flags.get(story_done_flag, false))


func talk_to(_player: Node3D) -> PackedStringArray:
	if _story_pending() and not story_lines.is_empty():
		return story_lines
	return PackedStringArray(["Booted up the PC."])


func finish_talk() -> void :
	if _story_pending():
		var story: = get_node_or_null("/root/Story")
		if story:
			story.trigger(story_event, self)
		return
	var hud: = Game.get_hud()
	if hud and hud.has_method("open_pc"):
		hud.open_pc()
