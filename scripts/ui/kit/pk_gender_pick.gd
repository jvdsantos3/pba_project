class_name PkGenderPick
extends PkWindow







signal done(gender: String)

const OPTIONS: = [
	{"id": "red", "label": "BOY", "portrait": "res://assets/ui/portraits/red.png"}, 
	{"id": "green", "label": "GIRL", "portrait": "res://assets/ui/portraits/green.png"}, 
]
const PORTRAIT_SIZE: = Vector2(165, 220)
const AUTO_SECS: = 0.6

var index: = 0
var _cards: Array[Control] = []
var _t: = 0.0
var _auto_t: = 0.0
var _armed_frame: = -1


func _init() -> void :
	super ()
	UiKit.setup_input()
	UiKit.connect_version(_on_version)
	title = "Are you a boy? Or are you a girl?"
	custom_minimum_size = Vector2(520, 0)
	set_process(true)
	var root: = VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)
	var row: = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 48)
	root.add_child(row)
	for o in OPTIONS:
		row.add_child(_card(o))
	var hints: = PkHintBar.new()
	hints.set_hints([[["pk_left", "pk_right"], "Choose"], ["pk_ok", "OK"]])
	root.add_child(hints)
	visible = false



func _card(o: Dictionary) -> Control:
	var col: = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var portrait: = TextureRect.new()
	portrait.texture = load(String(o["portrait"]))
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = PORTRAIT_SIZE
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(portrait)
	var l: = Label.new()
	l.text = String(o["label"])
	l.add_theme_font_override("font", UiKit.header_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	_cards.append(col)
	return col



func ask(default_gender: = "red") -> String:
	index = 0 if default_gender != "green" else 1
	_auto_t = 0.0
	_refresh()
	visible = true
	UiKit.pop_in(self)
	_armed_frame = Engine.get_process_frames()
	var g: String = await done
	return g


func _on_version() -> void :
	_refresh()
	queue_redraw()


func _refresh() -> void :
	for i in _cards.size():

		_cards[i].modulate = Color(1, 1, 1) if i == index else Color(0.8, 0.8, 0.85)
		var label: = _cards[i].get_child(1) as Label
		if label != null:
			label.add_theme_color_override("font_color", UiKit.accent_dark() if i == index else UiKit.INK)
	queue_redraw()


func _finish() -> void :
	visible = false
	UiKit.sfx("confirm")
	done.emit(String(OPTIONS[index]["id"]))


func _move(d: int) -> void :
	var i: = wrapi(index + d, 0, OPTIONS.size())
	if i == index:
		return
	index = i
	UiKit.sfx("cursor")
	_refresh()


func _process(delta: float) -> void :
	_t += delta
	if not visible:
		return
	queue_redraw()
	if Debug.auto_dialog:
		_auto_t += delta
		if _auto_t >= AUTO_SECS:
			_auto_t = 0.0
			_finish()


func _unhandled_input(e: InputEvent) -> void :
	if not visible or Engine.get_process_frames() == _armed_frame:
		return
	if e.is_action_pressed("pk_left") or e.is_action_pressed("pk_up"):
		_move(-1)
	elif e.is_action_pressed("pk_right") or e.is_action_pressed("pk_down"):
		_move(1)
	elif e.is_action_pressed("pk_ok") or e.is_action_pressed("pk_back"):
		_finish()
	else:
		return
	get_viewport().set_input_as_handled()


func _draw() -> void :
	super ()
	if _cards.is_empty():
		return
	var frame: = _cards[index].get_child(0) as Control
	var pos: = frame.global_position - global_position
	var box: = Rect2(pos, frame.size).grow(9)


	box.position.x -= box.size.y * tan(deg_to_rad(UiKit.SKEW_DEG)) * 0.5
	UiKit.skew_rect(self, box, UiKit.accent_light(), UiKit.accent_border())

	var c: = Vector2(pos.x - 18, pos.y + frame.size.y * 0.5 + sin(_t * TAU * 1.5) * 2.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -7), c + Vector2(7, 0), c + Vector2(-4, 7)]), 
		UiKit.accent())
