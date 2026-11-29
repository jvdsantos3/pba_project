extends SceneTree
# usage: godot --headless --script res://tools/checks/scene_harness.gd
# Instantiates the viewer scene, picks pikachu in the selector, presses Attack then Idle, prints one line per step.
func _initialize() -> void:
	var scene = load("res://tools/sprite_viewer.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var sel: OptionButton = scene.get_node("Species")
	var idx := -1
	for i in sel.item_count:
		if sel.get_item_text(i) == "pikachu":
			idx = i
	if idx < 0:
		print("scene fail: pikachu not in selector"); quit(1); return
	sel.select(idx)
	sel.item_selected.emit(idx)
	print("scene species ", scene.species, " playing ", scene.current)
	(scene.get_node("AttackButton") as Button).pressed.emit()
	print("scene playing ", scene.current)
	(scene.get_node("IdleButton") as Button).pressed.emit()
	print("scene playing ", scene.current)
	quit(0)
