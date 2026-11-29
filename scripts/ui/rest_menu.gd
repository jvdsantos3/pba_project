extends CanvasLayer





var window: PkWindow
var box: VBoxContainer
var hints: PkHintBar
var buttons: Array[Button] = []
var choice: = 0


func _init(title: String, labels: Array) -> void :
	layer = 8
	window = PkWindow.new()
	window.title = title
	window.position = Vector2(20, 20)
	window.custom_minimum_size = Vector2(310, 0)
	add_child(window)
	box = VBoxContainer.new()
	window.add_child(box)
	for i in labels.size():
		var b: = Button.new()
		b.text = labels[i]
		b.custom_minimum_size.y = 42 if i == 0 else 36
		b.focus_mode = Control.FOCUS_ALL
		b.focus_entered.connect( func(): choice = i)
		box.add_child(b)
		buttons.append(b)
	hints = PkHintBar.new()
	hints.set_hints([[["pk_up", "pk_down"], "Select"], ["pk_ok", "Confirm"]])
	add_child(hints)
	window.visible = false
	hints.visible = false



func toolbar_open() -> bool:
	return window.visible



func set_shown(on: bool) -> void :
	var was: = window.visible
	window.visible = on
	hints.visible = on
	if not on:
		return
	hints.position = Vector2(20, get_viewport().get_visible_rect().size.y - hints.size.y - 20)
	if not was:
		_focus(0, 1)


func _focus(from: int, step: int) -> void :
	for k in buttons.size():
		var i: = posmod(from + k * step, buttons.size())
		if not buttons[i].disabled:
			buttons[i].grab_focus()
			choice = i
			return


func _input(event: InputEvent) -> void :
	if not window.visible or Game.is_busy():
		return
	var vp: = get_viewport()
	if event.is_action_pressed("pk_back"):
		buttons[-1].pressed.emit()
	elif event.is_action_pressed("pk_up"):
		_focus(choice - 1, -1)
	elif event.is_action_pressed("pk_down"):
		_focus(choice + 1, 1)
	elif event.is_action_pressed("pk_ok"):
		if not buttons[choice].disabled:
			buttons[choice].pressed.emit()
	else:
		return
	vp.set_input_as_handled()
