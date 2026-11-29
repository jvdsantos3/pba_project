extends Control

signal closed
const Controls: = preload("res://scripts/controls.gd")
const Help: = preload("res://scripts/ui/controls_screen.gd")
const MODES: = ["menu", "battle", "overworld"]
const LABELS: = {"pk_alt": "Context action (IV/EV, Toss, Cry…)", 
	"pk_prev": "Previous page / Pokémon", "pk_next": "Next page / Pokémon"}
var active: = false
var _mode: = 0
var _armed_frame: = -1
var _win: PkWindow
var _rows: VBoxContainer
var _tabs: Array[Button] = []
var _binding_buttons: Array = []
var _actions: Array = []
var _selected_row: = 0
var _selected_device: = 0
var _capture_action: = ""
var _capture_device: = 0
var _capture_frame: = -1
var _status: Label
var _reset: Button
var _cancel: Button

var _clear: Button
var _hints: PkHintBar

static func binding_rows(mode: String) -> Array:
	var actions: = Controls.binding_actions(mode)
	var rows: Array = []
	for action in actions:
		var kb: = PackedStringArray()
		var pad: = PackedStringArray()
		for ev in Controls.binding_events(action, mode):
			if ev is InputEventKey or ev is InputEventMouseButton:
				kb.append(Controls.event_label(ev))
			elif ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
				var label: = Controls.event_label(ev)
				if ev is InputEventJoypadMotion and ev.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
					label += " " + ("←" if ev.axis_value < 0 else "→") if ev.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X] else " " + ("↑" if ev.axis_value < 0 else "↓")
				pad.append(label)
		rows.append({"action": action, "label": "Start menu (shared with Menu)" if action == "pk_pause" and mode == "overworld" else LABELS.get(action, Help.ACTION_LABELS.get(action, action)), 
			"keyboard": " / ".join(kb) if not kb.is_empty() else "—", 
			"pad": " / ".join(pad) if not pad.is_empty() else "—"})
	return rows

func _init() -> void :
	UiKit.setup_input()
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_win = PkWindow.new()
	_win.title = "KEY BINDINGS"
	_win.custom_minimum_size = Vector2(940, 0)
	center.add_child(_win)
	var body: = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	_win.add_child(body)
	var tabs: = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	body.add_child(tabs)
	for i in MODES.size():
		var button: = Button.new()
		button.text = MODES[i].to_upper()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_show_mode.bind(i))
		_tabs.append(button)
		tabs.add_child(button)
	body.add_child(_row("ACTION", "KEYBOARD / MOUSE", "CONTROLLER", true))
	var scroll: = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 350)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 2)
	scroll.add_child(_rows)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 14)
	_status.add_theme_color_override("font_color", UiKit.SLATE_500)
	body.add_child(_status)
	var actions: = HBoxContainer.new()
	body.add_child(actions)
	_reset = Button.new()
	_reset.text = "RESET TO DEFAULT"
	_reset.focus_mode = Control.FOCUS_NONE
	_reset.toggle_mode = true
	_reset.pressed.connect(_reset_defaults)
	actions.add_child(_reset)
	_cancel = Button.new()
	_cancel.text = "CANCEL"
	_cancel.focus_mode = Control.FOCUS_NONE
	_cancel.pressed.connect(_cancel_capture)
	actions.add_child(_cancel)
	_cancel.visible = false
	_clear = Button.new()
	_clear.text = "CLEAR"
	_clear.focus_mode = Control.FOCUS_NONE
	_clear.pressed.connect(_clear_current)
	actions.add_child(_clear)
	_clear.visible = false
	_hints = PkHintBar.new()
	_hints.set_hints([[["pk_prev", "pk_next"], "Mode"], [["pk_up", "pk_down"], "Choose"], [["pk_left", "pk_right"], "Device"], 
		["pk_ok", "Change"], ["pk_alt", "Clear Binding"], ["pk_back", "Back"]])
	body.add_child(_hints)

func _row(action: String, kb: String, pad: String, header: = false, action_id: = "") -> Control:
	var row: = HBoxContainer.new()
	row.custom_minimum_size.y = 28
	var buttons: Array = []
	for i in 3:
		var text: String = [action, kb, pad][i]
		if i > 0 and action_id != "":
			var button: = Button.new()
			button.text = text
			button.custom_minimum_size.x = [350, 180, 300][i]
			button.focus_mode = Control.FOCUS_NONE
			button.toggle_mode = true
			button.pressed.connect(_begin_capture.bind(action_id, i - 1))
			row.add_child(button)
			buttons.append(button)
		else:
			var label: = Label.new()
			label.text = text
			label.custom_minimum_size.x = [350, 180, 300][i]
			label.add_theme_font_size_override("font_size", 14 if header else 16)
			label.add_theme_color_override("font_color", UiKit.SLATE_500 if header else UiKit.INK)
			row.add_child(label)
	if not buttons.is_empty():
		_binding_buttons.append(buttons)
	return row

func _show_mode(mode: int) -> void :
	if _capture_action != "":
		return
	_mode = wrapi(mode, 0, MODES.size())
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == _mode)
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	_binding_buttons.clear()
	_actions.clear()
	for data in binding_rows(MODES[_mode]):
		_actions.append(data.action)
		_rows.add_child(_row(data.label, data.keyboard, data.pad, false, data.action))
	_reset.visible = true
	_status.text = "Choose a binding to change. Changes save automatically."
	_selected_row = clampi(_selected_row, 0, _actions.size())
	_refresh_selection()
	(_rows.get_parent() as ScrollContainer).scroll_vertical = 0

