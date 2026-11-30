class_name PkTabStrip
extends Control




signal pressed(index: int)
signal stepped(dir: int)

const UI: = preload("res://scripts/ui/ui_draw.gd")
const Controls: = preload("res://scripts/controls.gd")
const H: = 34.0
const GAP: = 6.0
const PAD: = 10.0
const FS: = 14
const ARROW_W: = 58.0

var tabs: Array = []
var active: = 0
var _rects: Array[Rect2] = []
var _hover: = -1
var _arrow_l: = Rect2()
var _arrow_r: = Rect2()


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	UiKit.setup_input()
	UiKit.connect_version(queue_redraw)
	mouse_exited.connect( func() -> void : _hover = -1;queue_redraw())
	resized.connect(_on_resized)


func _on_resized() -> void :
	_layout()
	queue_redraw()


func set_tabs(list: Array, active_index: int) -> void :
	tabs = list.duplicate(true)
	active = active_index
	_layout()
	queue_redraw()


func tab_rects() -> Array[Rect2]:
	return _rects


func _layout() -> void :
	_rects.clear()
	var f: = UiKit.header_font()
	var widths: Array[float] = []
	var total: = 0.0
	var y: = (size.y - H) * 0.5
	for t in tabs:
		var label0: = String(t.get("label", ""))
		var text0: = "%s (%d)" % [label0, int(t.get("count", 0))]
		var tw0: = f.get_string_size(TranslationServer.translate(text0), HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
		var w0: = tw0 + PAD * 2.0 + UiKit.skew_dx(H) + (20.0 if t.has("icon") else 0.0)
		widths.append(w0)
		total += w0 + GAP
	var x: = maxf(ARROW_W + 8.0, (size.x - (total - GAP)) * 0.5)
	for _t in tabs:
		var w: = widths[_rects.size()]
		_rects.append(Rect2(x, y, w, H))
		x += w + GAP
	_arrow_l = Rect2(0, y, ARROW_W, H)
	_arrow_r = Rect2(size.x - ARROW_W, y, ARROW_W, H)


func _draw() -> void :
	if _rects.is_empty():
		_layout()
	var f: = UiKit.header_font()


	for pair in [[_arrow_l, -1, "pk_left"], [_arrow_r, 1, "pk_right"]]:
		var r: Rect2 = pair[0]
		var dir: = int(pair[1])
		UiKit.skew_rect(self, r, UiKit.SLATE_800, UiKit.SLATE_700)
		var cy: = r.get_center().y
		var key: = Controls.key_label(StringName(pair[2]))
		if key != "":
			draw_string(f, Vector2(0, cy + 5), TranslationServer.translate(key), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, 
				UiKit.AMBER)
		else:
			var tx: = r.get_center().x - dir * 4.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(tx, cy - 6), Vector2(tx + dir * 11.0, cy), Vector2(tx, cy + 6)]), UiKit.AMBER)
	for i in tabs.size():
		var r: = _rects[i]
		var on: = i == active
		var fill: = UiKit.accent() if on else (UiKit.SLATE_700 if i == _hover else UiKit.SLATE_800)
		var rim: = UiKit.accent_border() if on else UiKit.SLATE_700
		UiKit.skew_rect(self, r, fill, rim)
		var x: = r.position.x + PAD + (18.0 if tabs[i].has("icon") else 0.0)
		if tabs[i].has("icon"):

			UI.item_icon(self, String(tabs[i]["icon"]), Rect2(r.position.x + PAD - 2, 
				r.get_center().y - 8, 16, 16), not on)
		var text: = String(tabs[i].get("label", ""))
		var tw: = f.get_string_size(TranslationServer.translate(text), HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
		draw_string(f, Vector2(x, r.get_center().y + 4.5), TranslationServer.translate(text), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, FS, UiKit.WHITE if on else UiKit.SLATE_300)
		draw_string(f, Vector2(x + tw + 5.0, r.get_center().y + 4.5), 
			TranslationServer.translate("(%d)") % int(tabs[i].get("count", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 
			Color(UiKit.WHITE, 0.7) if on else UiKit.SLATE_500)


func _gui_input(e: InputEvent) -> void :
	if e is InputEventMouseMotion:
		var h: = -1
		for i in _rects.size():
			if _rects[i].has_point(e.position):
				h = i
				break
		if h != _hover:
			_hover = h
			queue_redraw()
		return
	if e is InputEventMouseButton and e.pressed:
		var p: Vector2 = e.position
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			stepped.emit(-1)
			accept_event()
			return
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			stepped.emit(1)
			accept_event()
			return
		if e.button_index != MOUSE_BUTTON_LEFT:
			return
		if _arrow_l.has_point(p):
			stepped.emit(-1)
		elif _arrow_r.has_point(p):
			stepped.emit(1)
		else:
			for i in _rects.size():
				if _rects[i].has_point(p):
					pressed.emit(i)
					break
		accept_event()
	elif e is InputEventScreenTouch and e.pressed:
		var p2: Vector2 = e.position
		if _arrow_l.has_point(p2):
			stepped.emit(-1)
		elif _arrow_r.has_point(p2):
			stepped.emit(1)
		else:
			for i in _rects.size():
				if _rects[i].has_point(p2):
					pressed.emit(i)
					break
		accept_event()
