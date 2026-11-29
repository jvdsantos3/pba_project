extends CanvasLayer
















signal step_started(step: String)

const STEPS: = ["move", "jet", "free"]
const MIN_SHOW: = 0.5
const AUTO_DISMISS: = 1.2
const BUBBLE_BOTTOM: = 125.0

var coach: = "Coach"
var practice: = false
var pads: Array = []
var pool_center: = Vector3.ZERO

var step: = ""
var _i: = -1
var _t: = 0.0
var _talking: = false
var _released: = true
var _lines: Array = []
var _line: = 0
var _waiting: = ""
var _bubble: PkWindow
var _body: Label
var _hint: Label
var _started: = false


func _ready() -> void :
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bubble = PkWindow.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	add_child(_bubble)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_bubble.add_child(v)
	var who: = Label.new()
	who.theme_type_variation = "HeaderLabel"
	who.text = coach
	who.add_theme_color_override("font_color", UiKit.BLUE)
	v.add_child(who)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(460, 0)
	_body.add_theme_color_override("font_color", UiKit.INK)
	v.add_child(_body)
	_hint = Label.new()
	_hint.theme_type_variation = "SmallLabel"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_color_override("font_color", UiKit.DIM)
	v.add_child(_hint)
	Game.battle_started.connect(_on_battle_started)
	Game.battle_ended.connect(_on_battle_ended)
	var moves: = get_node_or_null("/root/Moves")
	if moves:
		moves.hit_landed.connect(_on_hit_landed)

	Battle.clear_tut_lock()
	Battle.tut_locked = true
	Battle.tut_hold_foe = true
	Battle.tut_soft_hits = true


func _exit_tree() -> void :
	Battle.clear_tut_lock()
	_clear_override()


func _on_battle_started(_fighter: Node, _wild: Node) -> void :
	_started = true
	_t = -1.6


func _on_battle_ended(_result: String) -> void :
	Battle.clear_tut_lock()
	_clear_override()
	_bubble.visible = false
	set_process(false)



func _clear_override() -> void :
	var moves: = get_node_or_null("/root/Moves")
	if moves != null and moves.damage_override_move != "":
		moves.damage_override = null
		moves.damage_override_target = null
		moves.damage_override_move = ""


func _you() -> Node3D:
	return Battle.partner


func _foe() -> Node3D:
	return Battle.wild


func _pad(i: int) -> Vector3:
	return pads[i].global_position if i < pads.size() and is_instance_valid(pads[i]) else pool_center



func _place(b: Node3D, at: Vector3) -> void :
	if not is_instance_valid(b):
		return
	b.global_position = at
	if b is CharacterBody3D:
		(b as CharacterBody3D).velocity = Vector3.ZERO
	Transitions.reset_interp(b)


func _process(delta: float) -> void :
	if not _started and Battle.in_battle:
		_on_battle_started(null, null)
	if not _started or not Battle.in_battle:
		return
	_t += delta
	if _lab:
		_lab_tick(delta)
		return
	if _i < 0:

		if _t >= 0.0 and is_instance_valid(_you()) and is_instance_valid(_foe()):
			_begin()
		return
	if _talking:
		_process_talk()
		return
	match _waiting:
		"on_pad":
			var y: = _you()
			if is_instance_valid(y) and _on_pad(y, 1):
				_waiting = ""
				_say(["Nice! It springs out at the stone's edge, every time."] if _swimmer() else
					["Nice! See? The hop is automatic: just walk at the next stone.", 
					"Mid-hop, a lot of attacks pass right under you."], _next)
		"out_of_water":
			var y: = _you()
			if is_instance_valid(y) and y.combat.surface() == Water.Surface.GROUND\
			and not y.combat.is_pad_leaping():
				_waiting = ""
				_say(["And you're out! Water is where my GOLDEEN is strongest.", 
					"Don't hang around in it longer than you have to."] + _reach_lines(), _next)




var _lab: = false
var _lab_text: Label
var _lab_rows: Array = []
var _lab_was: = false
var _lab_t0: = 0.0
var _lab_peak: = 0.0
var _lab_row: = {}
var _lab_hit: = false


func _lab_on() -> void :
	_lab = true
	if is_instance_valid(_you()):
		_you().immortal = true
	_lab_text = Label.new()
	_lab_text.position = Vector2(16, 120)
	_lab_text.add_theme_font_size_override("font_size", 18)
	_lab_text.add_theme_color_override("font_color", Color(1, 1, 1))
	_lab_text.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_lab_text.add_theme_constant_override("outline_size", 6)
	add_child(_lab_text)
	_lab_draw()


