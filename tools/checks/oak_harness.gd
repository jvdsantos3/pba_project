extends Node
# Plays the opening scene's text in the current language and prints what the dialog box shows.
func _ready() -> void:
	Settings.set_value("language", int(OS.get_environment("PBA_LANG") if OS.get_environment("PBA_LANG") != "" else "1"))
	await get_tree().process_frame
	var oak = load("res://scripts/front/oak_welcome.gd").new()
	add_child(oak)
	oak.modulate.a = 1.0
	var box: PkDialogBox = oak._box
	var shown: Array = []
	var texts: Array = []
	for line in oak.LINES_INTRO + oak.LINES_RIVAL + [oak.LINE_FINALE]:
		texts.append(line)
	texts.append(tr(oak.LINE_AFTER_NAME) % "RED")
	for t in texts:
		box._open("PROF. OAK", [t])
		await get_tree().process_frame
		shown.append("%s | %s" % [tr(box._label.text).replace("\n", " / "), tr("PROF. OAK")])
	var gender = load("res://scripts/ui/kit/pk_gender_pick.gd").new()
	add_child(gender)
	var entry = load("res://scripts/ui/kit/pk_name_entry.gd").new()
	add_child(entry)
	await get_tree().process_frame
	shown.append("GENDER | %s | %s | %s" % [tr(gender.title), tr("BOY"), tr("GIRL")])
	entry.title = "YOUR NAME?"
	shown.append("NAME | %s | %s %s %s" % [tr(entry.title), tr("DEL"), tr("SPACE"), tr("END")])
	for s in shown:
		print("OAK ", s)
	var path := OS.get_cmdline_user_args()
	if path.size() > 0:
		var mode: String = path[1] if path.size() > 1 else "line"
		if mode == "name":
			box.close()
			entry.position = Vector2(300, 150)
			entry.ask("YOUR NAME?", "RED")
		elif mode == "gender":
			box.close()
			gender.position = Vector2(300, 100)
			gender.ask("red")
		else:
			box._open("PROF. OAK", [texts[1]])
		for i in 90:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(path[0])
	get_tree().quit(0)
