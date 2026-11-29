class_name Controls
extends RefCounted





const DebugScript: = preload("res://scripts/debug.gd")



const MOVE_KEYS: = [KEY_Q, KEY_W, KEY_E, KEY_R]
const ITEM_KEYS: = [KEY_Q, KEY_W, KEY_E, KEY_R]















const ACTIONS: = {

	"move_left": {"kb": [KEY_LEFT], "pad": [{"btn": JOY_BUTTON_DPAD_LEFT}, {"axis": JOY_AXIS_LEFT_X, "value": -1.0}], "touch": "stick", "mode": "any", "deadzone": 0.25}, 
	"move_right": {"kb": [KEY_RIGHT], "pad": [{"btn": JOY_BUTTON_DPAD_RIGHT}, {"axis": JOY_AXIS_LEFT_X, "value": 1.0}], "touch": "stick", "mode": "any", "deadzone": 0.25}, 
	"move_up": {"kb": [KEY_UP], "pad": [{"btn": JOY_BUTTON_DPAD_UP}, {"axis": JOY_AXIS_LEFT_Y, "value": -1.0}], "touch": "stick", "mode": "any", "deadzone": 0.25}, 
	"move_down": {"kb": [KEY_DOWN], "pad": [{"btn": JOY_BUTTON_DPAD_DOWN}, {"axis": JOY_AXIS_LEFT_Y, "value": 1.0}], "touch": "stick", "mode": "any", "deadzone": 0.25}, 

	"run": {"kb": [KEY_SHIFT], "pad": [{"btn": JOY_BUTTON_X}], "touch": "b", "mode": "overworld", "deadzone": 0.25}, 

	"interact": {"kb": [KEY_S], "pad": [{"btn": JOY_BUTTON_A}], "touch": "a", "mode": "overworld", "deadzone": 0.25}, 



	"ride": {"kb": [KEY_W], "pad": [{"btn": JOY_BUTTON_Y}], "touch": "", "mode": "overworld", "deadzone": 0.25}, 


	"pilot": {"kb": [KEY_E], "pad": [{"btn": JOY_BUTTON_RIGHT_SHOULDER}], "touch": "", "mode": "overworld", "deadzone": 0.25}, 


	"inspect": {"kb": [KEY_A], "pad": [{"btn": JOY_BUTTON_B}], "touch": "inspect", "mode": "overworld", "deadzone": 0.25}, 



	"flashlight": {"kb": [KEY_Q], "pad": [], "touch": "", "mode": "overworld", "deadzone": 0.25}, 


	"registered": {"kb": [KEY_BACKSPACE], "pad": [{"btn": JOY_BUTTON_BACK}], "touch": "registered", "mode": "overworld", "deadzone": 0.25}, 


	"party_ring": {"kb": [KEY_D], "battle_kb": [KEY_C], "pad": [{"axis": JOY_AXIS_TRIGGER_LEFT, "value": 1.0}], "touch": "party", "mode": "any", "deadzone": 0.5}, 


	"move_1": {"kb": [KEY_Q], "pad": [{"btn": JOY_BUTTON_A}], "touch": "diamond_1", "mode": "battle", "deadzone": 0.25}, 
	"move_2": {"kb": [KEY_W], "pad": [{"btn": JOY_BUTTON_B}], "touch": "diamond_2", "mode": "battle", "deadzone": 0.25}, 
	"move_3": {"kb": [KEY_E], "pad": [{"btn": JOY_BUTTON_X}], "touch": "diamond_3", "mode": "battle", "deadzone": 0.25}, 
	"move_4": {"kb": [KEY_R], "pad": [{"btn": JOY_BUTTON_Y}], "touch": "diamond_4", "mode": "battle", "deadzone": 0.25}, 


	"sprint": {"kb": [KEY_SHIFT], "pad": [{"btn": JOY_BUTTON_LEFT_SHOULDER}], "touch": "sprint", "mode": "battle", "deadzone": 0.5}, 
	"jump": {"kb": [KEY_SPACE], "pad": [{"btn": JOY_BUTTON_RIGHT_SHOULDER}], "touch": "jump", "mode": "battle", "deadzone": 0.25}, 
	"items_page": {"kb": [KEY_Z], "pad": [{"axis": JOY_AXIS_TRIGGER_RIGHT, "value": 1.0}], "touch": "items", "mode": "battle", "deadzone": 0.5}, 


	"loadout_prev": {"kb": [KEY_COMMA], "pad": [{"btn": JOY_BUTTON_DPAD_LEFT}], "touch": "", "mode": "battle", "deadzone": 0.25}, 
	"loadout_next": {"kb": [KEY_PERIOD], "pad": [{"btn": JOY_BUTTON_DPAD_RIGHT}], "touch": "", "mode": "battle", "deadzone": 0.25}, 
	"pause": {"kb": [KEY_ESCAPE], "pad": [{"btn": JOY_BUTTON_START}], "touch": "pause", "mode": "battle", "deadzone": 0.25}, 

	"confirm": {"kb": [KEY_S], "pad": [{"btn": JOY_BUTTON_A}], "touch": "tap", "mode": "battle", "deadzone": 0.25}, 




	"control_other": {"kb": [KEY_X], "pad": [{"btn": JOY_BUTTON_DPAD_DOWN}], "touch": "swap", "mode": "battle", "deadzone": 0.25}, 
	"target_next": {"kb": [KEY_TAB], "pad": [{"btn": JOY_BUTTON_LEFT_STICK}], "touch": "", "mode": "battle", "deadzone": 0.25}, 

	"pk_up": {"kb": [KEY_UP], "pad": [{"btn": JOY_BUTTON_DPAD_UP}, {"axis": JOY_AXIS_LEFT_Y, "value": -1.0}], "touch": "stick", "mode": "menu", "deadzone": 0.5}, 
	"pk_down": {"kb": [KEY_DOWN], "pad": [{"btn": JOY_BUTTON_DPAD_DOWN}, {"axis": JOY_AXIS_LEFT_Y, "value": 1.0}], "touch": "stick", "mode": "menu", "deadzone": 0.5}, 
	"pk_left": {"kb": [KEY_LEFT], "pad": [{"btn": JOY_BUTTON_DPAD_LEFT}, {"axis": JOY_AXIS_LEFT_X, "value": -1.0}], "touch": "stick", "mode": "menu", "deadzone": 0.5}, 
	"pk_right": {"kb": [KEY_RIGHT], "pad": [{"btn": JOY_BUTTON_DPAD_RIGHT}, {"axis": JOY_AXIS_LEFT_X, "value": 1.0}], "touch": "stick", "mode": "menu", "deadzone": 0.5}, 
	"pk_ok": {"kb": [KEY_S], "pad": [{"btn": JOY_BUTTON_A}], "touch": "tap", "mode": "menu", "deadzone": 0.25}, 

	"pk_back": {"kb": [KEY_A], "pad": [{"btn": JOY_BUTTON_B}], "touch": "back", "mode": "menu", "deadzone": 0.25}, 

	"pk_pause": {"kb": [KEY_ENTER], "pad": [{"btn": JOY_BUTTON_START}], "touch": "menu", "mode": "menu", "deadzone": 0.25}, 


	"pk_start": {"kb": [KEY_ENTER], "pad": [{"btn": JOY_BUTTON_START}], "touch": "end", "mode": "menu", "deadzone": 0.25}, 
	"pk_prev": {"kb": [KEY_Q], "pad": [{"btn": JOY_BUTTON_LEFT_SHOULDER}], "touch": "", "mode": "menu", "deadzone": 0.25}, 

	"pk_next": {"kb": [KEY_E], "pad": [{"btn": JOY_BUTTON_RIGHT_SHOULDER}], "touch": "", "mode": "menu", "deadzone": 0.25}, 

	"pk_alt": {"kb": [KEY_W], "pad": [{"btn": JOY_BUTTON_Y}], "touch": "", "mode": "menu", "deadzone": 0.25}, 

	"pk_stats": {"kb": [KEY_Z], "pad": [{"btn": JOY_BUTTON_LEFT_STICK}], "touch": "", "mode": "menu", "deadzone": 0.25}, 


	"evo_cancel": {"kb": [KEY_A], "pad": [{"btn": JOY_BUTTON_B}], "touch": "back", "mode": "menu", "deadzone": 0.25}, 
}




