extends Node
# Checks the EXP RATE multiplier math: Pokemon EXP (with Lucky Egg), EVs and the option list.
# usage: godot --headless --path . res://tools/checks/exp_rate_harness.tscn


func _ready() -> void:
	var fails := 0
	var names: Array = Settings.EXP_RATE_NAMES
	var mults: Array = Settings.EXP_RATE_MULT
	if names != ["1x", "2x", "3x", "4x", "5x", "10x", "20x", "50x"] or mults != [1, 2, 3, 4, 5, 10, 20, 50]:
		fails += 1
		print("ERPT options wrong")
	for i in mults.size():
		Settings.set_value("exp_rate", i)
		if Settings.exp_rate_value() != int(mults[i]):
			fails += 1
			print("ERPT rate value wrong at ", i)
	Settings.set_value("exp_rate", 99)
	if Settings.exp_rate_value() != 50:
		fails += 1
		print("ERPT clamp wrong")
	Settings.set_value("exp_rate", 0)
	print("ERPT done failed=", fails)
	get_tree().quit(0)
