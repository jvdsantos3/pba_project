extends Control


signal confirmed(rating: int)
signal closed

const ShareCard: = preload("res://scripts/ui/daily_share_card.gd")
const WORDS: = ["FRUSTRATING", "MEEH", "OK", "GREAT", "EPIC"]
const GOLD: = Color("f5b83d")

var rating: = 3
var stars: Array[Control] = []
var word: Label
var _stage: Control
var _design: = Vector2(600, 650)
var _data: Dictionary
var _phase: = "rating"
var _ready_for_input: = false
var _share_button: Button
var _done_button: Button
var _status: Label
var _png: = PackedByteArray()
var _sharing: = false
var _save_dialog: FileDialog


class Star extends Control:
	var filled: = false
	var hot: = false
	var tween: Tween

	func _draw() -> void :
		var c: = size * 0.5
		var r: = minf(size.x, size.y) * 0.5 - 4.0
		var points: = PackedVector2Array()
		for i in 10:
			var a: = - PI * 0.5 + i * PI / 5.0
			var radius: = r if i % 2 == 0 else r * 0.46
			points.append(c + Vector2(cos(a), sin(a)) * radius)
		draw_colored_polygon(points, GOLD if filled else UiKit.WHITE)
		var outline: = points.duplicate()
		outline.append(points[0])
		draw_polyline(outline, Color("d59022") if filled else UiKit.SLATE_300, 2.0, true)
		if hot:
			draw_circle(Vector2(c.x, size.y - 2), 2.5, UiKit.INK)

	func pop() -> void :
		if tween:
			tween.kill()
		pivot_offset = size * 0.5
		scale = Vector2.ONE * 0.88
		tween = create_tween()
		tween.tween_property(self, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func setup(day: String, level: int, difficulty: String, result: Dictionary, team: Array = []) -> void :
	_data = result.duplicate(true)
	_data.merge({"day": day, "level": level, "difficulty": difficulty, "team": team.duplicate()}, true)
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade: = ColorRect.new()
	shade.color = Color(UiKit.SLATE_950, 0.87)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	resized.connect(_layout)
	_build_rating()


func _new_stage(dimensions: Vector2) -> void :
	_design = dimensions
	_stage = Control.new()
	_stage.size = dimensions
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_layout()


func _layout() -> void :
	if _stage == null:
		return
	var factor: = minf((size.x - 32) / _design.x, (size.y - 24) / _design.y)
	factor = maxf(factor, 0.1)
	_stage.scale = Vector2.ONE * factor
	_stage.position = (size - _design * factor) * 0.5


func _build_rating() -> void :
	_new_stage(Vector2(600, 650))
	_label(_stage, "01  /  RATE THE BATTLE", 14, UiKit.small_font(), Rect2(20, 0, 560, 30), UiKit.SLATE_300)
	var panel: = Panel.new()
	panel.position = Vector2(20, 48)
	panel.size = Vector2(560, 548)
	panel.add_theme_stylebox_override("panel", UiKit.pill(ShareCard.PAPER, UiKit.SLATE_200, 20))
	_stage.add_child(panel)
	_fade_in(panel, 0.0, 0.35)
	var outcome: = String(_data.get("result", ""))
	var title: = "VICTORY" if outcome == "won" else "DEFEAT"
	if outcome == "unavailable":
		title = "UNAVAILABLE"
	var title_label: = _label(panel, title, 36 if outcome == "unavailable" else 42, UiKit.pixel_font(), Rect2(20, 36, 520, 60), ShareCard.RED)
	_fade_in(title_label, 0.1)
	var meta: = _label(panel, "%s · LV %d · %s" % [_data.day, _data.level, String(_data.difficulty).to_upper()], 14, UiKit.small_font(), Rect2(20, 107, 520, 24), UiKit.SLATE_500)
	_fade_in(meta, 0.18)
	_rule(panel, 150)
	var time_label: = _label(panel, BattleTower.format_time(float(_data.get("time_ms", 0))), 56, UiKit.header_font(), Rect2(20, 163, 520, 76), UiKit.INK)
	_fade_in(time_label, 0.24)
	_rule(panel, 257)
	var ask: = _label(panel, "HOW WAS THAT FIGHT?", 17, UiKit.header_font(), Rect2(20, 276, 520, 28), UiKit.INK)
	_fade_in(ask, 0.42)
	for i in 5:
		var star: = Star.new()
		star.name = "Star%d" % (i + 1)
		star.position = Vector2(82 + i * 82, 320)
		star.size = Vector2(68, 68)
		star.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		star.gui_input.connect(_on_star_input.bind(i + 1))
		panel.add_child(star)
		stars.append(star)
		_fade_in(star, 0.48 + i * 0.08, 0.22)
	word = _label(panel, "", 22, UiKit.header_font(), Rect2(20, 398, 520, 30), UiKit.INK)
	_fade_in(word, 0.84)
	var confirm: = _button(panel, "CONTINUE  →", Rect2(40, 446, 480, 54), _commit, true)
	confirm.name = "Confirm"
	confirm.disabled = true
	_fade_in(confirm, 0.9)
	_label(panel, "Your feedback helps improve battles", 13, UiKit.small_font(), Rect2(20, 510, 520, 24), UiKit.SLATE_500)
	_label(_stage, "← → SELECT    %s CONTINUE    ·    tap a star to pick" % Controls.key_label("pk_ok"), 12, UiKit.small_font(), Rect2(0, 614, 600, 24), UiKit.SLATE_300)
	_refresh()
	var intro: = create_tween()
	intro.tween_interval(1.12)
	intro.tween_callback( func():
		_ready_for_input = true
		confirm.disabled = false
		confirm.grab_focus())


func _fade_in(node: Control, delay: float, duration: = 0.28) -> void :
	var destination: = node.position
	node.position.y += 12
	node.modulate.a = 0.0
	var tween: = create_tween().set_parallel(true)
	tween.tween_property(node, "modulate:a", 1.0, duration).set_delay(delay)
	tween.tween_property(node, "position", destination, duration).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _step(delta: int) -> void :
	_set_rating(clampi(rating + delta, 1, 5))


func _set_rating(value: int) -> void :
	if not _ready_for_input or _phase != "rating":
		return
	var previous: = rating
	rating = clampi(value, 1, 5)
	_refresh()
	if previous != rating:
		stars[rating - 1].pop()


func _refresh() -> void :
	for i in stars.size():
		stars[i].filled = i < rating
		stars[i].hot = i == rating - 1
		stars[i].queue_redraw()
	word.text = WORDS[rating - 1]


func _on_star_input(event: InputEvent, value: int) -> void :
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_set_rating(value)
		accept_event()


func _commit() -> void :
	if not _ready_for_input or _phase != "rating":
		return
	_phase = "transition"
	_ready_for_input = false
	confirmed.emit(rating)
	var tween: = create_tween()
	tween.tween_property(_stage, "modulate:a", 0.0, 0.18)
	await tween.finished
	_stage.queue_free()
	_build_share()


func _build_share() -> void :
	_phase = "share"
	_new_stage(Vector2(560, 800))
	_label(_stage, "02  /  SHARE YOUR CHALLENGE", 14, UiKit.small_font(), Rect2(0, 0, 560, 28), UiKit.SLATE_300)
	var card: = ShareCard.new()
	_stage.add_child(card)
	card.build(_data)
	card.position = Vector2(40, 44)
	card.scale = Vector2.ONE * (480.0 / ShareCard.W)
	_share_button = _button(_stage, "PREPARING…", Rect2(40, 665, 310, 58), _share, true)
	_share_button.name = "Share"
	_share_button.disabled = true
	_done_button = _button(_stage, "DONE", Rect2(366, 665, 154, 58), _close, false)
	_done_button.name = "Done"
	_status = _label(_stage, "", 13, UiKit.small_font(), Rect2(20, 740, 520, 48), UiKit.SLATE_300)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fade_in(_stage, 0.0, 0.3)
	_done_button.grab_focus()
	_prepare_share()


func _prepare_share() -> void :

	if DisplayServer.get_name() == "headless":
		_status.text = "Sharing requires a display."
		return
	var image: Image = await ShareCard.capture(self, _data)
	if image == null:
		return
	_png = image.save_png_to_buffer()
	if _png.is_empty():
		_status.text = "Could not prepare the image. You can still continue."
		return
	if OS.has_feature("web"):
		ShareCard.prepare_web(_png)
	_share_button.text = "SHARE" if OS.has_feature("web") else "SAVE IMAGE"
	_share_button.disabled = false
	_share_button.grab_focus()


func _share() -> void :
	if _png.is_empty() or _sharing or is_instance_valid(_save_dialog):
		return
	if OS.has_feature("web"):

		ShareCard.share_web()
		_sharing = true
		_share_button.disabled = true
		_done_button.disabled = true
		_status.text = "Opening share options…"
	else:
		_save_dialog = FileDialog.new()
		_save_dialog.use_native_dialog = true
		_save_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		_save_dialog.filters = PackedStringArray(["*.png ; PNG image"])
		_save_dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
		_save_dialog.current_file = "daily-challenge-%s.png" % String(_data.day)
		_save_dialog.file_selected.connect( func(path: String):
			var file: = FileAccess.open(path, FileAccess.WRITE)
			if file:
				file.store_buffer(_png)
				_status.text = "Image saved."
			else:
				_status.text = "Could not save the image. Please try again."
			_save_dialog.queue_free())
		_save_dialog.canceled.connect( func(): _save_dialog.queue_free())
		add_child(_save_dialog)
		_save_dialog.popup_centered_ratio()


func _process(_delta: float) -> void :
	if not _sharing:
		return
	var status: = ShareCard.web_status()
	if status == "sharing":
		return
	_sharing = false
	_share_button.disabled = false
	_done_button.disabled = false
	match status:
		"shared": _status.text = "Shared!"
		"downloaded": _status.text = "Image downloaded — share it from your photos or files."
		"cancelled": _status.text = ""
		_: _status.text = "Sharing is unavailable. Tap SHARE to download the image."
	if status == "error":

		_share_button.pressed.disconnect(_share)
		_share_button.pressed.connect(_download)
	_share_button.grab_focus()


func _download() -> void :
	JavaScriptBridge.download_buffer(_png, "daily-challenge.png", "image/png")
	_status.text = "Image downloaded — share it from your photos or files."


func _close() -> void :
	if _phase != "share" or _sharing:
		return
	_phase = "closed"
	closed.emit()


func _input(event: InputEvent) -> void :
	if _phase == "rating":
		if event.is_action_pressed("pk_left") or event.is_action_pressed("move_left"):
			_step(-1)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("pk_right") or event.is_action_pressed("move_right"):
			_step(1)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("pk_ok"):
			_commit()
			get_viewport().set_input_as_handled()
	elif _phase == "share" and event.is_action_pressed("pk_ok"):
		var focused: = get_viewport().gui_get_focus_owner()
		if focused is Button and not focused.disabled:
			focused.pressed.emit()
		get_viewport().set_input_as_handled()


func _rule(parent: Node, y: float) -> void :
	var line: = ColorRect.new()
	line.position = Vector2(40, y)
	line.size = Vector2(480, 1)
	line.color = UiKit.SLATE_200
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


func _label(parent: Node, text: String, font_size: int, font: Font, rect: Rect2, color: Color) -> Label:
	var label: = Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(parent: Node, text: String, rect: Rect2, action: Callable, primary: bool) -> Button:
	var button: = Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 20)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var color: Color = ShareCard.RED if primary else UiKit.SLATE_800
		if state == "hover":
			color = Color("b91c1c") if primary else UiKit.SLATE_700
		elif state == "pressed":
			color = Color("991b1b") if primary else UiKit.SLATE_900
		elif state == "disabled":
			color = UiKit.SLATE_500
		button.add_theme_stylebox_override(state, UiKit.pill(color, Color.TRANSPARENT, 12))
	button.add_theme_color_override("font_color", UiKit.WHITE)
	button.add_theme_color_override("font_hover_color", UiKit.WHITE)
	button.add_theme_color_override("font_pressed_color", UiKit.WHITE)
	button.add_theme_color_override("font_focus_color", UiKit.WHITE)
	var focus: = UiKit.pill(Color.TRANSPARENT, GOLD, 12)
	focus.set_border_width_all(3)
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