static func setup(party_slots: int) -> void :
	for a in ACTIONS:
		_add_action(a, ACTIONS[a])
	if DebugScript.enabled:
		_add_action("heal", {"kb": [KEY_H], "pad": []})
	for i in party_slots:
		_add_action("party_%d" % (i + 1), {"kb": [KEY_1 + i], "pad": []})

	_load_menu_bindings_once()



static func set_battle_dpad(on: bool) -> void :
	_activate_binding_context("battle" if on else "overworld")



static func setup_menus() -> void :
	for a in ACTIONS:
		if ACTIONS[a].mode == "menu":
			_add_action(a, ACTIONS[a])
	_load_menu_bindings_once()


static func _add_action(action: StringName, spec: Dictionary) -> void :
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in spec.get("kb", []) + spec.get("battle_kb", []):
		var ev: = InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	var has_axis: = false
	for d in spec.get("pad", []):
		if d.has("btn"):
			var b: = InputEventJoypadButton.new()
			b.button_index = d.btn
			InputMap.action_add_event(action, b)
		else:
			has_axis = true
			var m: = InputEventJoypadMotion.new()
			m.axis = d.axis
			m.axis_value = d.value
			InputMap.action_add_event(action, m)


	InputMap.action_set_deadzone(action, float(spec.get("deadzone", 0.5)))





