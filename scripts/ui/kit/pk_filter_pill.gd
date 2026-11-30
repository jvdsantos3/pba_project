class_name PkFilterPill
extends Control





signal pressed

const HEIGHT: = 24.0
const PAD: = 11.0


var fs: = 12:
	set(v):
		fs = v
		_resize()
		queue_redraw()

var text: = "":
	set(v):
		text = v
		_resize()
		queue_redraw()


var active: = false:
	set(v):
		active = v
		queue_redraw()

var color: = Color.TRANSPARENT:
	set(v):
		color = v
		queue_redraw()


var muted: = false:
	set(v):
		muted = v
		queue_redraw()

var enabled: = true:
	set(v):
		enabled = v
		mouse_default_cursor_shape = Control.CURSOR_ARROW if not v else Control.CURSOR_POINTING_HAND
		queue_redraw()

var _hover: = false


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UiKit.connect_version(queue_redraw)
	mouse_entered.connect( func() -> void : _hover = true;queue_redraw())
	mouse_exited.connect( func() -> void : _hover = false;queue_redraw())
	_resize()


func _resize() -> void :
	var tw: = UiKit.header_font().get_string_size(TranslationServer.translate(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	custom_minimum_size = Vector2(tw + PAD * 2.0 + UiKit.skew_dx(HEIGHT), HEIGHT)


func _draw() -> void :
	var r: = Rect2(Vector2.ZERO, Vector2(size.x, HEIGHT))
	var fill: Color
	var border: Color
	var ink: Color
	if not enabled:
		fill = UiKit.SLATE_800
		border = UiKit.SLATE_700
		ink = UiKit.SLATE_500
	elif active:
		fill = color if color.a > 0.0 else UiKit.accent()
		border = UiKit.accent_border() if color.a <= 0.0 else fill.lightened(0.25)
		ink = UiKit.WHITE
	else:
		fill = UiKit.SLATE_700 if _hover else UiKit.SLATE_800
		border = UiKit.SLATE_700
		ink = UiKit.SLATE_500 if muted else UiKit.SLATE_300
	UiKit.skew_rect(self, r, fill, border)
	draw_string(UiKit.header_font(), Vector2(0, HEIGHT * 0.5 + 4.5), TranslationServer.translate(text), 
		HORIZONTAL_ALIGNMENT_CENTER, size.x - UiKit.skew_dx(HEIGHT) * 0.5, fs, ink)


func _gui_input(e: InputEvent) -> void :
	if not enabled:
		return
	var hit: = false
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		hit = true
	elif e is InputEventScreenTouch and e.pressed:
		hit = true
	if hit:
		pressed.emit()
		accept_event()