func open() -> void :
	visible = true
	active = true
	_armed_frame = Engine.get_process_frames()
	_show_mode(0)
	UiKit.sfx("menu_open")
	UiKit.pop_in(_win)

func _close() -> void :
	_cancel_capture()
	active = false
	UiKit.sfx("menu_close")
	await UiKit.pop_out(_win)
	visible = false
	closed.emit()

func _refresh_selection() -> void :
	for i in _binding_buttons.size():
		for device in 2:
			_binding_buttons[i][device].set_pressed_no_signal(i == _selected_row and device == _selected_device)
	_reset.set_pressed_no_signal(_selected_row == _actions.size())
	_scroll_selection.call_deferred()

func _scroll_selection() -> void :
	if _selected_row < _binding_buttons.size():
		(_rows.get_parent() as ScrollContainer).ensure_control_visible(_binding_buttons[_selected_row][_selected_device])

func _begin_capture(action: String, device: int) -> void :
	if _capture_action != "":
		return
	_selected_row = _actions.find(action)
	_selected_device = device
	_capture_action = action
	_capture_device = device
	_capture_frame = Engine.get_process_frames()
	_status.text = ("Press a key or mouse button" if device == 0 else "Press a controller button or move a stick") + " · Del clears this one · Back to cancel"
	_cancel.visible = true
	_clear.visible = true
	for buttons in _binding_buttons:
		for button in buttons:
			button.disabled = true
	_reset.disabled = true
	for tab in _tabs:
		tab.disabled = true
	_refresh_selection()

func _cancel_capture() -> void :
	_capture_action = ""
	_cancel.visible = false
	_clear.visible = false
	for buttons in _binding_buttons:
		for button in buttons:
			button.disabled = false
	_reset.disabled = false
	for tab in _tabs:
		tab.disabled = false
	_status.text = "Choose a binding to change. Changes save automatically."
	_armed_frame = Engine.get_process_frames()

func _readable_error(error: String) -> String:
	for action in Help.ACTION_LABELS:
		error = error.replace(action, String(Help.ACTION_LABELS.get(action, action)))
	return error



func _clear_selected() -> String:
	if _capture_action != "" or _selected_row >= _actions.size():
		return ""
	var error: = Controls.clear_binding(MODES[_mode], _actions[_selected_row], 
		"keyboard" if _selected_device == 0 else "pad")
	if error == "":
		_show_mode(_mode)
		_status.text = "Binding cleared."
	else:
		_status.text = _readable_error(error)
	return error



func _clear_current() -> String:
	if _capture_action == "":
		return ""
	var error: = Controls.clear_binding(MODES[_mode], _capture_action, 
		"keyboard" if _capture_device == 0 else "pad")
	if error == "":
		_cancel_capture()
		_show_mode(_mode)
		_status.text = "Binding cleared."
	else:
		_status.text = _readable_error(error)
	return error


func _reset_defaults() -> void :
	if _capture_action != "":
		return
	var error: = Controls.reset_bindings(MODES[_mode])
	_show_mode(_mode)
	_status.text = "%s bindings reset to default." % MODES[_mode].capitalize() if error == "" else error
	_armed_frame = Engine.get_process_frames()

func _input(event: InputEvent) -> void :
	if not active or not is_visible_in_tree() or _capture_action == "" or Engine.get_process_frames() == _capture_frame:
		return
	if event is InputEventMouseButton and event.pressed and _cancel.get_global_rect().has_point(event.position):
		_cancel_capture()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and _clear.get_global_rect().has_point(event.position):
		_clear_current()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pk_back"):
		_cancel_capture()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo\
	and event.physical_keycode in [KEY_DELETE, KEY_BACKSPACE]:


		var cleared: = _clear_current()
		if cleared == "":
			_cancel_capture()
			_show_mode(_mode)
			_status.text = "Binding cleared."
		else:
			_status.text = _readable_error(cleared)
		get_viewport().set_input_as_handled()
		return
	var pressed: bool = ((event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed)) if _capture_device == 0 else\
	((event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.75))
	if not pressed:
		return
	var error: = Controls.remap_binding(MODES[_mode], _capture_action, event)
	if error == "":
		_cancel_capture()
		_show_mode(_mode)
		_status.text = "Binding saved."
	else:
		_status.text = _readable_error(error) + " Choose another input or cancel."
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void :
	if not active or not is_visible_in_tree() or Engine.get_process_frames() == _armed_frame or _capture_action != "":
		return
	if event.is_action_pressed("pk_back"):
		_close()
	elif event.is_action_pressed("pk_prev"):
		_show_mode(_mode - 1)
	elif event.is_action_pressed("pk_next"):
		_show_mode(_mode + 1)
	elif event.is_action_pressed("pk_alt"):
		_clear_selected()
	elif event.is_action_pressed("pk_ok"):
		if _selected_row == _actions.size():
			_reset_defaults()
		else:
			_begin_capture(_actions[_selected_row], _selected_device)
	elif event.is_action_pressed("pk_up", true) or event.is_action_pressed("pk_down", true):
		var step: = -1 if event.is_action_pressed("pk_up", true) else 1
		_selected_row = wrapi(_selected_row + step, 0, _actions.size() + 1)
		_refresh_selection()
	elif event.is_action_pressed("pk_left") or event.is_action_pressed("pk_right"):
		_selected_device = 1 - _selected_device
		_refresh_selection()
	else:
		return
	get_viewport().set_input_as_handled()