const ESSENTIAL: = ["pk_pause", "pk_ok", "pk_back", "pk_up", "pk_down"]




const MENU_ALIASES: = [["pk_pause", "pk_start"], ["pk_back", "evo_cancel"]]
static var menu_bindings_path: = "user://key_bindings.cfg"
static var _menu_bindings_loaded: = false
static var _menu_overrides: = {}
static var _context_overrides: = {"battle": {}, "overworld": {}}
static var _active_binding_context: = ""

static func _menu_family(action: String) -> Array:
	for family in MENU_ALIASES:
		if action in family:
			return family
	return [action]

static func _binding_data(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		return {"key": key} if key != 0 else {}
	if event is InputEventMouseButton:
		return {"mouse": event.button_index}
	if event is InputEventJoypadButton:
		return {"button": event.button_index}
	if event is InputEventJoypadMotion:
		return {"axis": event.axis, "sign": -1.0 if event.axis_value < 0 else 1.0}
	return {}

static func _binding_event(data: Dictionary) -> InputEvent:
	if data.has("key") and data.key is int and data.key > 0:
		var event: = InputEventKey.new()
		event.physical_keycode = data.key
		return event
	if data.has("mouse") and data.mouse is int and data.mouse in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		var event: = InputEventMouseButton.new()
		event.button_index = data.mouse
		return event
	if data.has("button") and data.button is int and data.button >= 0 and data.button < JOY_BUTTON_MAX:
		var event: = InputEventJoypadButton.new()
		event.device = -1
		event.button_index = data.button
		return event
	if data.has("axis") and data.axis is int and data.axis >= 0 and data.axis < JOY_AXIS_MAX and data.get("sign") in [-1.0, 1.0]:
		var event: = InputEventJoypadMotion.new()
		event.device = -1
		event.axis = data.axis
		event.axis_value = data.sign
		return event
	return null

static func _saved_events(action: String) -> Array:
	var out: = []
	for event in InputMap.action_get_events(action):
		var data: = _binding_data(event)
		if not data.is_empty():
			out.append(data)
	out.sort_custom( func(a, b): return JSON.stringify(a) < JSON.stringify(b))
	return out

static func _apply_saved(action: String, data: Array) -> void :
	InputMap.action_erase_events(action)
	for item in data:
		var event: = _binding_event(item)
		if event != null:
			InputMap.action_add_event(action, event)

static func _save_menu_bindings() -> Error:
	var cfg: = ConfigFile.new()
	cfg.set_value("bindings", "menu", _menu_overrides)
	for context in _context_overrides:
		cfg.set_value("bindings", context, _context_overrides[context])
	return cfg.save(menu_bindings_path)

static func _load_menu_bindings_once() -> void :
	if _menu_bindings_loaded:
		return
	_menu_bindings_loaded = true
	var cfg: = ConfigFile.new()
	if cfg.load(menu_bindings_path) != OK:
		return
	var saved = cfg.get_value("bindings", "menu", {})
	if not saved is Dictionary:
		return
	for action in saved:
		if not ACTIONS.has(action) or ACTIONS[action].mode != "menu" or not saved[action] is Array:
			continue
		var data: Array = saved[action]
		var valid: = true
		var keyboard: = false
		var pad: = false
		for item in data:
			if not item is Dictionary or _binding_event(item) == null:
				valid = false
				break
			keyboard = keyboard or item.has("key") or item.has("mouse")
			pad = pad or item.has("button") or item.has("axis")


		if valid:
			_menu_overrides[action] = data
			_apply_saved(action, data)
	for context in _context_overrides:
		var overrides = cfg.get_value("bindings", context, {})
		if not overrides is Dictionary:
			continue
		for action in overrides:
			if not action in binding_actions(context) or not overrides[action] is Array:
				continue
			var valid: = true
			for data in overrides[action]:
				if not data is Dictionary or _binding_event(data) == null:
					valid = false
					break
			if valid:
				_context_overrides[context][action] = overrides[action]
	_ensure_essential_bindings()





static func clear_binding(context: String, action: String, device: String) -> String:
	if device != "keyboard" and device != "pad":
		return "Unsupported input."
	var is_keyboard: = func(item) -> bool:
		return item is Dictionary and (item.has("key") or item.has("mouse"))
	var drop: = func(item) -> bool:
		return is_keyboard.call(item) if device == "keyboard" else not is_keyboard.call(item)
	if context == "menu" or (ACTIONS.has(action) and ACTIONS[action].mode == "menu"):
		if not ACTIONS.has(action) or ACTIONS[action].mode != "menu":
			return "Only menu bindings can be changed here."
		var family: = _menu_family(action)
		var after: = {}
		var left: = 0
		for member in family:
			var kept: Array = _saved_events(member).filter( func(item): return not drop.call(item))
			after[member] = kept
			left += kept.size()
		if _is_essential(action):



			return "This one needs a binding."
		var before: = _menu_overrides.duplicate(true)
		var previous: = {}
		for member in family:
			previous[member] = _saved_events(member)
			Input.action_release(member)
			_menu_overrides[member] = after[member]
			_apply_saved(member, after[member])
		if _save_menu_bindings() != OK:
			_menu_overrides = before
			for member in previous:
				_apply_saved(member, previous[member])
			return "Could not save key bindings."
		_track_binding_mapping("key_binding_cleared", {"binding_action": action, "binding_device": device, 
			"previous_binding": previous}, "menu")
		return ""
	if not _context_overrides.has(context) or not action in binding_actions(context):
		return "Unknown binding."
	var previous_default: = _context_binding_data(action, context)
	var kept: = previous_default.filter( func(item): return not drop.call(item))
	if _is_essential(action):
		return "This one needs a binding."
	var before_context: Dictionary = _context_overrides[context].duplicate(true)
	_context_overrides[context][action] = kept
	if _save_menu_bindings() != OK:
		_context_overrides[context] = before_context
		return "Could not save key bindings."
	if _active_binding_context == context:
		_activate_binding_context(context, true)
	_refresh_binding_hints()
	_track_binding_mapping("key_binding_cleared", {"binding_action": action, "binding_device": device, 
		"previous_binding": previous_default}, context)
	return ""


static func _is_essential(action: String) -> bool:
	if action in ESSENTIAL:
		return true
	for member in _menu_family(action):
		if member in ESSENTIAL:
			return true
	return false




static func _ensure_essential_bindings() -> void :
	for action in ESSENTIAL:
		if not ACTIONS.has(action):
			continue
		for member in _menu_family(action):
			if not _saved_events(member).is_empty():
				continue
			_menu_overrides.erase(member)
			Input.action_release(member)
			InputMap.action_erase_events(member)
			if not InputMap.has_action(member):
				_add_action(member, ACTIONS[member])
			else:
				_apply_saved(member, _context_defaults(member, "menu"))



static func remap_menu(action: String, event: InputEvent) -> String:
	if not ACTIONS.has(action) or ACTIONS[action].mode != "menu":
		return "Only menu bindings can be changed here."
	var data: = _binding_data(event)
	if data.is_empty() or _binding_event(data) == null:
		return "Unsupported input."
	var family: = _menu_family(action)
	for other in ACTIONS:
		if ACTIONS[other].mode != "menu" or other in family:
			continue
		for existing in _saved_events(other):
			if existing == data:
				return "Already assigned to %s." % other
	var before: = _menu_overrides.duplicate(true)
	var previous: = {}
	for member in family:
		previous[member] = _saved_events(member)
		Input.action_release(member)
		var bindings: Array = previous[member].filter( func(item):
			return not (item.has("key") or item.has("mouse")) if data.has("key") or data.has("mouse") else ( not item.has("button") if data.has("button") else not item.has("axis")))
		bindings.append(data)
		_menu_overrides[member] = bindings
		_apply_saved(member, bindings)
	if _save_menu_bindings() != OK:
		_menu_overrides = before
		for member in previous:
			_apply_saved(member, previous[member])
		return "Could not save key bindings."
	_refresh_binding_hints()
	if previous[action] != _saved_events(action):
		_track_binding_mapping("key_binding_changed", {"binding_action": action, 
			"binding_device": "keyboard" if data.has("key") else ("mouse" if data.has("mouse") else "controller"), 
			"binding_label": event_label(_binding_event(data)), 
			"previous_binding": previous[action], "new_binding": _saved_events(action)})
	return ""

static func reset_menu_bindings() -> String:
	var before: = _menu_overrides.duplicate(true)
	_menu_overrides = {}
	if _save_menu_bindings() != OK:
		_menu_overrides = before
		return "Could not save key bindings."
	for action in ACTIONS:
		if ACTIONS[action].mode == "menu":
			Input.action_release(action)
			InputMap.erase_action(action)
			_add_action(action, ACTIONS[action])
	_refresh_binding_hints()
	_track_binding_mapping("key_bindings_reset", {"binding_device": "all", "previous_overrides": before})
	return ""

static func _track_binding_mapping(event: String, properties: Dictionary, context: = "menu") -> void :
	var tree: = Engine.get_main_loop() as SceneTree
	var analytics: = tree.root.get_node_or_null("Analytics") if tree != null else null
	if analytics == null:
		return
	var mapping: = {}
	for action in binding_actions(context):
		mapping[action] = _context_binding_data(action, context)
	properties["binding_context"] = context
	properties["binding_mapping"] = mapping
	if context == "menu":
		properties["menu_mapping"] = mapping
	analytics.track(event, properties)



static func binding_actions(context: String) -> Array:
	var actions: Array = []
	for action in ACTIONS:
		if ACTIONS[action].mode == context or (context != "menu" and ACTIONS[action].mode == "any"):
			actions.append(action)
	if context != "menu":
		for i in 6:
			actions.append("party_%d" % (i + 1))
		if context == "overworld":
			actions.append("pk_pause")
	return actions

static func _context_defaults(action: String, context: String) -> Array:
	var spec: Dictionary = ACTIONS.get(action, {})
	if action.begins_with("party_") and action.trim_prefix("party_").is_valid_int():
		spec = {"kb": [KEY_1 + int(action.trim_prefix("party_")) - 1]}
	var data: Array = []
	for key in spec.get("battle_kb", spec.get("kb", [])) if context == "battle" else spec.get("kb", []):
		data.append({"key": key})
	for pad in spec.get("pad", []):
		if pad.has("btn"):

			if context == "battle" and action.begins_with("move_") and spec.get("mode") == "any":
				continue
			data.append({"button": pad.btn})
		else:
			data.append({"axis": pad.axis, "sign": pad.value})
	return data

static func _context_binding_data(action: String, context: String) -> Array:
	if ACTIONS.has(action) and ACTIONS[action].mode == "menu":
		return _saved_events(action)
	if _context_overrides.has(context) and _context_overrides[context].has(action):
		return _context_overrides[context][action]
	return _context_defaults(action, context)

static func binding_events(action: String, context: String) -> Array:

	if ACTIONS.has(action) and ACTIONS[action].mode == "menu":
		return InputMap.action_get_events(action)
	var events: Array = []
	for data in _context_binding_data(action, context):
		events.append(_binding_event(data))
	return events

static func context_key_label(action: String, context: String) -> String:
	var fallback: = ""
	for event in binding_events(action, context):
		if (is_pad() and event is InputEventJoypadButton) or ( not is_pad() and (event is InputEventKey or event is InputEventMouseButton)):
			return event_label(event)
		if is_pad() and event is InputEventJoypadMotion:
			fallback = event_label(event)
	return fallback

static func _activate_binding_context(context: String, force: = false) -> void :
	if context == _active_binding_context and not force:
		return
	_active_binding_context = context
	_party_down.clear()
	_party_held.clear()
	for action in binding_actions(context):
		if ACTIONS.has(action) and ACTIONS[action].mode == "menu":
			continue
		Input.action_release(action)
		if not InputMap.has_action(action):
			InputMap.add_action(action, float(ACTIONS.get(action, {}).get("deadzone", 0.25)))
		_apply_saved(action, _context_binding_data(action, context))
	_refresh_binding_hints()

static func remap_binding(context: String, action: String, event: InputEvent) -> String:
	if context == "menu" or (ACTIONS.has(action) and ACTIONS[action].mode == "menu"):
		return remap_menu(action, event)
	if not _context_overrides.has(context) or not action in binding_actions(context):
		return "Unknown binding."
	var data: = _binding_data(event)
	if data.is_empty() or _binding_event(data) == null:
		return "Unsupported input."
	for other in binding_actions(context):
		if other != action and data in _context_binding_data(other, context):
			return "Already assigned to %s." % other
	var before: Dictionary = _context_overrides[context].duplicate(true)
	var previous: = _context_binding_data(action, context)
	var bindings: = previous.filter( func(item):
		return not (item.has("key") or item.has("mouse")) if data.has("key") or data.has("mouse") else ( not item.has("button") if data.has("button") else not item.has("axis")))
	bindings.append(data)
	_context_overrides[context][action] = bindings
	if _save_menu_bindings() != OK:
		_context_overrides[context] = before
		return "Could not save key bindings."
	if _active_binding_context == context:
		_activate_binding_context(context, true)
	_refresh_binding_hints()
	_track_binding_mapping("key_binding_changed", {"binding_action": action, 
		"binding_device": "keyboard" if data.has("key") else ("mouse" if data.has("mouse") else "controller"), 
		"binding_label": event_label(_binding_event(data)), "previous_binding": previous, 
		"new_binding": bindings}, context)
	return ""

static func reset_bindings(context: String) -> String:
	if context == "menu":
		return reset_menu_bindings()
	if not _context_overrides.has(context):
		return "Unknown binding context."
	var before: Dictionary = _context_overrides[context].duplicate(true)
	var menu_before: = _menu_overrides.duplicate(true)
	if context == "overworld":
		for alias in _menu_family("pk_pause"):
			_menu_overrides.erase(alias)
	_context_overrides[context] = {}
	if _save_menu_bindings() != OK:
		_context_overrides[context] = before
		_menu_overrides = menu_before
		return "Could not save key bindings."
	if context == "overworld":
		for alias in _menu_family("pk_pause"):
			_apply_saved(alias, _context_defaults(alias, "menu"))
	if _active_binding_context == context:
		_activate_binding_context(context, true)
	_refresh_binding_hints()
	_track_binding_mapping("key_bindings_reset", {"binding_device": "all", "previous_overrides": before}, context)
	return ""


static func _refresh_binding_hints() -> void :
	for callback in _device_listeners.duplicate():
		if callback.is_valid():
			callback.call(_device)







static var _device: = "touch" if OS.has_feature("mobile") else "kb"

const PAD_NOTICE: = 0.25



static var _device_listeners: Array[Callable] = []



static func on_device_changed(cb: Callable) -> void :
	if not _device_listeners.has(cb):
		_device_listeners.append(cb)


static func off_device_changed(cb: Callable) -> void :
	_device_listeners.erase(cb)



static func device() -> String:
	return _device



static func is_pad() -> bool:
	return _device == "pad"





static func is_touch() -> bool:
	return _device == "touch" or emulate_touch




static var emulate_touch: = false












const UI_SCALE_MIN: = 1.0
const UI_SCALE_MAX: = 1.8
const DESKTOP_UI_SCALE: = 1.4
const TAP_MIN_MM: = 11.0

const TAP_REF_PX: = 44.0
const DESIGN_H: = 720.0


static var _demand: = -1.0





static func demand_scale() -> float:
	if _demand >= 0.0:
		return _demand
	var env: = OS.get_environment("TOUCH_SCALE")
	if env != "":
		_demand = maxf(env.to_float(), 0.0)
		return _demand
	if OS.has_feature("mobile"):
		var dpi: = float(DisplayServer.screen_get_dpi())
		var win: = DisplayServer.window_get_size()
		if dpi > 0.0 and win.y > 0:
			var mm_per_design: = 25.4 / dpi * (float(win.y) / DESIGN_H)
			_demand = TAP_MIN_MM / maxf(TAP_REF_PX * mm_per_design, 0.0001)
			return _demand
	_demand = DESKTOP_UI_SCALE
	return _demand



static func ui_scale() -> float:
	return clampf(demand_scale(), UI_SCALE_MIN, UI_SCALE_MAX)




static func touch_target_scale(base_px: float) -> float:
	return clampf(TAP_REF_PX * demand_scale() / maxf(base_px, 0.001), UI_SCALE_MIN, UI_SCALE_MAX)



static func reset_ui_scale() -> void :
	_demand = -1.0






static func note_device(e: InputEvent) -> void :
	var was: = _device
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		_device = "touch"
	elif e is InputEventJoypadButton:
		_device = "pad"
	elif e is InputEventJoypadMotion:
		if absf(e.axis_value) >= PAD_NOTICE:
			_device = "pad"
	elif e is InputEventKey:
		_device = "kb"
	elif e is InputEventMouse:
		if not emulate_touch and _device != "touch":
			_device = "kb"
	if _device != was:
		for cb in _device_listeners:
			if cb.is_valid():
				cb.call(_device)




const BUTTON_GLYPHS: = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", 
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", 
	JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Select", 
	JOY_BUTTON_DPAD_UP: "D-pad ↑", JOY_BUTTON_DPAD_DOWN: "D-pad ↓", 
	JOY_BUTTON_DPAD_LEFT: "D-pad ←", JOY_BUTTON_DPAD_RIGHT: "D-pad →", 
}
const AXIS_GLYPHS: = {
	JOY_AXIS_LEFT_X: "L-stick", JOY_AXIS_LEFT_Y: "L-stick", 
	JOY_AXIS_RIGHT_X: "R-stick", JOY_AXIS_RIGHT_Y: "R-stick", 
	JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT", 
}



