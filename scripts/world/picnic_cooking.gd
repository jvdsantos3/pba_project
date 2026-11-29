extends Node3D

const Cooking: = preload("res://scripts/world/cooking.gd")
const CookPanel: = preload("res://scripts/ui/cook_panel.gd")
const CreatureDef: = preload("res://scripts/creature.gd")
const RestMenu: = preload("res://scripts/ui/rest_menu.gd")
const ART: = "res://assets/sprites/picnic/cooking/"
const POT_POS: = Vector3(-1.95, 0.04, -0.2)
const DURATION: = 4.6
var picnic: Node3D
var animating: = false
var serving: = false
var panel: Control
var _layer: CanvasLayer

var menu: CanvasLayer
var _toolbar: PkWindow
var _cook_button: Button
var _wait_button: Button
var _exit_button: Button
var _hints: PkHintBar
var _reason: Label
var _stove: Sprite3D
var _parts: Node3D
var _lid: Sprite3D
var _pot: Sprite3D
var _time: = 0.0
var _result: Dictionary = {}
var _flying: Array[Sprite3D] = []
var _rig: Node3D
var _serve_time: = 0.0
var _guests: Array = []
var _seats: Dictionary = {}
var _arrived: Dictionary = {}
var _bowls: Dictionary = {}
var _eaten: Dictionary = {}
var _feedback_count: = 0
var _eat_started: = -1.0
const EAT_SECONDS: = 5.0
var _last_reason: = "<unset>"

func _ready() -> void :
	picnic = get_parent()
	_stove = _sprite(ART + "stove_pot.png", 1.15, POT_POS, true)
	_layer = CanvasLayer.new()
	_layer.layer = 8
	add_child(_layer)
	panel = CookPanel.new()
	_layer.add_child(panel)
	panel.cooked.connect(_start_animation)
	menu = RestMenu.new("PICNIC", ["COOK", picnic.wait_label(), "EXIT"])
	add_child(menu)
	_toolbar = menu.window
	_hints = menu.hints
	_cook_button = menu.buttons[0]
	_wait_button = menu.buttons[1]
	_exit_button = menu.buttons[2]
	_cook_button.pressed.connect(open_cook)
	_wait_button.pressed.connect(picnic.wait)
	_exit_button.pressed.connect(picnic.end)
	_reason = Label.new()
	_reason.custom_minimum_size.x = 270
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reason.add_theme_font_size_override("font_size", 13)
	menu.box.add_child(_reason)

func near_pot() -> bool:
	var player: = Game.get_player()
	return player != null and player.global_position.distance_to(global_position + POT_POS) <= 3.2

func owns_menu() -> bool:
	return animating or (is_instance_valid(panel) and panel.visible)



func toolbar_open() -> bool:
	return is_instance_valid(menu) and menu.toolbar_open()

func can_open() -> bool:
	return not animating and not picnic._inviting and near_pot() and not Game.is_busy()\
	and Game.state.cooking_problem() == "" and _has_ingredients()

func prompt_verb() -> String:
	return "Cook"

func prompt_anchor() -> Vector3:
	return global_position + POT_POS + Vector3(0, 1.2, 0)

func open_cook() -> void :
	if not can_open():
		return
	panel.open(self)

func commit_meal(id: String, berries: Array) -> Dictionary:
	if animating or picnic._inviting or not near_pot() or Battle.in_battle or Transitions.busy() or Game.cutscene or Game.talking:
		return {"ok": false, "reason": "You can only cook beside the pot."}
	return Game.state.cook_meal(id, berries, randi())

func _sprite(path: String, metres: float, at: Vector3, grounded: = false, parent: Node = null) -> Sprite3D:
	var s: = Sprite3D.new()
	s.texture = load(path)
	s.pixel_size = metres / float(s.texture.get_width())
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = true
	s.transparent = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if grounded:
		s.offset.y = float(s.texture.get_height()) * 0.45
	s.position = at
	(parent if parent != null else self).add_child(s)
	return s

