extends Control

signal closed
signal cooked(result: Dictionary, berries: Array)

const Cooking: = preload("res://scripts/world/cooking.gd")
const Items: = preload("res://scripts/items.gd")
const DESIGN: = Vector2(1152, 424)
var recipe_index: = 0
var berries: Array = []
var _column: = 0
var _action_index: = 0
var _hints: PkHintBar
var _cook_button: Button
var _back_button: Button
var _berry_index: = 0
var _berry_ids: Array = []
var _root: Control
var _content: Control
var _header: PkHeaderBar
var _armed: = 0
var _owner_picnic: Node

func _ready() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_root = Control.new()
	_root.size = DESIGN
	add_child(_root)
	var bg: = Panel.new()
	bg.size = DESIGN
	bg.add_theme_stylebox_override("panel", UiKit.window_box())
	_root.add_child(bg)
	_header = PkHeaderBar.new()
	_header.screen_title = "PICNIC COOKING"
	_header.size = Vector2(DESIGN.x, 44)
	_root.add_child(_header)
	_content = Control.new()
	_content.position.y = 48
	_content.size = Vector2(DESIGN.x, 326)
	_root.add_child(_content)
	var footer_bg: = ColorRect.new()
	footer_bg.color = UiKit.SLATE_900
	footer_bg.position = Vector2(0, 380)
	footer_bg.size = Vector2(DESIGN.x, 44)
	_root.add_child(footer_bg)
	_root.move_child(footer_bg, _content.get_index())
	var hints: = PkHintBar.new()
	_hints = hints
	hints.show_background = false
	hints.position = Vector2(16, 386)
	_root.add_child(hints)
	visible = false
	resized.connect(_layout)
	_layout()

func _layout() -> void :
	if _root == null:
		return
	var k: = minf((size.x - 24.0) / DESIGN.x, (size.y - 40.0) / DESIGN.y)
	k = maxf(k, 0.1)
	_root.scale = Vector2.ONE * k
	_root.position = Vector2((size.x - DESIGN.x * k) * 0.5, size.y - DESIGN.y * k - 12)

func open(picnic: Node) -> void :
	_owner_picnic = picnic
	berries.clear()
	recipe_index = 0
	_column = 0
	_berry_index = 0
	visible = true
	Game.menu_open = true
	Game.get_player().controls_enabled = false
	_armed = Engine.get_process_frames()
	_refresh()
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.12)

func close() -> void :
	if not visible:
		return
	visible = false
	Game.menu_open = false
	var p: = Game.get_player()
	if p != null and not Game.is_busy() and get_tree().get_first_node_in_group("picnic") == null:
		p.controls_enabled = true
	closed.emit()

func _process(_delta: float) -> void :
	if visible and ( not is_instance_valid(_owner_picnic) or Battle.in_battle or Game.cutscene or Transitions.busy()):
		close()

func _unhandled_input(e: InputEvent) -> void :
	if not visible or Engine.get_process_frames() == _armed:
		return
	if e.is_action_pressed("pk_back"):
		if _column != 0:
			_back_to_recipes()
		else:
			close()
	elif e.is_action_pressed("pk_start") and _column != 0:
		_column = 2
		_action_index = 0
		_refresh()
	elif e.is_action_pressed("pk_alt") and _column != 0:
		if not berries.is_empty():
			_remove_slot(berries.size() - 1)
	elif e.is_action_pressed("pk_left") or e.is_action_pressed("pk_right"):
		if _column == 1:
			_berry_index = wrapi(_berry_index + (1 if e.is_action_pressed("pk_right") else -1), 0, _berry_ids.size())
		elif _column == 2:
			_action_index = 1 - _action_index
		_refresh()
	elif e.is_action_pressed("pk_up", true) or e.is_action_pressed("pk_down", true):
		var d: = 1 if e.is_action_pressed("pk_down", true) else -1
		if _column == 0:
			select_recipe(wrapi(recipe_index + d, 0, Cooking.recipes().size()), false)
		elif _column == 2:
			_column = 1
			_refresh()
		elif d > 0 and _berry_index + 4 >= _berry_ids.size():
			_column = 2
			_action_index = 0
			_refresh()
		else:
			_berry_index = wrapi(_berry_index + d * 4, 0, _berry_ids.size())
			_refresh()
	elif e.is_action_pressed("pk_ok"):
		if _column == 0:
			_column = 1
			_refresh()
		elif _column == 2:
			if _action_index == 0:
				if not _cook_button.disabled:
					confirm_cook()
			else:
				_back_to_recipes()
		elif not _berry_ids.is_empty():
			add_berry(String(_berry_ids[_berry_index]))
	else:
		return
	get_viewport().set_input_as_handled()

