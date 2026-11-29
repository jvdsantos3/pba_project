extends Node3D




const SCENE: = "res://scenes/interiors/celadon_dept_interiors.tscn"
const FLOORS: = [["5f", "5F"], ["4f", "4F"], ["3f", "3F"], ["2f", "2F"], ["1f", "1F"]]

var npc_name: = "Floor panel"


func _ready() -> void :
	add_to_group("npc")


func prompt_verb() -> String:
	return "Use"


func prompt_anchor() -> Vector3:
	return global_position + Vector3(0, 1.6, 0)



func interact(_player: Node3D) -> void :
	var hud: = Game.get_hud()
	if hud == null:
		return
	var items: Array = []
	for f in FLOORS:
		items.append({"id": f[0], "label": f[1]})
	items.append({"id": "cancel", "label": "CANCEL"})
	var id: String = await hud.ask_choice("", "Which floor do you want?", items)
	if id == "" or id == "cancel":
		return
	Audio.play("sfx/world/door")

	Transitions.go_to(SCENE, "cd_%s_lift" % id, true)