func _start_animation(result: Dictionary, berries: Array) -> void :
	_result = result
	animating = true
	serving = false
	_time = 0.0
	for bowl in _bowls.values():
		if is_instance_valid(bowl):
			bowl.queue_free()
	_bowls.clear()
	_eaten.clear()
	_feedback_count = 0
	_arrived.clear()
	_eat_started = -1.0
	_seats.clear()
	_guests.clear()
	for c in Game.companions.values():
		if is_instance_valid(c):
			c.clear_act()
	Game.menu_open = true
	Game.get_player().controls_enabled = false
	_stove.visible = false
	_parts = Node3D.new()
	_parts.position = POT_POS
	add_child(_parts)
	_sprite(ART + "animation/stove_base.png", 0.66, Vector3(0, 0.29, 0), false, _parts)
	_pot = _sprite(ART + "animation/pot_open.png", 0.9, Vector3(0, 0.76, 0), false, _parts)
	_lid = _sprite(ART + "animation/pot_lid.png", 0.73, Vector3(0.66, 0.1, 0), false, _parts)
	var ingredient_paths: Array = []
	for id in berries.slice(0, 2):
		ingredient_paths.append("res://assets/sprites/picnic/berry_%s.png" % String(id).trim_suffix("_berry"))
	var fixed: Dictionary = Cooking.recipe(String(result.buff.recipe)).ingredients
	if not fixed.is_empty():
		var id: = String(fixed.keys()[0])
		var path: = "res://assets/ui/cooking/ingredients/%s.png" % id
		if id in ["tiny_mushroom", "big_mushroom"]:
			path = picnic.mushroom_for_slot(0, id == "big_mushroom")
		ingredient_paths.append(path)
	for path in ingredient_paths:
		_flying.append(_sprite(path, 0.23, Vector3.ZERO, false, _parts))
	var camera: = get_viewport().get_camera_3d()
	_rig = camera.get_parent() if camera != null else null
	if _rig != null and _rig.has_method("focus_fixed"):
		_rig.focus_fixed(global_position, _rig._base_dist() * 0.92)
	_sound("ingredients")

func _process(delta: float) -> void :
	if not is_instance_valid(picnic):
		return
	var reason: String = Game.state.cooking_problem()
	if reason == "" and not _has_ingredients():
		reason = "You lack ingredients for an unlocked recipe."
	if not near_pot():
		reason = "Move closer to the pot to cook."
	if reason != _last_reason:
		_last_reason = reason
		_reason.text = reason if reason != "" else "Choose a recipe and berries."
		_cook_button.disabled = reason != ""
	_wait_button.text = picnic.wait_label()
	_wait_button.disabled = not picnic.can_wait()
	menu.set_shown( not owns_menu() and not Game.is_busy() and not picnic.waiting)
	if animating:
		_animation_tick(delta)
	if serving:
		_service_tick(delta)

func _has_ingredients() -> bool:
	for r in Cooking.recipes():
		if Cooking.can_prepare(r, Game.bag, Game.state.breeder_level()):
			return true
	return false

func _animation_tick(delta: float) -> void :
	var prev: = _time
	_time += delta
	for i in _flying.size():
		var s: = _flying[i]
		var t: = clampf((_time - float(i) * 0.14) / 0.42, 0.0, 1.0)
		s.visible = t < 1.0
		s.position = Vector3(lerpf(-0.65, 0, t), 0.95 + sin(t * PI) * 0.5, 0)
	if _time >= 0.8 and prev < 0.8:
		_lid.position = Vector3(0, 1.02, 0)
		_sound("simmer")
	if _time >= 0.8 and _time < 2.7:
		var pulse: = maxf(0.0, sin((_time - 1.8) * 22.0)) if _time >= 1.8 else 0.0
		_lid.position.y = 1.02 + pulse * 0.045
		_lid.rotation.z = sin(_time * 22.0) * 0.025 if _time >= 1.8 else 0.0
		if int(_time * 5) != int(prev * 5):
			_puff(_parts.position + Vector3(0, 1.08, 0), 0.35)
	for beat in [1.85, 2.13, 2.36]:
		if prev < beat and _time >= beat:
			_sound("lid_tick")
	if _time >= 2.85 and prev < 2.85:
		_sound("poff")
		_puff(POT_POS + Vector3(0, 1.05, 0), 0.65)
	if _time >= 2.85:
		var t: = clampf((_time - 2.85) / 0.6, 0.0, 1.0)
		_lid.position = Vector3(0.65 * t, lerpf(1.02, 0.1, t) + sin(t * PI) * 0.6, 0)
		_lid.rotation.z = t * 0.12
	if _time >= 3.45 and prev < 3.45:
		_serve_dish()
	if _time >= DURATION:
		animating = false
		Game.menu_open = false
		_restore_camera()
		Game.breeder_xp_feedback(int(_result.xp), _result.levels)

func _serve_dish() -> void :
	_start_service()
	_puff(Vector3(0, 0.36, 0), 1.25)
	_sound("poff")
	_sound("serve")

func _puff(at: Vector3, metres: float) -> void :
	var fx: = _sprite(ART + "poff/poff_sheet.png", metres * 4.0, at)
	fx.hframes = 4
	fx.vframes = 2
	fx.shaded = false
	fx.render_priority = 2
	var tw: = create_tween()
	for i in 8:
		tw.tween_callback( func(): if is_instance_valid(fx): fx.frame = i)
		tw.tween_interval([0.05, 0.05, 0.07, 0.08, 0.08, 0.08, 0.08, 0.07][i])
	tw.tween_callback(fx.queue_free)