func _lab_tick(delta: float) -> void :
	var f: = _foe()
	var y: = _you()
	if not is_instance_valid(f) or not is_instance_valid(y):
		return
	y.immortal = true
	var c = f.combat
	var l: bool = c.is_leaping()
	if l and not _lab_was:
		_lab_t0 = 0.0
		_lab_peak = 0.0
		var foe_d: = Vector2(y.global_position.x - c._leap_from.x, y.global_position.z - c._leap_from.z).length()
		var whole: = Vector2(c._leap_land.x - c._leap_from.x, c._leap_land.z - c._leap_from.z).length()
		var beyond: = Vector2(c._leap_land.x - y.global_position.x, c._leap_land.z - y.global_position.z).length()
		_lab_row = {"move": String(c._leap_mv.get("name", c._leap_mv.get("id", "?"))), "to": foe_d, 
			"whole": whole, "beyond": beyond, "possible": bool(c._leap_hit_possible)}
		_lab_hit = false
	if l:
		_lab_t0 += delta
		_lab_peak = maxf(_lab_peak, f.global_position.y - c._leap_from.y)
	if not l and _lab_was and not _lab_row.is_empty():
		_lab_row["t"] = _lab_t0
		_lab_row["h"] = _lab_peak
		_lab_row["hit"] = _lab_hit
		_lab_rows.push_front(_lab_row)
		_lab_rows = _lab_rows.slice(0, 6)
		_lab_row = {}
		_lab_draw()
	_lab_was = l


func _lab_draw() -> void :
	var lines: = ["WATER LAB — your fighter is immortal. GOLDEEN's leaps (newest first):"]
	for r in _lab_rows:
		lines.append("%-11s to you %.1f m · whole %.1f m (past you %.1f) · %.2f s · apex %.2f m · %s" % [
			r.move, r.to, r.whole, r.beyond, r.t, r.h, "HIT" if r.hit else ("miss (out of reach)" if not r.possible else "miss")])
	if _lab_rows.is_empty():
		lines.append("(no leap yet)")
	_lab_text.text = "\n".join(lines)


func _on_pad(b: Node3D, i: int) -> bool:
	var p: = _pad(i)
	return Vector2(b.global_position.x - p.x, b.global_position.z - p.z).length() < 1.3\
	and b.global_position.y > p.y - 0.2


func _begin() -> void :

	var west: = _pad(0)
	var east: = _pad(1)
	_place(_you(), west + Vector3(0, 0.15, 0))
	_place(_foe(), Vector3(east.x + 0.4, -0.5, east.z + 2.4))
	if practice:
		Battle.clear_tut_lock()
		step = "free"
		if Game.flags.get("water_lab", false):
			_lab_on()
		else:
			set_process(false)
		return
	_ground()
	_i = -1
	_next()



func _flyer() -> bool:
	return is_instance_valid(_you()) and _you().combat.can_fly()


func _swimmer() -> bool:
	return is_instance_valid(_you()) and _you().combat.swimmer


func _you_name() -> String:
	return String(_you().mon.display_name) if is_instance_valid(_you()) and _you().mon != null else "your POKéMON"





func _ground(stone: = 0) -> bool:
	var y: = _you()
	if not is_instance_valid(y) or not y.combat.can_fly():
		return false
	var flew: bool = y.combat.flight != Combatant.Flight.GROUNDED
	y.combat.flight = Combatant.Flight.GROUNDED
	y.combat.flight_t = 0.0
	if flew or not (_on_pad(y, 0) or _on_pad(y, 1)):
		_place(y, _pad(stone) + Vector3(0, 0.15, 0))
	return flew


func _next() -> void :
	_i += 1
	if _i >= STEPS.size():
		return
	step = STEPS[_i]
	step_started.emit(step)
	match step:
		"move":
			var lines: = ["This is my GOLDEEN. In the water it's fast, and it strikes from below!"]
			if _flyer():
				lines += ["Your %s can fly: in a real battle it moves freely over the water and the stones." % _you_name(), 
					"For this lesson, though, keep it landed on the stones!"]
			if _swimmer():
				lines += ["First, moving around. %s can't hop, but it swims: dive in and swim at the other stone." % _you_name(), 
					"It springs on by itself once it reaches the edge."]
			else:
				lines += ["First, moving around. Hop onto the other stone!", 
					"Walk straight at it. The hop is automatic, and it only goes where you aim."]
			_say(lines, func():
				Battle.tut_walk = true
				_waiting = "on_pad")
		"jet":
			Battle.tut_walk = false
			_say(["Now watch my GOLDEEN's AQUA JET: it swims at you, then leaps out once you're within reach.", 
				"Here it comes!"], _jet)
		"free":
			Battle.clear_tut_lock()
			_clear_override()
			_say(["That's the whole lesson. Take off whenever you like, and show me what you've got!"] if _flyer()
				else ["That's the whole lesson. Now show me what you've got!"], func(): pass)





