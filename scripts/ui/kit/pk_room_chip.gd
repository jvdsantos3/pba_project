class_name PkRoomChip
extends Control



const HEIGHT: = 26.0
const FS: = 10
const PIXEL_FS: = 8

var code: = ""
var pin: = ""


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, HEIGHT)
	UiKit.connect_version(queue_redraw)
	visible = false


func set_room(room_code: String, room_pin: String) -> void :
	code = room_code
	pin = room_pin
	visible = code != ""
	_resize()
	queue_redraw()


func _masked() -> String:
	return "•".repeat(maxi(pin.length(), 0)) if pin != "" else "••••"


func _resize() -> void :
	if code == "":
		custom_minimum_size = Vector2(0, HEIGHT)
		return
	var f: = UiKit.header_font()
	var w: = 11.0 * 2.0
	w += f.get_string_size(TranslationServer.translate("ROOM "), HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
	w += UiKit.pixel_font().get_string_size(TranslationServer.translate(code), HORIZONTAL_ALIGNMENT_LEFT, -1, PIXEL_FS).x
	w += f.get_string_size(TranslationServer.translate("  ·  PIN "), HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
	w += UiKit.pixel_font().get_string_size(TranslationServer.translate(_masked()), HORIZONTAL_ALIGNMENT_LEFT, -1, PIXEL_FS).x
	custom_minimum_size = Vector2(ceilf(w), HEIGHT)
	size = custom_minimum_size


func _draw() -> void :
	if code == "":
		return
	draw_style_box(UiKit.pill(UiKit.SLATE_800, UiKit.SLATE_700, 6), Rect2(Vector2.ZERO, size))
	var f: = UiKit.header_font()
	var pf: = UiKit.pixel_font()
	var x: = 11.0
	var base: = size.y * 0.5 + FS * 0.36
	draw_string(f, Vector2(x, base), TranslationServer.translate("ROOM "), HORIZONTAL_ALIGNMENT_LEFT, -1, FS, UiKit.SLATE_300)
	x += f.get_string_size(TranslationServer.translate("ROOM "), HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
	draw_string(pf, Vector2(x, base - 1.0), TranslationServer.translate(code), HORIZONTAL_ALIGNMENT_LEFT, -1, PIXEL_FS, 
		UiKit.accent_border())
	x += pf.get_string_size(TranslationServer.translate(code), HORIZONTAL_ALIGNMENT_LEFT, -1, PIXEL_FS).x
	draw_string(f, Vector2(x, base), TranslationServer.translate("  ·  PIN "), HORIZONTAL_ALIGNMENT_LEFT, -1, FS, UiKit.SLATE_500)
	x += f.get_string_size(TranslationServer.translate("  ·  PIN "), HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
	draw_string(pf, Vector2(x, base - 1.0), TranslationServer.translate(_masked()), HORIZONTAL_ALIGNMENT_LEFT, -1, PIXEL_FS, 
		UiKit.accent_border())
