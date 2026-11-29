extends PanelContainer

const Sprites: = preload("res://scripts/pokemon_sprites.gd")
var _title: Label
var _detail: Label
var _portrait: TextureRect
var _tween: Tween

func _ready() -> void :
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	offset_left = -176
	offset_right = 176
	offset_top = 24
	offset_bottom = 110
	var style: = UiKit.pill(UiKit.SLATE_900, Color("f59dbd"), 12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)
	var row: = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(48, 48)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_portrait)
	var text: = VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	_title.add_theme_color_override("font_color", Color("f9b6cf"))
	text.add_child(_title)
	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_theme_font_size_override("font_size", 15)
	_detail.add_theme_color_override("font_color", UiKit.PAPER)
	text.add_child(_detail)
	visible = false

func show_notice(title: String, detail: String, species: String, seconds: = 2.6) -> void :
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_title.text = title
	_detail.text = detail

	_portrait.visible = species != ""
	_portrait.texture = Sprites.party_icon(species) if species != "" else null
	visible = true
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.12)
	_tween.tween_interval(seconds)
	_tween.tween_property(self, "modulate:a", 0.0, 0.25)
	_tween.tween_callback(hide)
