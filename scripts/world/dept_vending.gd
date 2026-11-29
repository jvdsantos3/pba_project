extends Node3D





const Shop: = preload("res://scripts/state/shop.gd")
const ItemsData: = preload("res://scripts/items.gd")
const DRINKS: = ["fresh_water", "soda_pop", "lemonade"]

var npc_name: = "Vending machine"


func _ready() -> void :
	add_to_group("npc")


func prompt_verb() -> String:
	return "Use"


func prompt_anchor() -> Vector3:
	return global_position + Vector3(0, 2.0, 0)



func interact(_player: Node3D) -> void :
	var hud: = Game.get_hud()
	if hud == null:
		return
	while true:
		var items: Array = []
		for id in DRINKS:
			items.append({"id": id, "label": "%s  %s" % [ItemsData.item_name(id).to_upper(), 
				"₽%d" % Shop.price(id)]})
		items.append({"id": "cancel", "label": "CANCEL"})
		var pick: String = await hud.ask_choice("", "A vending machine!\nWhat does it have?", items)
		if pick == "" or pick == "cancel":
			hud.open_dialog("", PackedStringArray(["Not thirsty!"]))
			await hud.dialog_closed
			return
		if not Shop.buy(Game.state, pick, 1):
			hud.open_dialog("", PackedStringArray(["Oops, not enough money!"]))
			await hud.dialog_closed
			return
		Audio.play("sfx/ui/confirm")
		hud.open_dialog("", PackedStringArray(["A can of %s popped out!" % ItemsData.item_name(pick).to_upper()]))
		await hud.dialog_closed
