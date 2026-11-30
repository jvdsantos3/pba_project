extends Node
# Opens the options screen and prints where its window sits: it must stay inside the 1280x720 screen.
func _ready() -> void:
	var opts := OptionsScreen.new()
	add_child(opts)
	opts.open()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var r: Rect2 = opts._win.get_global_rect()
	print("OPTIONS rows=", opts._list.get_child_count(), " top=", r.position.y, " bottom=", r.end.y, " screen=", get_viewport().get_visible_rect().size.y)
	var shots := OS.get_cmdline_user_args()
	if shots.size() > 0:
		get_viewport().get_texture().get_image().save_png(shots[0])
	get_tree().quit(0)
