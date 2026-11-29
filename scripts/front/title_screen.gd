extends Control




const TitleSky: = preload("res://scripts/front/title_sky.gd")

var _logo: VBoxContainer
var _press: Label
var _t: = 0.0
var _press_on: = false


func _init() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(TitleSky.new())
	_logo = VBoxContainer.new()
	_logo.position = Vector2(90, 120)
	_logo.add_theme_constant_override("separation", -6)
	var l1: = Label.new()
	l1.theme_type_variation = "TitleLabel"
	l1.text = "POKéMON"
	l1.add_theme_font_size_override("font_size", 96)
	l1.add_theme_color_override("font_color", Color("ffd84a"))
	l1.add_theme_color_override("font_outline_color", Color("2a3a8a"))
	_logo.add_child(l1)
	var l2: = Label.new()
	l2.theme_type_variation = "TitleLabel"
	l2.text = "SKY GUARDIANS"
	l2.add_theme_font_size_override("font_size", 44)
	_logo.add_child(l2)
	_logo.modulate.a = 0.0
	add_child(_logo)
	_press = Label.new()
	_press.theme_type_variation = "HeaderLabel"
	_press.add_theme_color_override("font_color", UiKit.PAPER)
	_press.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.4))
	_press.position = Vector2(120, 520)
	_press.visible = false
	add_child(_press)


func _ready() -> void :
	_refresh_press()
	Controls.on_device_changed(_refresh_press)


func _exit_tree() -> void :
	Controls.off_device_changed(_refresh_press)




func _refresh_press(_device: String = "") -> void :
	_press.text = "TAP TO START" if Controls.device() == "touch"\
	else "PRESS %s" % Controls.key_label("pk_ok")



func play_intro() -> void :
	_logo.pivot_offset = Vector2(260, 80)
	_logo.scale = Vector2(1.3, 1.3)
	var tw: = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_logo, "modulate:a", 1.0, 0.25)
	tw.tween_property(_logo, "scale", Vector2.ONE, 0.35)
	await tw.finished
	UiKit.sfx("menu_open")
	var base: = position
	for i in 6:
		position = base + Vector2(randf_range(-4, 4), randf_range(-4, 4))
		await get_tree().process_frame
	position = base
	show_press_start(true)


func show_instant() -> void :
	_logo.modulate.a = 1.0
	_logo.scale = Vector2.ONE
	show_press_start(false)


func show_press_start(on: bool) -> void :
	_press_on = on
	_press.visible = on


func _process(delta: float) -> void :
	_t += delta
	if _press_on:
		_press.visible = fmod(_t, 1.0) < 0.65
