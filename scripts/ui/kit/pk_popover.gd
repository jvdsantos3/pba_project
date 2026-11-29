class_name PkPopover
extends Control





signal chosen(id: String)
signal cancelled
signal moved(index: int)

const W: = 280.0
const PAD: = 16.0
const BAR: = 8.0
const ROW_H: = 44.0
const ROW_GAP: = 8.0

const HEADER_GAP: = 12.0

const HEADER_EXTRA: = 6.0

const NOTE_H: = 46.0

var index: = 0

var panel_w: = W

var active: = true

var _header: = ""
var _actions: Array = []
var _buttons: Array[Button] = []
var _key_labels: Array[Label] = []
var _header_label: Label
var _header_gap: Control
var _note: Label
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _box: VBoxContainer
var _armed_frame: = -1


func _init() -> void :
	theme = UiKit.theme()
	UiKit.setup_input()
	UiKit.connect_version(_on_version)
	add_to_group("pk_list")
	custom_minimum_size = Vector2(panel_w, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var margin: = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", PAD)
	margin.add_theme_constant_override("margin_right", PAD)
	margin.add_theme_constant_override("margin_top", int(BAR + HEADER_GAP))
	margin.add_theme_constant_override("margin_bottom", PAD)
	add_child(margin)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", int(ROW_GAP))
	margin.add_child(_box)
	_header_label = Label.new()
	_header_label.add_theme_font_override("font", UiKit.pixel_font())
	_header_label.add_theme_font_size_override("font_size", UiKit.SIZE_PIXEL)
	_header_label.add_theme_color_override("font_color", UiKit.INK)
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_label.visible = false
	_box.add_child(_header_label)
	_header_gap = Control.new()
	_header_gap.custom_minimum_size = Vector2(0, 4 + int(HEADER_EXTRA))
	_header_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_gap.visible = false
	_box.add_child(_header_gap)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", int(ROW_GAP))
	_scroll.add_child(_rows)

	_note = Label.new()
	_note.add_theme_font_override("font", UiKit.header_font())
	_note.add_theme_font_size_override("font_size", 14)
	_note.add_theme_color_override("font_color", Color("b91c1c"))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nsb: = UiKit.pill(Color("fef2f2"), Color("fecaca"), 8)
	nsb.set_border_width_all(1)
	nsb.border_width_left = 4
	nsb.content_margin_left = 8
	nsb.content_margin_right = 8
	nsb.content_margin_top = 6
	nsb.content_margin_bottom = 6
	_note.add_theme_stylebox_override("normal", nsb)
	_note.visible = false
	_box.add_child(_note)


func set_header(s: String) -> void :
	_header = s
	_header_label.text = s
	_header_label.visible = s != ""
	_header_gap.visible = s != ""


func set_actions(list: Array) -> void :


	var keep: = ""
	if index >= 0 and index < _actions.size():
		keep = String(_actions[index].get("id", ""))
	_actions = list.duplicate(true)
	for b in _buttons:
		_rows.remove_child(b)
		b.queue_free()
	_buttons.clear()
	_key_labels.clear()
	for a in _actions:
		var b: = Button.new()
		b.text = String(a.get("label", a.get("id", "")))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, ROW_H)
		b.add_theme_font_override("font", UiKit.header_font())
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(_choose.bind(String(a.get("id", ""))))


		var kl: = Label.new()
		var key: = String(a.get("key", ""))
		kl.text = "[" + key + "]" if key != "" else ""
		kl.add_theme_font_override("font", UiKit.small_font())
		kl.add_theme_font_size_override("font_size", 14)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kl.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		kl.offset_left = -72
		kl.offset_right = -16
		b.add_child(kl)
		_rows.add_child(b)
		_buttons.append(b)
		_key_labels.append(kl)
	index = 0
	if keep != "":
		for i in _actions.size():
			if String(_actions[i].get("id", "")) == keep:
				index = i
				break
	_box.move_child(_note, _box.get_child_count() - 1)
	_resize()
	_refresh()
	_armed_frame = Engine.get_process_frames()