func _jet() -> void :
	var f: = _foe()
	var stone: = _pad(1)


	_place(f, Vector3(stone.x, -0.5, stone.z + 2.6))
	_waiting = "hit"
	if not is_instance_valid(f) or not _cast(f, "aqua_jet"):
		_waiting = ""
		_knocked_in()
		return
	get_tree().create_timer(3.5).timeout.connect( func():
		if _waiting == "hit":
			_waiting = ""
			_knocked_in())


func _knocked_in() -> void :
	_clear_override()
	var y: = _you()
	var stone: = _pad(1)
	if _flyer():
		_ground(1)
		_say(["Knocked off a stone, a flying POKéMON just takes off. It never has to swim!", 
			"That's why flyers move so freely around here."] + _reach_lines(), _next)
		return

	if is_instance_valid(y):
		_place(y, Vector3(stone.x, -0.5, stone.z - 2.3))
	_back_in(1.0)
	get_tree().create_timer(0.6).timeout.connect(_after_shove)



func _reach_lines() -> Array:
	if _swimmer():
		return ["Your %s can dive in after my GOLDEEN. In the water, every attack reaches." % _you_name()]
	return ["While GOLDEEN swims in deep water, body attacks like TACKLE can't reach it: \"Out of reach!\"", 
		"Use moves that fly through the air, or strike when it leaps out at you."]


func _after_shove() -> void :
	if _swimmer():
		_say(["Splash! It knocked you in. For %s that's home turf." % _you_name(), 
			"Swim at a stone when you're ready: it springs back on by itself."], func():
				Battle.tut_walk = true
				_waiting = "out_of_water")
		return
	_say(["Splash! It knocked you into the water.", 
		"To climb out, walk towards a stone or the bank. The climb is automatic too.", 
		"In a real battle, a FIRE, GROUND or ROCK POKéMON loses HP every few seconds in the water. Not today!"], 
		func():
			Battle.tut_walk = true
			_waiting = "out_of_water")




func _back_in(side: float) -> void :
	var mid: = (_pad(0) + _pad(1)) * 0.5
	_place(_foe(), Vector3(mid.x, -0.5, mid.z + side * 2.2))




const SCRIPTED_HIT: = 0.12
func _cast(f: Node3D, id: String) -> bool:
	var moves: = get_node_or_null("/root/Moves")
	if moves == null:
		return false
	var y: = _you()
	if Battle.tut_soft_hits and is_instance_valid(y):
		moves.damage_override = maxi(1, int(round(y.max_hp * SCRIPTED_HIT)))
		moves.damage_override_target = y
		moves.damage_override_move = id
	f.combat.move_cd.erase(id)
	f.combat.gcd_t = 0.0
	return moves.use(f, id)


func _on_hit_landed(user: Node, _target: Node, _info: Dictionary) -> void :
	if _lab and user == _foe():
		_lab_hit = true
	if _waiting == "hit" and user == _foe():
		_waiting = ""
		get_tree().create_timer(0.25).timeout.connect(_knocked_in)



var _then: Callable


func _say(lines: Array, then: Callable) -> void :
	_lines = lines
	_line = 0
	_then = then
	_talking = true
	_released = not _dismiss_held()
	_show_line()


func _show_line() -> void :
	_body.text = String(_lines[_line])
	_hint.text = "▶ OK"
	_bubble.visible = true
	_bubble.reset_size()
	var vp: = get_viewport().get_visible_rect().size
	var sz: = _bubble.get_combined_minimum_size()
	_bubble.size = Vector2(maxf(sz.x, 500.0), sz.y)

	_bubble.position = Vector2(vp.x * 0.5 - _bubble.size.x * 0.5, vp.y - _bubble.size.y - BUBBLE_BOTTOM)
	_line_t = 0.0


var _line_t: = 0.0


func _process_talk() -> void :
	_line_t += get_process_delta_time()
	if not _released:
		_released = not _dismiss_held()
		return
	var go: = _line_t >= MIN_SHOW and _dismiss_pressed()
	if go or (Debug.auto_dialog and _line_t >= AUTO_DISMISS):
		_released = false
		_line += 1
		if _line < _lines.size():
			_show_line()
			return
		_talking = false
		var cb: = _then
		_then = Callable()
		if cb.is_valid():
			cb.call()

		_bubble.visible = not _talking and (_waiting == "on_pad" or _waiting == "out_of_water") or _talking
		_hint.text = "▶ OK" if _talking else ""


func _dismiss_pressed() -> bool:
	return Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("pk_ok") or Input.is_action_just_pressed("confirm")\
	or Input.is_action_just_pressed("ui_accept")


func _dismiss_held() -> bool:
	return Input.is_action_pressed("interact") or Input.is_action_pressed("pk_ok") or Input.is_action_pressed("confirm")\
	or Input.is_action_pressed("ui_accept")
