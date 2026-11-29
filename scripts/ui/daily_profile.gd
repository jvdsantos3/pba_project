extends Control





signal done(profile_name: String, gender: String)

const MAX_NAME: = 12

var _name: LineEdit
var _gender: = "male"
var _male: Button
var _female: Button
var _start: Button


func _init() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: = ColorRect.new()
	shade.color = Color(UiKit.SLATE_950, 0.94)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center: = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frame: = Panel.new()
	frame.custom_minimum_size = Vector2(560, 340)
	frame.add_theme_stylebox_override("panel", UiKit.pill(UiKit.SLATE_100, UiKit.SLATE_700, 16))
	center.add_child(frame)
	_label(frame, "WELCOME TO THE", 11, UiKit.small_font(), Vector2(32, 28), UiKit.SLATE_500)
	_label(frame, "DAILY TOWER", 30, UiKit.pixel_font(), Vector2(32, 46), UiKit.INK)
	_label(frame, "One seeded challenge a day, for everyone.", 13, UiKit.body_font(), Vector2(32, 92), UiKit.SLATE_500)
	_label(frame, "TRAINER NAME", 11, UiKit.small_font(), Vector2(32, 132), UiKit.SLATE_500)
	_name = LineEdit.new()
	_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_color_override("font_color", Color.BLACK)
	_name.add_theme_color_override("caret_color", Color.BLACK)
	_name.max_length = MAX_NAME
	_name.placeholder_text = "Trainer"
	_name.position = Vector2(32, 150)
	_name.size = Vector2(496, 42)
	_name.add_theme_font_size_override("font_size", 18)
	_name.add_theme_stylebox_override("normal", UiKit.pill(UiKit.WHITE, UiKit.SLATE_200, 10))
	_name.add_theme_stylebox_override("focus", UiKit.pill(UiKit.WHITE, UiKit.accent(), 10))
	_name.text_changed.connect( func(_t): _refresh())
	frame.add_child(_name)
	_label(frame, "GENDER", 11, UiKit.small_font(), Vector2(32, 208), UiKit.SLATE_500)
	var group: = ButtonGroup.new()
	_male = _choice(frame, "MALE", "male", group, Vector2(32, 226))
	_female = _choice(frame, "FEMALE", "female", group, Vector2(148, 226))
	_male.button_pressed = true
	_start = Button.new()
	_start.text = "START"
	_start.position = Vector2(32, 284)
	_start.size = Vector2(496, 44)
	_style(_start)
	_start.pressed.connect(_commit)
	frame.add_child(_start)
	_refresh()
	_ready_call.call_deferred()



func _ready_call() -> void :
	if is_inside_tree():
		_name.grab_focus()


func _choice(parent: Node, text: String, value: String, group: ButtonGroup, at: Vector2) -> Button:
	var b: = Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.position = at
	b.size = Vector2(104, 36)
	_style(b)
	b.pressed.connect( func():
		_gender = value
		_refresh())
	parent.add_child(b)
	return b


func _label(parent: Node, text: String, size: int, font: Font, at: Vector2, color: Color) -> Label:
	var l: = Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_font_override("font", font)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _style(b: Button) -> void :
	b.add_theme_font_size_override("font_size", 15)
	for kind in ["normal", "hover", "pressed", "disabled"]:
		var fill: Color = {"normal": UiKit.WHITE, "hover": UiKit.SLATE_100, "pressed": UiKit.accent_dark(), "disabled": UiKit.SLATE_100}[kind]
		var style: = UiKit.pill(fill, UiKit.SLATE_200, 10)
		style.set_content_margin_all(6)
		b.add_theme_stylebox_override(kind, style)
	var focus: = UiKit.pill(Color.TRANSPARENT, UiKit.accent(), 10)
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("focus", focus)



func _refresh() -> void :
	_start.disabled = _name.text.strip_edges().is_empty()


func _commit() -> void :
	var trainer: = _name.text.strip_edges().left(MAX_NAME)
	if trainer.is_empty():
		return
	Game.state.player_name = trainer
	Game.state.player_gender = _gender
	Game.flags["daily_profile"] = true

	BattleTower._identity()
	if Game.daily_build and SaveGame.enabled:
		SaveGame.save_now()
	else:
		SaveGame.autosave()
	done.emit(trainer, _gender)
	queue_free()