const KEY_GLYPHS: = {KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→"}



static func event_label(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var code: Key = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		if KEY_GLYPHS.has(code):
			return String(KEY_GLYPHS[code])
		return OS.get_keycode_string(code).replace("Escape", "Esc")
	if ev is InputEventMouseButton:
		return String({MOUSE_BUTTON_LEFT: "Mouse Left", MOUSE_BUTTON_RIGHT: "Mouse Right", 
			MOUSE_BUTTON_MIDDLE: "Mouse Middle", MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5", 
			MOUSE_BUTTON_WHEEL_UP: "Wheel Up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel Down", 
			MOUSE_BUTTON_WHEEL_LEFT: "Wheel Left", MOUSE_BUTTON_WHEEL_RIGHT: "Wheel Right"}.get(ev.button_index, ev.as_text()))
	if ev is InputEventJoypadButton:
		return String(BUTTON_GLYPHS.get(ev.button_index, ev.as_text()))
	if ev is InputEventJoypadMotion:
		return String(AXIS_GLYPHS.get(ev.axis, ev.as_text()))
	return ev.as_text()



static func _pad_label(action: StringName, ev: InputEvent) -> String:
	if ev is InputEventJoypadButton and BUTTON_GLYPHS.get(ev.button_index, "").begins_with("D-pad"):
		var n: = 0
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton and BUTTON_GLYPHS.get(e.button_index, "").begins_with("D-pad"):
				n += 1
		if n > 1:
			return "D-pad"
	return event_label(ev)



static func pad_glyph(action: StringName, context: = "") -> String:
	if not InputMap.has_action(action):
		return ""
	var fallback: = ""
	for ev in (binding_events(String(action), context) if context != "" else InputMap.action_get_events(action)):
		if ev is InputEventJoypadButton:
			return _pad_label(action, ev)
		if ev is InputEventJoypadMotion and fallback == "":
			fallback = event_label(ev)
	return fallback



static func in_battle() -> bool:
	var tree: = Engine.get_main_loop() as SceneTree
	var b: = tree.root.get_node_or_null("Battle") if tree != null else null
	return b != null and bool(b.in_battle)




static func key_label(action: StringName) -> String:
	if not InputMap.has_action(action):
		return ""


	if is_touch():
		return ""
	var keys: Array = []
	var pads: Array = []
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey or ev is InputEventMouseButton:
			keys.append(ev)
		elif ev is InputEventJoypadButton:
			pads.append(ev)
		elif ev is InputEventJoypadMotion:
			pads.append(ev)
	var ev: InputEvent = null
	if is_pad() and not pads.is_empty():
		ev = pads[0]
	elif not keys.is_empty():
		ev = keys[0]
	elif not pads.is_empty():
		ev = pads[0]
	if ev is InputEventJoypadButton:
		return _pad_label(action, ev)
	return event_label(ev) if ev != null else ""





static var items_latched: = false


static func items_page_held() -> bool:
	var tree: = Engine.get_main_loop() as SceneTree
	var battle: = tree.root.get_node_or_null("Battle") if tree != null else null
	if battle != null and (battle.challenge or battle.is_spar()):
		return false
	return Input.is_action_pressed("items_page") or (is_touch() and items_latched)



static func items_page_open() -> bool:
	return items_latched


static func toggle_items_page() -> void :
	items_latched = not items_latched


static func close_items_page() -> void :
	items_latched = false



const PARTY_HOLD_MS: = 400
static var _party_down: = {}
static var _party_held: = {}




static func handle_input(game) -> void :
	_activate_binding_context("battle" if in_battle() else "overworld")
	if game.menu_open:
		return
	for i in game.MAX_PARTY:
		var a: = "party_%d" % (i + 1)
		if Input.is_action_just_pressed(a):
			_party_down[i] = Time.get_ticks_msec()
			_party_held[i] = false
		if Input.is_action_pressed(a) and not _party_held.get(i, false)\
		and Time.get_ticks_msec() - int(_party_down.get(i, 0)) >= PARTY_HOLD_MS:
			_party_held[i] = true
			game._party_key(i, true)
		if Input.is_action_just_released(a):



			if not _party_held.get(i, false) and _party_down.has(i):
				game._party_key(i, false)
			_party_down.erase(i)
			_party_held.erase(i)
	if DebugScript.enabled and Input.is_action_just_pressed("heal") and not Battle.in_battle and not game.talking:
		game.heal_party()
	if Battle._intro and Input.is_action_just_pressed("confirm"):
		Battle._intro_skip = true


	if Battle.in_battle and not Battle.tut_locked and Input.is_action_just_pressed("control_other"):
		Battle.swap_control()

	if Battle.in_battle and not Battle.tut_locked and Input.is_action_just_pressed("target_next"):
		Battle.cycle_target()
