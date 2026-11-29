extends RefCounted



























static var _device_keyboard: int = -1
static var _device_mouse: int = -1
static var _device_ids_probed: = false


static func _probe_device_ids() -> void :
	if _device_ids_probed:
		return
	_device_ids_probed = true





	_device_keyboard = -1
	_device_mouse = -1
	if ClassDB.class_has_integer_constant("InputEvent", "DEVICE_ID_KEYBOARD"):
		_device_keyboard = ClassDB.class_get_integer_constant("InputEvent", "DEVICE_ID_KEYBOARD")
	if ClassDB.class_has_integer_constant("InputEvent", "DEVICE_ID_MOUSE"):
		_device_mouse = ClassDB.class_get_integer_constant("InputEvent", "DEVICE_ID_MOUSE")



static func device_ids() -> Dictionary:
	_probe_device_ids()
	return {"keyboard": _device_keyboard, "mouse": _device_mouse}


static func build_event(e: Dictionary) -> InputEvent:
	_probe_device_ids()
	match str(e.get("type", "")):
		"key":
			var k: = InputEventKey.new()
			var kc: int = OS.find_keycode_from_string(str(e.get("keycode", "")))
			k.keycode = kc
			k.physical_keycode = kc
			k.pressed = bool(e.get("pressed", true))
			var uni: Variant = e.get("unicode", 0)
			if uni is String and (uni as String).length() > 0:
				k.unicode = (uni as String).unicode_at(0)
			else:
				k.unicode = int(uni) if (uni is int or uni is float) else 0
			if _device_keyboard >= 0:
				k.device = _device_keyboard
			return k
		"action":
			var a: = InputEventAction.new()
			a.action = StringName(str(e.get("action", "")))
			a.pressed = bool(e.get("pressed", true))
			a.strength = float(e.get("strength", 1.0)) if e.get("pressed", true) else 0.0
			return a
		"mouse_button":
			var mb: = InputEventMouseButton.new()
			mb.button_index = int(e.get("button", 1))
			mb.pressed = bool(e.get("pressed", true))
			mb.position = vec2(e.get("position", [0, 0]))
			if _device_mouse >= 0:
				mb.device = _device_mouse
			return mb
		"mouse_motion":
			var mm: = InputEventMouseMotion.new()
			mm.position = vec2(e.get("position", [0, 0]))
			mm.relative = vec2(e.get("relative", [0, 0]))
			if _device_mouse >= 0:
				mm.device = _device_mouse
			return mm
		"joy_button":
			var jb: = InputEventJoypadButton.new()
			jb.button_index = int(e.get("button", 0))
			jb.pressed = bool(e.get("pressed", true))
			jb.device = int(e.get("device", 0))
			return jb
		"joy_axis":
			var ja: = InputEventJoypadMotion.new()
			ja.axis = int(e.get("axis", 0))
			ja.axis_value = clampf(float(e.get("value", 0.0)), -1.0, 1.0)
			ja.device = int(e.get("device", 0))
			return ja
		"touch":
			var st: = InputEventScreenTouch.new()
			st.index = int(e.get("index", 0))
			st.position = vec2(e.get("position", [0, 0]))
			st.pressed = bool(e.get("pressed", true))
			return st
		"touch_drag":
			var sd: = InputEventScreenDrag.new()
			sd.index = int(e.get("index", 0))
			sd.position = vec2(e.get("position", [0, 0]))
			sd.relative = vec2(e.get("relative", [0, 0]))
			return sd
		_:
			return null





static func serialize_event(e: InputEvent) -> Dictionary:
	if e is InputEventKey:
		var k: = e as InputEventKey
		if k.echo:
			return {}
		var kc: int = k.keycode if k.keycode != 0 else k.physical_keycode
		var d: = {"type": "key", "keycode": OS.get_keycode_string(kc), "pressed": k.pressed}
		if k.unicode != 0:
			d["unicode"] = k.unicode
		return d
	if e is InputEventMouseButton:
		var mb: = e as InputEventMouseButton
		return {"type": "mouse_button", "button": mb.button_index, "position": [mb.position.x, mb.position.y], "pressed": mb.pressed}
	if e is InputEventMouseMotion:
		var mm: = e as InputEventMouseMotion
		return {"type": "mouse_motion", "position": [mm.position.x, mm.position.y], "relative": [mm.relative.x, mm.relative.y]}
	if e is InputEventJoypadButton:
		var jb: = e as InputEventJoypadButton
		return {"type": "joy_button", "button": jb.button_index, "pressed": jb.pressed, "device": jb.device}
	if e is InputEventJoypadMotion:
		var ja: = e as InputEventJoypadMotion
		return {"type": "joy_axis", "axis": ja.axis, "value": ja.axis_value, "device": ja.device}
	if e is InputEventScreenTouch:
		var st: = e as InputEventScreenTouch
		return {"type": "touch", "index": st.index, "position": [st.position.x, st.position.y], "pressed": st.pressed}
	if e is InputEventScreenDrag:
		var sd: = e as InputEventScreenDrag
		return {"type": "touch_drag", "index": sd.index, "position": [sd.position.x, sd.position.y], "relative": [sd.relative.x, sd.relative.y]}
	return {}


static func vec2(v: Variant) -> Vector2:
	if v is Array and v.size() >= 2:
		return Vector2(v[0], v[1])
	if v is Dictionary:
		return Vector2(v.get("x", 0), v.get("y", 0))
	return Vector2.ZERO
