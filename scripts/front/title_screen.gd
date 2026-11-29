extends Control




const TitleSky: = preload("res://scripts/front/title_sky.gd")
const LOGO: = "res://assets/title/logo.png"
const LOGO_WIDTH: = 520.0
const LOGO_POS: = Vector2(66, 36)

var _logo: TextureRect
var _press: Label
var _t: = 0.0
var _press_on: = false


func _init() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(TitleSky.new())
	# the POKeMON / SKY GUARDIANS logo of the splash (made by art/title_logo.py)
	var tex: Texture2D = load(LOGO)
	_logo = TextureRect.new()
	_logo.texture = tex
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.size = Vector2(LOGO_WIDTH, LOGO_WIDTH * tex.get_height() / tex.get_width())
	_logo.position = LOGO_POS
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


func _notification(what: int) -> void :
	if what == NOTIFICATION_TRANSLATION_CHANGED and _press != null:
		_refresh_press()


func _exit_tree() -> void :
	Controls.off_device_changed(_refresh_press)




func _refresh_press(_device: String = "") -> void :
	_press.text = tr("TAP TO START") if Controls.device() == "touch"\
	else tr("PRESS %s") % Controls.key_label("pk_ok")



func play_intro() -> void :
	_logo.pivot_offset = _logo.size / 2.0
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
