extends Node
# Deleting a saved game, end to end on the real title screen:
#  - the Z key on a filled slot asks for confirmation; answering NO keeps the file;
#  - answering YES removes only that slot's file and the menu shows the slot as empty;
#  - the Z key on an empty slot does nothing.
# Uses copies of the dev save in user://harness/, never the real slots. Prints "DEL ..." lines.
var fe: Node
var failed := 0


func _ok(cond: bool, what: String) -> void:
	print("DEL ", "ok   " if cond else "FAIL ", what)
	if not cond:
		failed += 1


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _ready() -> void:
	Settings.set_value("language", 1)
	Settings.set_value("text_speed", 3)                       # instant text so the choices appear at once
	# hermetic: the saves of this test live in user://harness/, never in the real slots
	var real := "user://save.json"
	if not FileAccess.file_exists(real):
		print("DEL skip: needs a dev save to copy")
		get_tree().quit(0)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://harness"))
	SaveGame._platform_done = true
	SaveGame.legacy_path = ""
	SaveGame.path = "user://harness/save.json"
	for i in 3:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(real), ProjectSettings.globalize_path(SaveGame.slot_path(i)))
	var src := SaveGame.slot_path(0)
	var dst := SaveGame.slot_path(2)
	var before0 := FileAccess.get_file_as_bytes(src)
	var before1 := FileAccess.get_file_as_bytes(SaveGame.slot_path(1))
	# keep this node alive when the scene changes: move it to the root
	reparent.call_deferred(get_tree().root)
	await get_tree().process_frame
	get_tree().current_scene = null                              # so the scene change does not free this node
	get_tree().change_scene_to_file("res://scenes/front/boot.tscn")
	await _wait(5)
	fe = get_tree().current_scene
	while int(fe.state) != 1:                                  # splash, then the title
		await _wait(5)
	fe._open_menu()
	await _wait(10)
	var menu = fe._menu
	# Z on the empty-looking? slot 2 is filled now; select it and press the delete key
	menu.slots.index = 2
	var ev := InputEventAction.new()
	ev.action = "pk_stats"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(30)
	_ok(int(fe.state) == 3, "the delete key opens the confirmation (state BUSY)")
	var shots := OS.get_cmdline_user_args()
	if shots.size() > 0:
		get_viewport().get_texture().get_image().save_png(shots[0])
	# answer NO (first choice): the file stays
	fe._dialog._choice.index = 0
	fe._dialog._choice.confirm()
	await _wait(40)
	_ok(FileAccess.file_exists(dst), "answering NO keeps the save")
	_ok(int(fe.state) == 2, "back on the save menu after NO")
	# again, and answer YES
	menu.slots.index = 2
	Input.parse_input_event(ev)
	await _wait(30)
	fe._dialog._choice.index = 1
	fe._dialog._choice.confirm()
	await _wait(30)
	if fe._dialog.visible:                                      # the "deleted" message
		fe._dialog.advance()
	await _wait(40)
	_ok(not FileAccess.file_exists(dst), "answering YES deletes the slot's file")
	_ok(FileAccess.get_file_as_bytes(src) == before0 and FileAccess.get_file_as_bytes(SaveGame.slot_path(1)) == before1, "the other slots are untouched")
	_ok(SaveGame.peek_slot(2).is_empty(), "the slot reads as empty afterwards")
	# Z on an empty slot does nothing
	menu.slots.index = 2
	Input.parse_input_event(ev)
	await _wait(20)
	_ok(int(fe.state) == 2, "the delete key on an empty slot does nothing")
	for i in 3:                                                 # clean up the test folder
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.slot_path(i)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://harness"))
	print("DEL done failed=", failed)
	get_tree().quit(1 if failed > 0 else 0)