func _resize() -> void :
	var h: = BAR + HEADER_GAP
	if _header != "":
		h += 24.0 + HEADER_GAP + HEADER_EXTRA
	var visible_rows: = mini(_actions.size(), 6)
	var rows_h: = visible_rows * ROW_H + maxi(visible_rows - 1, 0) * ROW_GAP
	_scroll.custom_minimum_size.y = rows_h
	h += rows_h
	h += PAD
	if _note.visible:
		h += ROW_GAP + NOTE_H
	custom_minimum_size = Vector2(panel_w, h)



func set_note(text: String) -> void :
	_note.text = text
	_note.visible = text != ""
	_resize()


func note_text() -> String:
	return _note.text


func action_count() -> int:
	return _actions.size()


func action_ids() -> Array:
	return _actions.map( func(a: Dictionary) -> String: return String(a.get("id", "")))


func move(d: int) -> void :
	if _buttons.is_empty():
		return
	var i: = wrapi(index + d, 0, _buttons.size())
	if i == index:
		return
	index = i
	UiKit.sfx("cursor")
	moved.emit(index)
	_refresh()



func confirm() -> void :
	if _actions.is_empty():
		return
	_choose(String(_actions[index].get("id", "")))


func back() -> void :
	UiKit.sfx("cancel")
	cancelled.emit()


func _choose(id: String) -> void :
	UiKit.sfx("confirm")
	chosen.emit(id)


func _on_version() -> void :
	_refresh()



func _refresh() -> void :
	for i in _buttons.size():
		var b: = _buttons[i]
		var on: = i == index
		var bg: = UiKit.accent() if on else UiKit.PAPER
		var border: = UiKit.accent_border() if on else UiKit.SLATE_300
		var box: = UiKit.pill(bg, border, 10)

		box.content_margin_left = 16
		box.content_margin_right = 16
		for st in ["normal", "hover", "focus", "pressed"]:
			b.add_theme_stylebox_override(st, box)
		var fg: = UiKit.WHITE if on else UiKit.INK
		for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			b.add_theme_color_override(st, fg)
		if i < _key_labels.size():
			_key_labels[i].add_theme_color_override("font_color", UiKit.WHITE if on else UiKit.DIM)
	if index >= 0 and index < _buttons.size():
		_ensure_selected_visible.call_deferred()
	queue_redraw()


func _ensure_selected_visible() -> void :
	if index >= 0 and index < _buttons.size():
		_scroll.ensure_control_visible(_buttons[index])


func _unhandled_input(e: InputEvent) -> void :
	if not active or not is_visible_in_tree() or Engine.get_process_frames() == _armed_frame:
		return
	if e.is_action_pressed("pk_up", true):
		move(-1)
	elif e.is_action_pressed("pk_down", true):
		move(1)
	elif e.is_action_pressed("pk_ok"):
		confirm()
	elif e.is_action_pressed("pk_back"):
		back()
	else:
		return
	get_viewport().set_input_as_handled()


func _draw() -> void :
	var card: = UiKit.pill(UiKit.PAPER, UiKit.RIM, 16)
	card.set_corner_radius_all(16)
	draw_style_box(card, Rect2(Vector2.ZERO, size))

	draw_style_box(UiKit.pill(UiKit.accent(), Color.TRANSPARENT, 4), 
		Rect2(Vector2(2, 2), Vector2(size.x - 4, BAR)))
	if _header != "":
		var line: = Vector2(0, _box.position.y + _header_label.get_rect().end.y + HEADER_GAP * 0.5
			+ HEADER_EXTRA)
		draw_line(Vector2(PAD, line.y), Vector2(size.x - PAD, line.y), UiKit.SLATE_200, 1.0)
