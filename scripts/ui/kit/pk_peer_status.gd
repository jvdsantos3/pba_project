class_name PkPeerStatus
extends Control



const HEIGHT: = 34.0

var peer: = "your friend"
var status: = ""

var state: = "wait"

var _t: = 0.0


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, HEIGHT)
	UiKit.connect_version(queue_redraw)


func set_peer(who: String, what: String, st: = "wait") -> void :
	peer = who
	status = what
	state = st
	_resize()
	queue_redraw()


func _dot_color() -> Color:
	match state:
		"ok": return UiKit.GREEN
		"left": return UiKit.RED
		_: return UiKit.AMBER


func _resize() -> void :
	var f: = UiKit.header_font()
	var sf: = UiKit.body_font()
	var w: = 10.0 + 7.0 + 7.0 + f.get_string_size(peer, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	if status != "":
		w += 4.0 + sf.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	custom_minimum_size = Vector2(ceilf(w + 10.0), HEIGHT)
	size = custom_minimum_size


func _process(delta: float) -> void :
	if state == "wait":
		_t += delta
		queue_redraw()


func _draw() -> void :
	var sb: = UiKit.pill(Color.WHITE, UiKit.SLATE_200, 999)
	sb.set_border_width_all(1)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	var c: = Vector2(14, size.y * 0.5)
	var col: = _dot_color()
	draw_circle(c, 3.5, col)
	if state == "wait":
		var p: = fposmod(_t, 1.4) / 1.4
		draw_arc(c, 3.5 + 6.0 * p, 0.0, TAU, 20, Color(col, 0.6 * (1.0 - p)), 1.5, true)
	var x: = 24.0
	var base: = size.y * 0.5 + 4.0
	draw_string(UiKit.header_font(), Vector2(x, base), peer, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 
		UiKit.SLATE_900)
	x += UiKit.header_font().get_string_size(peer, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 4.0
	if status != "":
		draw_string(UiKit.body_font(), Vector2(x, base), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 
			UiKit.SLATE_500)
