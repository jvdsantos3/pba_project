class_name PkBadge
extends Control




const HEIGHT: = 28.0
const PAD_X: = 16.0

var text: = "":
	set(v):
		text = v
		_resize()
		queue_redraw()

var kind: StringName = &"level":
	set(v):
		kind = v
		queue_redraw()


var color: = Color.TRANSPARENT:
	set(v):
		color = v
		queue_redraw()



var compact: = false:
	set(v):
		compact = v
		_resize()
		queue_redraw()


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.connect_version(queue_redraw)
	_resize()



const COMPACT_H: = 22
const COMPACT_FS: = 14


func _resize() -> void :
	var h: float = COMPACT_H if compact else HEIGHT
	var fs: int = COMPACT_FS if compact else UiKit.SIZE_PIXEL
	var pad: float = 9.0 if compact else PAD_X
	var tw: = _font().get_string_size(TranslationServer.translate(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	custom_minimum_size = Vector2(tw + pad * 2.0 + UiKit.skew_dx(h), h)


func _font() -> Font:
	return UiKit.header_font() if compact else UiKit.pixel_font()



func _colors() -> Array:
	var base: = _kind_colors()
	if color.a > 0.0:

		base[0] = color.darkened(0.28) if color.get_luminance() > 0.55 else color
	return base


func _kind_colors() -> Array:
	match kind:
		&"dex":
			return [UiKit.SLATE_800, UiKit.AMBER, UiKit.SLATE_700]
		&"type":
			return [UiKit.accent(), UiKit.WHITE, UiKit.accent_border()]
		&"tag":
			return [UiKit.accent_dark(), UiKit.WHITE, UiKit.accent_border()]
		_:
			return [UiKit.SLATE_800, UiKit.WHITE, UiKit.SLATE_700]


func _draw() -> void :
	var c: = _colors()
	var h: float = size.y if size.y > 0.0 else (COMPACT_H if compact else HEIGHT)
	UiKit.skew_rect(self, Rect2(Vector2.ZERO, Vector2(size.x, h)), c[0], c[2])
	var fs: int = COMPACT_FS if compact else UiKit.SIZE_PIXEL
	draw_string(_font(), Vector2(0, h * 0.5 + fs * 0.36), TranslationServer.translate(text), 
		HORIZONTAL_ALIGNMENT_CENTER, size.x - UiKit.skew_dx(h) * 0.5, fs, c[1])
