class_name PkStatBar
extends Control



const HEIGHT: = 10.0

var _value: = 0.0
var _max: = 1.0
var _color: = Color.TRANSPARENT

var dark: = false


func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.connect_version(queue_redraw)
	custom_minimum_size = Vector2(0, HEIGHT)


func set_value(v: float, max_v: float, color: = Color.TRANSPARENT) -> void :
	_value = v
	_max = maxf(max_v, 1.0)
	_color = color
	queue_redraw()


func fill_ratio() -> float:
	return clampf(_value / _max, 0.0, 1.0)



func fill_color() -> Color:
	return _color if _color.a > 0.0 else UiKit.accent()


func _draw() -> void :
	var h: = size.y if size.y > 0.0 else HEIGHT
	var r: = Rect2(Vector2.ZERO, Vector2(size.x, h))
	if dark:
		UiKit.skew_rect(self, r, UiKit.SLATE_700, UiKit.SLATE_700)
	else:
		UiKit.skew_rect(self, r, UiKit.SLATE_200, UiKit.SLATE_300)
	var ratio: = fill_ratio()
	if ratio <= 0.0:
		return
	var fill: = Rect2(r.position, Vector2(maxf(2.0, r.size.x * ratio), h))
	UiKit.skew_rect(self, fill, fill_color())
