extends Control




const W: = 560.0
const H: = 88.0
const TOP: = 18.0
const SHOW: = 4.5
const SLIDE: = 0.25

var _queue: Array = []
var _cur: Dictionary = {}
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false




func show_card(title: String, line: String, sub: String, accent: = Color("e11d48"), icon: = "book") -> void :
	_queue.append({"title": title, "line": line, "sub": sub, "accent": accent, "icon": icon})
	if _cur.is_empty():
		_next()


func is_showing() -> bool:
	return not _cur.is_empty()


func _next() -> void :
	if _queue.is_empty():
		_cur = {}
		visible = false
		return
	_cur = _queue.pop_front()
	_t = 0.0
	visible = true
	queue_redraw()


func _process(delta: float) -> void :
	if _cur.is_empty():
		return
	_t += delta
	if _t >= SHOW:
		_next()
	else:
		queue_redraw()


func _draw() -> void :
	if _cur.is_empty():
		return
	var slide: = clampf(_t / SLIDE, 0.0, 1.0)
	var out: = clampf((SHOW - _t) / SLIDE, 0.0, 1.0)
	var a: = minf(slide, out)
	var y: = TOP - (1.0 - minf(slide, out)) * (H + TOP)
	var r: = Rect2((size.x - W) * 0.5, y, W, H)
	var f: = UiKit.header_font()
	var accent: Color = _cur.accent
	draw_style_box(UiKit.pill(Color(0.07, 0.09, 0.16, 0.96 * a), Color(0.2, 0.25, 0.37, a), 12), r)
	draw_rect(Rect2(r.position, Vector2(5, H)), Color(accent, a))
	var ic: = Vector2(r.position.x + 40, r.position.y + H * 0.5)
	var ink: = Color(0.95, 0.96, 0.98, a)
	if String(_cur.get("icon", "book")) == "clock":

		draw_arc(ic, 19.0, 0.0, TAU, 40, ink, 2.0, true)
		draw_line(ic, ic + Vector2(0, -13), ink, 2.0, true)
		draw_line(ic, ic + Vector2(9, 4), ink, 2.0, true)
	else:

		for s in [-1.0, 1.0]:
			var pts: = PackedVector2Array([ic + Vector2(0, -16), ic + Vector2(s * 22, -12), 
				ic + Vector2(s * 22, 16), ic + Vector2(0, 20)])
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), ink, 2.0, true)
		draw_line(ic + Vector2(0, -16), ic + Vector2(0, 20), ink, 2.0, true)
	var x: = r.position.x + 82.0
	draw_string(f, Vector2(x, r.position.y + 28), String(_cur.title), HORIZONTAL_ALIGNMENT_LEFT, W - 100, 14, 
		Color(UiKit.AMBER, a))
	draw_string(f, Vector2(x, r.position.y + 54), String(_cur.line), HORIZONTAL_ALIGNMENT_LEFT, W - 100, 20, 
		Color(1, 1, 1, a))
	draw_string(f, Vector2(x, r.position.y + 76), String(_cur.sub), HORIZONTAL_ALIGNMENT_LEFT, W - 100, 14, 
		Color(0.66, 0.7, 0.78, a))
