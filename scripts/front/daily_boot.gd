extends Control

var _notice: = true

func is_title() -> bool:
	return _notice

func _ready() -> void :
	add_to_group("front_end")
	Game.daily_build = true
	SaveGame.enabled = false
	SaveGame.path = "user://daily_save.json"
	var saved: = SaveGame.peek()
	Game.state = GameState.new()
	if not saved.is_empty():
		Game.state.from_dict(saved.state)
	UiKit.setup_input()
	if Analytics.needs_notice():
		var dialog: = PkDialogBox.new()
		dialog.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		dialog.offset_left = 40
		dialog.offset_right = -40
		dialog.offset_top = -220
		dialog.offset_bottom = -30
		add_child(dialog)
		await dialog.say("DAILY TOWER", ["Your battles are recorded to help balance Pokémon and moves.\nAnonymous play data is also collected; change this in OPTIONS.\nTap or press E to continue."])
		Analytics.notice_acknowledged()
		dialog.queue_free()
	_notice = false
	Analytics.app_opened( not bool(Game.flags.get("daily_profile", false)))
	SaveGame.enabled = true

	Transitions.go_to("res://scenes/interiors/vermilion_interiors.tscn", "vm_daily_in", true)