func _back_to_recipes() -> void :
	_column = 0
	_refresh()

func select_recipe(i: int, choose: = true) -> void :
	recipe_index = clampi(i, 0, Cooking.recipes().size() - 1)
	berries.clear()
	_column = 1 if choose else 0
	UiKit.sfx("cursor")
	_refresh()

func add_berry(id: String) -> void :
	var r: Dictionary = Cooking.recipes()[recipe_index]
	_column = 1
	_berry_index = maxi(0, _berry_ids.find(id))
	if r.id == "porridge":
		if Game.state.item_count(id) < 2:
			UiKit.sfx("error")
			return
		berries = [id, id]
		UiKit.sfx("confirm")
		_refresh()
		return
	if berries.size() >= Cooking.slots(r) or berries.count(id) >= Game.state.item_count(id):
		UiKit.sfx("error")
		return
	if berries.size() >= int(r.flavor_slots) and String(Cooking.berry(id).get("status", "")) == "":
		UiKit.sfx("error")
		return
	berries.append(id)
	UiKit.sfx("confirm")
	_refresh()

func confirm_cook() -> void :
	if not visible or not is_instance_valid(_owner_picnic):
		return
	var r: Dictionary = Cooking.recipes()[recipe_index]
	var result: Dictionary = _owner_picnic.commit_meal(String(r.id), berries.duplicate())
	if not bool(result.get("ok", false)):
		UiKit.sfx("error")
		Game._msg(String(result.get("reason", "Unable to cook.")), 2.0)
		return
	var chosen: = berries.duplicate()
	close()
	cooked.emit(result, chosen)

func _label(text: String, pos: Vector2, width: float, color: = UiKit.INK, font_size: = 16) -> Label:
	var l: = Label.new()
	l.text = text
	l.position = pos
	l.size.x = width
	l.add_theme_font_override("font", UiKit.header_font())
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(l)
	return l

func _button(text: String, rect: Rect2, cb: Callable, selected: = false) -> Button:
	var b: = Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", UiKit.INK)
	b.add_theme_stylebox_override("normal", UiKit.pill(UiKit.accent_light() if selected else UiKit.SLATE_100, UiKit.accent_border() if selected else UiKit.SLATE_300, 7))
	if selected:
		b.add_theme_stylebox_override("disabled", UiKit.pill(UiKit.SLATE_100, UiKit.accent_border(), 7))
	b.pressed.connect(cb)
	_content.add_child(b)
	return b

func _texture(path: String, rect: Rect2) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = load(path)
	t.position = rect.position
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = rect.size
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(t)
	t.set_deferred("size", rect.size)
	return t