func _start_service() -> void :
	serving = true
	_serve_time = 0.0
	_guests = picnic._out_indices(Game)
	var available: Array[Vector3] = []
	var camera: = get_viewport().get_camera_3d()
	var front: = Vector3.BACK if camera == null else camera.global_basis.z
	front.y = 0
	front = front.normalized()
	var right: = Vector3(front.z, 0, - front.x)
	var width: = 2.15 if _guests.size() > 4 else 1.7
	for k in _guests.size():
		var fraction: = float(k) / float(_guests.size() - 1) if _guests.size() > 1 else 0.5
		var angle: = lerpf( - PI * 0.36, PI * 0.36, fraction)
		available.append(global_position + right * sin(angle) * width + front * (0.7 + cos(angle) * 0.7))
	for i in _guests:
		var c = Game.companions[i]

		var nearest: = 0
		for k in available.size():
			if c.global_position.distance_to(available[k]) < c.global_position.distance_to(available[nearest]):
				nearest = k
		var seat: Vector3 = available.pop_at(nearest)
		_seats[i] = seat
		var bowl_at: = seat - global_position - (seat - global_position).normalized() * 0.45 + Vector3(0, 0.05, 0)
		_bowls[i] = _sprite(ART + "bowl_full.png", 0.36, bowl_at, true)
		c.set_act(CreatureDef.Act.SIT)
		c.sit_stop_distance = 0.04
		c.sit_target = seat

func _service_tick(delta: float) -> void :
	var previous: = _serve_time
	_serve_time += delta
	for i in _guests:
		var c = Game.companions.get(i)
		if not is_instance_valid(c) or _eaten.has(i):
			continue
		if not _arrived.has(i):
			var radial: Vector3 = c.global_position - global_position
			var seat_dir: Vector3 = Vector3(_seats[i]) - global_position
			var angle: = atan2(radial.z, radial.x)
			var turn: = angle_difference(angle, atan2(seat_dir.z, seat_dir.x))

			if absf(turn) > 0.2:
				var next_angle: = angle + clampf(turn, -0.35, 0.35)
				c.sit_target = global_position + Vector3(cos(next_angle), 0, sin(next_angle)) * 1.85
			else:
				c.sit_target = _seats[i]
			var gap: Vector3 = c.global_position - Vector3(_seats[i])
			gap.y = 0
			if gap.length() > 0.06:
				continue
			_arrived[i] = _serve_time
			c.set_act(CreatureDef.Act.CHAT)
			c.facing = (_bowls[i].global_position - c.global_position).normalized()

	if _arrived.size() == _guests.size():
		if _eat_started < 0.0:
			_eat_started = _serve_time
		var elapsed: = _serve_time - _eat_started
		for i in _guests:
			var c = Game.companions.get(i)
			if not is_instance_valid(c) or _eaten.has(i):
				continue
			if elapsed >= EAT_SECONDS:
				_bowls[i].texture = load(ART + "bowl_empty.png")
				_eaten[i] = true
				_meal_heal(i, c)
				_meal_stat_feedback(c, _result.buff.stats)
			elif elapsed == 0.0 or floori(elapsed) > floori(previous - _eat_started):
				c.react_feed()

	if _eaten.size() == _guests.size() and _feedback_count == 0:
		serving = false
		picnic._act_of.clear()


func _meal_heal(i: int, c: Node3D) -> void :
	if i >= Game.party.size():
		return
	var m = Game.party[i]
	var hp: int = Cooking.healed_hp(String(_result.buff.recipe), m.hp, m.max_hp)
	if hp == m.hp:
		return
	m.hp = hp
	if is_instance_valid(c) and c.mon == m:
		c.hp = hp
		c.heal_bounce()

func _meal_stat_feedback(c: Node3D, stats: Dictionary) -> void :
	_feedback_count += 1
	for stat in stats:
		if not is_instance_valid(c) or picnic._ended:
			break
		var amount: = int(stats[stat])
		if amount == 0:
			continue
		var up: = amount > 0
		if up:
			Vfx.stat_up_arrows(c)
		else:
			Vfx.stat_down_arrows(c)
		Audio.play_at("sfx/battle/stat_up" if up else "sfx/battle/stat_down", c.global_position)
		var text: = "%s %s" % [Cooking.STAT_NAMES.get(stat, stat), "UP" if up else "DOWN"]
		Vfx.popup(c.head_pos(0.15), text, Color.WHITE, 0.8, "stat_up" if up else "stat_down", absi(amount), "meal_stat_%d" % c.get_instance_id())
		await get_tree().create_timer(0.95).timeout
	_feedback_count -= 1

func _sound(id: String) -> void :
	var p: = AudioStreamPlayer3D.new()
	p.stream = load("res://assets/audio/sfx/cooking/%s.wav" % id)
	p.bus = "SFX"
	p.volume_db = -8.0
	p.position = POT_POS
	p.max_distance = 15.0
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func _restore_camera() -> void :
	if is_instance_valid(_rig) and _rig.has_method("focus_follow") and not Battle.in_battle and not Game.cutscene and not Transitions.busy():
		_rig.focus_follow(Game.get_player())

func _exit_tree() -> void :
	if is_instance_valid(panel) and panel.visible:
		panel.close()
	if animating:
		Game.menu_open = false
		_restore_camera()
		if Game.get_player() != null and not Game.is_busy():
			Game.get_player().controls_enabled = true
