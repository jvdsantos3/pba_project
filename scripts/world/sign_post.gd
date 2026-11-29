extends Node3D


const Props: = preload("res://scripts/world/props.gd")

@export var title: = "Sign"

@export var inscription: = "WELCOME TO\nPALLET TOWN"
@export var lines: PackedStringArray = PackedStringArray(["..."])
@export var model: = "nature/sign"

@export var board_texts: PackedStringArray = PackedStringArray()
@export var model_scale: = 2.2


@export var model_rot: = 180.0


@export var model_billboard: = false
@export var model_tint: = Color.WHITE

@export var town_colour: = ""

@export var hidden_by_flag: = ""


@export var sets_flag: = ""

@export var story_event: = ""

@export var verb: = ""

@export var done_lines: PackedStringArray = PackedStringArray()

var npc_name: String:
	get:
		return title


func _ready() -> void :
	if hidden_by_flag != "" and Game.flags.get(hidden_by_flag, false):
		queue_free()
		return
	add_to_group("npc")
	if model != "":

		var opts: = {"scale": model_scale, "collide": "box", "rot": model_rot, "tint": model_tint}
		if model_billboard:
			opts["billboard"] = true
		if town_colour != "":
			opts["town_colour"] = town_colour
		var inst: = Props.place(self, model, global_position, opts)
		if model == "pewter_kit/signpost" and board_texts.size() == 2:
			for i in 2:
				var board: = Label3D.new()
				board.text = board_texts[i]
				board.font_size = 32
				board.pixel_size = 0.0013
				board.modulate = Color("593a20")
				board.outline_size = 0
				board.position = Vector3(-0.075 if i == 0 else 0.08, 0.665 if i == 0 else 0.42, 0.09)
				inst.add_child(board)
				Props.pallet_decor(board)
		if model == "pallet_kit/town_sign":
			var label: = Label3D.new()
			label.text = inscription
			label.font_size = 40
			label.pixel_size = 0.002
			label.modulate = Color("593a20")
			label.outline_size = 0
			label.position = Vector3(0, 0.59, 0.1)
			inst.add_child(label)
			Props.pallet_decor(label)


func prompt_verb() -> String:
	return verb if verb != "" and not _done() else "Read"


func _done() -> bool:
	return sets_flag != "" and Game.flags.get(sets_flag, false)



func prompt_anchor() -> Vector3:
	return global_position + Vector3(0, 2.2, 0)


func talk_to(_player: Node3D) -> PackedStringArray:
	return done_lines if _done() and not done_lines.is_empty() else lines


func finish_talk() -> void :
	if story_event != "" and not Game.flags.get(sets_flag, false):
		var st: = get_node_or_null("/root/Story")
		if st:
			st.trigger(story_event, self)
	if sets_flag == "" or Game.flags.get(sets_flag, false):
		return
	Game.flags[sets_flag] = true
	Audio.play("sfx/world/door")
	for n in get_parent().find_children("*", "Node3D", true, false):
		if n.get("requires_flag") == sets_flag and n.has_method("_rebuild"):
			n._rebuild()
		elif n != self and n.get("hidden_by_flag") == sets_flag:
			n.queue_free()