func _refresh() -> void :
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	var state = Game.state
	var r: Dictionary = Cooking.recipes()[recipe_index]
	var rs: = Cooking.recipes()
	if _column == 0:
		_hints.set_hints([[["pk_up", "pk_down"], "Select"], ["pk_ok", "Confirm"]])
	else:
		_hints.set_hints([["pk_ok", "Select"], ["pk_alt", "Remove"], ["pk_start", "Cook"], ["pk_back", "Back"]])
	_label("RECIPES", Vector2(20, 6), 240, UiKit.SLATE_500)
	for i in rs.size():
		var locked: bool = state.breeder_level() < int(rs[i].level)
		var b: = _button("%s%s" % [rs[i].name, "  · Lv.%d" % int(rs[i].level) if locked else ""], Rect2(16, 32 + i * 34, 242, 32), select_recipe.bind(i), _column == 0 and i == recipe_index)
		b.modulate.a = 0.5 if locked else 1.0
	var detail: = Panel.new()
	detail.position = Vector2(274, 12)
	detail.size = Vector2(430, 296)
	detail.add_theme_stylebox_override("panel", UiKit.pill(UiKit.SLATE_900, UiKit.SLATE_700, 12))
	_content.add_child(detail)
	_texture("res://assets/ui/cooking/%s.png" % r.id, Rect2(286, 46, 186, 186))
	var preview: = Cooking.resolve(String(r.id), berries, state.clock_minutes)
	_label(String(r.name).to_upper(), Vector2(476, 32), 216, UiKit.WHITE, 23)
	var effect: = Cooking.description(preview) if not preview.is_empty() else "Berries determine the bonus."
	if berries.has("lum_berry"):
		effect = "Lum Berry: random effect when cooked."
	if Cooking.heal_of(String(r.id)) > 0.0:
		effect += "\nHeals %d%% HP" % roundi(Cooking.heal_of(String(r.id)) * 100.0)
	_label(effect, Vector2(476, 82), 210, Color("34d399"), 18)
	_label("Entire party\nDuration: %s in-game\n+%d Breeder XP" % ["3 h" if r.id == "feast" else "2 h 30", int(r.xp)], Vector2(476, 172), 210, UiKit.SLATE_300, 15)
	_label("REQUIRED INGREDIENTS", Vector2(724, 6), 412, UiKit.SLATE_500, 14)
	var berry_slots: = 1 if r.id == "porridge" else Cooking.slots(r)
	for i in berry_slots:
		var x: = 726.0 + i * 44.0
		_button("", Rect2(x, 30, 42, 48), _remove_slot.bind(i))
		var chosen: = i < berries.size()
		var id: = String(berries[i]) if chosen else "oran_berry"
		var icon: = _texture(_berry_path(id), Rect2(x + 7, 32, 28, 28))
		icon.modulate.a = 1.0 if chosen else 0.25
		_label("(2)" if r.id == "porridge" else "(1)", Vector2(x + 3, 60), 38, UiKit.INK, 12)
	var fixed_index: = berry_slots
	for id in r.ingredients:
		var x: = 726.0 + fixed_index * 44.0
		var path: = "res://assets/ui/cooking/ingredients/%s.png" % id
		if id in ["tiny_mushroom", "big_mushroom"]:
			path = "res://assets/sprites/prop_mushroom_big_red.png" if id == "big_mushroom" else "res://assets/sprites/prop_mushroom_tiny_tan.png"
		var icon: = _texture(path, Rect2(x + 5, 32, 32, 28))
		icon.mouse_filter = Control.MOUSE_FILTER_PASS
		icon.tooltip_text = Items.item_name(String(id))
		var have: int = state.item_count(String(id))
		var need: = int(r.ingredients[id])
		_label("%d/%d" % [have, need], Vector2(x, 60), 44, UiKit.RED if have < need else UiKit.INK, 12)
		fixed_index += 1
	_label("CHOOSE ONE TYPE · 2 MATCHING BERRIES" if r.id == "porridge" else "IN YOUR BAG · choose berries in order", Vector2(726, 82), 410, UiKit.SLATE_500, 13)
	_berry_ids = Cooking.data().berries.keys()
	_berry_index = clampi(_berry_index, 0, _berry_ids.size() - 1)
	for i in _berry_ids.size():
		var id: = String(_berry_ids[i])
		var available: int = state.item_count(id) - (0 if r.id == "porridge" else berries.count(id))
		var x: = 724.0 + (i % 4) * 102.0
		var y: = 106.0 + (i / 4) * 43.0
		var b: = _button("", Rect2(x, y, 99, 40), add_berry.bind(id), _column == 1 and i == _berry_index)
		b.disabled = available < (2 if r.id == "porridge" else 1)
		b.tooltip_text = "%s · %s · %s" % [Items.item_name(id), Cooking.FLAVOR_NAMES.get(Cooking.berry(id).flavor, ""), Cooking.STATUS_NAMES.get(Cooking.berry(id).status, "")]
		_texture(_berry_path(id), Rect2(x + 3, y + 5, 28, 28))
		_label(id.trim_suffix("_berry").capitalize(), Vector2(x + 34, y + 3), 62, UiKit.INK if available > 0 else UiKit.DIM, 12)
		_label("×%d" % available, Vector2(x + 34, y + 20), 62, UiKit.INK if available > 0 else UiKit.DIM, 12)
	var why: String = state.cooking_problem()
	if why == "":
		why = Cooking.problem(String(r.id), berries, state.bag, state.breeder_level())
	_label(why if why != "" else "Ready to cook!", Vector2(20, 310), 690, UiKit.RED if why != "" else UiKit.GREEN, 14)
	_cook_button = _button("COOK", Rect2(724, 292, 196, 40), confirm_cook, _column == 2 and _action_index == 0)
	_cook_button.disabled = why != ""
	_back_button = _button("BACK", Rect2(932, 292, 196, 40), _back_to_recipes, _column == 2 and _action_index == 1)

func _remove_slot(i: int) -> void :
	if i < berries.size():
		if Cooking.recipes()[recipe_index].id == "porridge":
			berries.clear()
		else:
			berries.remove_at(i)
		_refresh()

func _berry_path(id: String) -> String:
	return "res://assets/sprites/picnic/berry_%s.png" % id.trim_suffix("_berry")
