extends Control
const Cooking: = preload("res://scripts/world/cooking.gd")
const FULL: = preload("res://assets/ui/cooking/icons/porridge.png")
const EMPTY: = preload("res://assets/sprites/picnic/cooking/bowl_empty.png")
var _charges: = -1
var _signature: = ""

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(92, 28)
	size_flags_horizontal = Control.SIZE_SHRINK_END

func _ready() -> void :
	refresh()

func refresh() -> void :
	var state = Game.state
	var buff: Dictionary = state.last_meal
	var signature: = "%d|%d|%s" % [state.meal_charges(), int(state.clock_minutes), Cooking.description(buff)]
	if signature == _signature:
		return
	_signature = signature
	_charges = state.meal_charges()
	tooltip_text = "%d of 3 meals remaining" % _charges
	if Cooking.active(buff, state.clock_minutes):
		tooltip_text += "\n%s · %s" % [Cooking.description(buff), Cooking.time_left(buff, state.clock_minutes)]
	queue_redraw()

func _draw() -> void :
	for i in 3:
		draw_texture_rect(FULL if i < _charges else EMPTY, Rect2(i * 32, 0, 28, 28), false)
