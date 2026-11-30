class_name PkSearchField
extends Control




signal changed(text: String)
signal submitted(text: String)

const HEIGHT: = 28.0
const ICON_W: = 16.0

var _edit: LineEdit
var _clear: ClearButton
var _lens: Magnifier


class Magnifier extends Control:
	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(12, 12)

	func _draw() -> void :
		var c: = Vector2(4.5, 4.5)
		draw_arc(c, 3.6, 0.0, TAU, 16, UiKit.DIM, 1.4, true)
		draw_line(c + Vector2(2.6, 2.6), Vector2(10, 10), UiKit.DIM, 1.4, true)


class ClearButton extends Control:
	var field: PkSearchField

	func _init(f: PkSearchField) -> void :
		field = f
		custom_minimum_size = Vector2(16, 16)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		visible = false

	func _draw() -> void :
		var r: = Rect2(Vector2.ZERO, size)
		draw_style_box(UiKit.pill(UiKit.SLATE_700, Color.TRANSPARENT, 4), r)
		draw_string(UiKit.header_font(), Vector2(0, size.y * 0.5 + 3.5), TranslationServer.translate("X"), 
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, UiKit.SLATE_300)

	func _gui_input(e: InputEvent) -> void :
		if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed)\
		or (e is InputEventScreenTouch and e.pressed):
			field.clear()
			accept_event()


func _init() -> void :
	custom_minimum_size = Vector2(140, HEIGHT)
	_edit = LineEdit.new()
	_edit.placeholder_text = "Search monster..."
	_edit.add_theme_font_override("font", UiKit.header_font())
	_edit.add_theme_font_size_override("font_size", 14)
	_edit.add_theme_color_override("font_color", UiKit.SLATE_100)
	_edit.add_theme_color_override("font_placeholder_color", UiKit.SLATE_500)
	_edit.add_theme_color_override("caret_color", UiKit.SLATE_100)
	_edit.add_theme_color_override("selection_color", Color(UiKit.accent(), 0.35))
	var sb: = UiKit.pill(UiKit.SLATE_800, UiKit.SLATE_700, 8)
	sb.content_margin_left = 26
	sb.content_margin_right = 24
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	_edit.add_theme_stylebox_override("normal", sb)
	var focus: = sb.duplicate() as StyleBoxFlat
	focus.border_color = UiKit.accent_border()
	_edit.add_theme_stylebox_override("focus", focus)
	_edit.text_changed.connect(_on_text_changed)
	_edit.text_submitted.connect( func(t: String) -> void : submitted.emit(t))
	_edit.mouse_filter = Control.MOUSE_FILTER_STOP
	_edit.focus_mode = Control.FOCUS_CLICK
	add_child(_edit)
	_lens = Magnifier.new()
	add_child(_lens)
	_clear = ClearButton.new(self)
	add_child(_clear)
	resized.connect(_layout)
	UiKit.connect_version(_on_version)
	_ready_layout.call_deferred()


func _ready() -> void :
	_layout()


func _ready_layout() -> void :
	_layout()


func _on_version() -> void :
	var focus: = _edit.get_theme_stylebox("focus").duplicate() as StyleBoxFlat
	focus.border_color = UiKit.accent_border()
	_edit.add_theme_stylebox_override("focus", focus)
	queue_redraw()


func _layout() -> void :
	_edit.position = Vector2.ZERO
	_edit.size = size
	_lens.position = Vector2(8, roundf((size.y - 12) * 0.5))
	_lens.size = Vector2(12, 12)
	_clear.position = Vector2(size.x - 22, roundf((size.y - 16) * 0.5))
	_clear.size = Vector2(16, 16)


func text() -> String:
	return _edit.text



func set_text(v: String, notify: = false) -> void :
	_edit.text = v
	_clear.visible = v != ""
	if notify:
		changed.emit(v)


func clear() -> void :
	if _edit.text == "":
		return
	_edit.text = ""
	_clear.visible = false
	changed.emit("")
	_edit.grab_focus()


func focus_input() -> void :
	_edit.grab_focus()
	_edit.caret_column = _edit.text.length()


func release() -> void :
	_edit.release_focus()


func is_editing() -> bool:
	return _edit.has_focus()


func _on_text_changed(t: String) -> void :
	_clear.visible = t != ""
	changed.emit(t)
