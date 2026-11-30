extends Node
# Dialog text of Pallet Town in Portuguese: the placeholders are filled after translating.
func _ready() -> void:
	Settings.set_value("language", 1)
	Game.state.player_name = "ASH"
	Game.state.rival_name = "GARY"
	await get_tree().process_frame
	var cases := {
		"{PLAYER}!\nYou should take a quick rest.": "ASH!\nVocê devia descansar um pouco.",
		"My brother, {RIVAL}, is out at\nGrandpa's LAB.": "Meu irmão, GARY, está lá no\nLAB do vovô.",
		"{PLAYER}'s house": "Casa de ASH",
		"Heading out to Route 1, are you?": "Indo para a Rota 1, é?",
		"Hey! Wait!\nDon't go out!": "Ei! Espere!\nNão saia!",
		"Come on, I'll take you on!": "Vamos lá, eu encaro você!",
	}
	var fails := 0
	for en in cases:
		var got: String = Dialogue.fill_text(en)
		var ok: bool = got == cases[en]
		fails += 0 if ok else 1
		print("PAL ", "ok   " if ok else "FAIL ", got.replace("\n", " / "))
	var wins := {"Prof. Oak": "Professor Carvalho", "Mom": "Mamãe", "Old Man": "Velho", "Sign": "Placa"}
	for en in wins:
		var ok2: bool = tr(en) == wins[en]
		fails += 0 if ok2 else 1
		print("PAL ", "ok   " if ok2 else "FAIL ", en, " -> ", tr(en))
	# English keeps working
	Settings.set_value("language", 0)
	await get_tree().process_frame
	var en_ok: bool = Dialogue.fill_text("{PLAYER}!\nYou should take a quick rest.") == "ASH!\nYou should take a quick rest."
	fails += 0 if en_ok else 1
	print("PAL ", "ok   " if en_ok else "FAIL ", "English is untouched")
	var shots := OS.get_cmdline_user_args()
	if shots.size() > 0:
		Settings.set_value("language", 1)
		var box := PkDialogBox.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		box.offset_left = 120; box.offset_right = -120; box.offset_top = -190; box.offset_bottom = -30
		add_child(box)
		box.say("Mom", Array(Dialogue.fill_lines(["{PLAYER}!\nYou should take a quick rest.", "Oh, good! You and your\nPOKéMON are looking great.\nTake care now!"])))
		for i in 80:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(shots[0])
	print("PAL done failed=", fails)
	get_tree().quit(1 if fails > 0 else 0)
