class_name BattleSetupScreen
extends Control












signal finished(result: String)

const W: = 1280.0
const H: = 720.0
const RULES_W: = 760.0
const RULES_TOP: = 160.0
const RULES_H: = 480.0
const RULES_PAD_X: = 32.0
const RULES_PAD_TOP: = 26.0
const H2_H: = 38.0
const LAB_W: = 170.0
const COL_X: = 188.0
const COL_W: = 502.0
const CHALLENGE_W: = 640.0
const CHALLENGE_TOP: = 190.0
const CHALLENGE_H: = 334.0
const TRAY_BOTTOM: = 74.0
const TRAY_WAIT_BOTTOM: = 280.0



const BANNER_CY: = 250.0
const BANNER_H: = 150.0
const BANNER_DIGIT: = 128
const BANNER_TEXT: = 56
const SLOT: = 76.0

var net
var battle: OnlineBattle
var peer_name: = "your friend"


var step: = "b1"

var pick_size: = 3

var order: Array = []

var cursor: = 0

var _bar: ClubUi.TopBar
var _ask: ClubUi.Ask
var _hints: PkHintBar
var _layer: Control
var _tray: Tray
var _banner: GoBanner
var _fired: = false
var _alive: = true
var _rebuilt_sig: = ""


func _init() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	UiKit.setup_input()


func _ready() -> void :
	add_child(ClubUi.backdrop())
	_layer = Control.new()
	_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layer)
	_bar = ClubUi.TopBar.new()
	_bar.sub.text = "BATTLE"
	add_child(_bar)
	_ask = ClubUi.Ask.new()
	_ask.visible = false
	add_child(_ask)
	_hints = ClubUi.hint_bar([])
	add_child(_hints)
	_drive()


func _exit_tree() -> void :
	_alive = false





func _drive() -> void :
	while _alive and not _fired:
		if not is_instance_valid(battle):
			break
		var s: String = battle.step
		if s == "settings" or s == "answer" or s == "team":
			await _interact(s)
		elif s == "wait_settings" or s == "wait_team":
			await _wait_screen(s)
		elif s == "go":
			await _countdown()
		else:
			break
	if not _alive or _fired:
		queue_free()
		return
	if is_instance_valid(battle) and not battle.is_done():
		finished.emit("loading")
	queue_free()



func _interact(s: String) -> void :
	step = {"settings": "b1", "answer": "b1g", "team": "b2"}[s]
	_rebuild()
	while _alive and not _fired and is_instance_valid(battle) and battle.step == s:
		await get_tree().process_frame
		if not _alive or not is_instance_valid(battle):
			return
		if _sig() != _rebuilt_sig:
			_rebuild()



func _wait_screen(s: String) -> void :
	step = "b3"
	_rebuild()
	while _alive and not _fired and is_instance_valid(battle) and battle.step == s:
		await get_tree().process_frame



func _countdown() -> void :
	step = "b4"
	_rebuild()
	while _alive and not _fired and is_instance_valid(battle) and battle.step == "go":
		_update_banner()
		await get_tree().process_frame


func _update_banner() -> void :
	if _banner == null or not is_instance_valid(battle):
		return
	var el: float = (Time.get_ticks_msec() - battle.go_at_ms) / 1000.0
	var t: = "3"
	if el >= OnlineBattle.GO_SECS:
		t = "To the Colosseum!"
	elif el >= 1.6:
		t = "1"
	elif el >= 0.8:
		t = "2"
	if t == _banner.text:
		return
	_banner.set_text(t)
	Audio.ui("sfx/ui/confirm" if t == "To the Colosseum!" else "sfx/ui/cursor")


func _sig() -> String:
	if not is_instance_valid(battle):
		return ""
	match step:
		"b1":
			return "b1|%d|%s" % [pick_size, battle.note]
		"b1g":
			return "b1g|%d|%s" % [battle.size, battle.declined]
		"b2":
			return "b2|%s|%d" % [str(order), battle.size]
	return step





func press(id: String) -> void :
	if not _alive or _fired:
		return
	if id.begins_with("size:"):
		pick_size = int(id.substr(5))
		Audio.ui("sfx/ui/cursor")
		_rebuild()
		return
	match id:
		"challenge":
			if battle.step == "settings":
				Audio.ui("sfx/ui/confirm")
				battle.choose_size(pick_size)
		"leave":
			_fire("left")
		"accept":
			if battle.step != "answer":
				return
			if Game.state.healthy_count() < 1:
				Audio.ui("sfx/ui/error")
				return
			Audio.ui("sfx/ui/confirm")
			battle.answer_settings(true)
		"decline":
			if battle.step == "answer":
				Audio.ui("sfx/ui/cancel")
				battle.answer_settings(false)
		"ready":
			if battle.step == "team" and not order.is_empty():
				Audio.ui("sfx/ui/confirm")
				battle.choose_team(order.duplicate())
		"change":
			if battle.step == "wait_team":
				Audio.ui("sfx/ui/cancel")
				battle.unready()
		"clear":
			if battle.step == "team":
				order.clear()
				cursor = 0
				Audio.ui("sfx/ui/cancel")
				_rebuild()
		_:
			if id.begins_with("card:"):
				_toggle(int(id.substr(5)))



func _toggle(i: int) -> void :
	if battle.step != "team" or i < 0 or i >= Game.party.size():
		return
	if Game.party[i].hp <= 0:
		Audio.ui("sfx/ui/cancel")
		return
	var k: int = order.find(i)
	if k >= 0:
		order.remove_at(k)
		Audio.ui("sfx/ui/cancel")
	elif order.size() < battle.size:
		order.append(i)
		Audio.ui("sfx/ui/cursor")
	else:
		Audio.ui("sfx/ui/cancel")
		return
	_rebuild()


func _fire(result: String) -> void :
	if _fired:
		return
	_fired = true
	finished.emit(result)


func _unhandled_input(e: InputEvent) -> void :
	if not visible or not _alive:
		return
	var used: = true
	match step:
		"b1":
			if e.is_action_pressed("pk_left"):
				_size_move(-1)
			elif e.is_action_pressed("pk_right"):
				_size_move(1)
			elif e.is_action_pressed("pk_ok"):
				press("challenge")
			elif e.is_action_pressed("pk_back"):
				press("leave")
			else:
				used = false
		"b1g":
			if e.is_action_pressed("pk_ok"):
				press("accept")
			elif e.is_action_pressed("pk_back"):
				press("decline")
			else:
				used = false
		"b2":
			if e.is_action_pressed("pk_left"):
				_move(-1, 0)
			elif e.is_action_pressed("pk_right"):
				_move(1, 0)
			elif e.is_action_pressed("pk_up"):
				_move(0, -1)
			elif e.is_action_pressed("pk_down"):
				_move(0, 1)
			elif e.is_action_pressed("pk_ok"):
				_toggle(cursor)
			elif e.is_action_pressed("pk_start") or e.is_action_pressed("pk_alt"):
				press("ready")
			elif e.is_action_pressed("pk_back"):
				press("clear")
			else:
				used = false
		"b3":
			if e.is_action_pressed("pk_back"):
				press("change")
			else:
				used = false
		_:
			used = false
	if used:
		get_viewport().set_input_as_handled()


func _size_move(d: int) -> void :
	var n: = clampi(pick_size + d, 1, 6)
	if n == pick_size:
		return
	pick_size = n
	Audio.ui("sfx/ui/cursor")
	_rebuild()


func _move(dx: int, dy: int) -> void :
	var n: = Game.party.size()
	if n == 0:
		return
	var col: = cursor % 3
	var row: = cursor / 3
	if dx != 0:
		col = wrapi(col + dx, 0, 3)
		row = mini(row, (n - 1) / 3)
	elif dy != 0:
		var rows: = (n + 2) / 3
		row = wrapi(row + dy, 0, rows)
	var i: = mini(row * 3 + col, n - 1)
	if i != cursor:
		cursor = i
		Audio.ui("sfx/ui/cursor")
		_rebuild()




func _rebuild() -> void :
	if not is_instance_valid(battle):
		return
	_clear()
	_bar.visible = true
	_ask.visible = false
	_hints.visible = true
	match step:
		"b1":
			_build_rules()
		"b1g":
			_build_challenge()
		"b2":
			_build_team()
		"b3":
			_build_wait()
		"b4":
			_build_go()
	_bar.set_peer(_peer_text(), _peer_ok())
	_hints.set_hints(_hints_for())
	_place_hints()
	_rebuilt_sig = _sig()


func _clear() -> void :
	for c in _layer.get_children():
		_layer.remove_child(c)
		c.queue_free()
	_tray = null


	if _banner != null and is_instance_valid(_banner):
		remove_child(_banner)
		_banner.queue_free()
	_banner = null


func _peer_text() -> String:
	match step:
		"b2":
			return "%s is choosing…" % peer_name
		"b3":
			return "%s is choosing…" % peer_name if battle.step == "wait_team"\
			else "Waiting for %s…" % peer_name
		"b4":
			return "%s is ready!" % peer_name
	return "Connected to %s" % peer_name


func _peer_ok() -> bool:
	return step == "b1" or step == "b1g" or step == "b4"


func _hints_for() -> Array:
	match step:
		"b1":
			return [["←→", "Team size"], ["pk_ok", "Send challenge"], ["pk_back", "Leave"]]
		"b1g":
			return [["pk_ok", "Accept"], ["pk_back", "Decline"]]
		"b2":
			return [["pk_ok", "Add / remove"], ["pk_start", "Ready"], ["pk_alt", "Ready"], 
				["pk_back", "Clear"]]
		"b3":
			return [["pk_back", "Change team"]] if battle.step == "wait_team" else []
		"b4":
			return [["", "Get ready…"]]
	return []


func _place_hints() -> void :
	_hints.custom_minimum_size = _hints.get_combined_minimum_size()
	_hints.size = _hints.custom_minimum_size
	_hints.position = Vector2((W - _hints.size.x) * 0.5, 
		H - ClubUi.HINT_BOTTOM - _hints.size.y)




func _build_rules() -> void :
	var ch: = ClubUi.ClubButton.new()
	ch.setup("CHALLENGE", "pk_ok", true)
	ch.pressed.connect( func() -> void : press("challenge"))
	var lv: = ClubUi.ClubButton.new()
	lv.setup("LEAVE", "pk_back")
	lv.pressed.connect( func() -> void : press("leave"))
	var foot_h: = maxf(54.0, maxf(ch.size.y, lv.size.y))
	var win: = Frame.new()
	win.position = Vector2((W - RULES_W) * 0.5, RULES_TOP)
	win.size = Vector2(RULES_W, RULES_H)
	_layer.add_child(win)
	var cx: = 3.0 + RULES_PAD_X
	var cw: = RULES_W - 2.0 * cx
	var y: = 3.0 + RULES_PAD_TOP
	var h2: = ClubUi.label("Battle rules", 32, UiKit.INK, UiKit.title_font())
	h2.position = Vector2(cx, y)
	h2.size = Vector2(cw, H2_H)
	win.add_child(h2)
	y += H2_H + 18.0
	y = _rule_row(win, y, cx, cw, "TEAM SIZE", _size_chips(), 82.0, false)
	y = _rule_row(win, y, cx, cw, "ARENA", _locked_chip("arena", "Colosseum", "more arenas later"), 104.0, true)
	y = _rule_row(win, y, cx, cw, "WEATHER", _locked_chip("sun", "Sunny", "more weather later"), 104.0, true)
	y += 22.0
	var foot: = Control.new()
	foot.position = Vector2(cx, y)
	foot.size = Vector2(cw, foot_h)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(foot)
	var small: = ClubUi.label("Up to %d POKéMON each. Each trainer may\nbring fewer." % pick_size, 
		15, UiKit.DIM)
	small.position = Vector2.ZERO
	small.size = Vector2(230, foot_h)
	small.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(small)
	foot.add_child(ch)
	ch.position = Vector2(cw - ch.size.x, (foot_h - ch.size.y) * 0.5)
	foot.add_child(lv)
	lv.position = Vector2(cw - ch.size.x - 12.0 - lv.size.x, (foot_h - lv.size.y) * 0.5)
	win.size = Vector2(RULES_W, y + foot_h + 3.0 + RULES_PAD_TOP)
	if battle.note != "":
		var nl: = ClubUi.label(battle.note, 18, UiKit.RED, UiKit.body_font(), true)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.position = Vector2(0, 126)
		nl.size = Vector2(W, 24)
		_layer.add_child(nl)


func _rule_row(win: Control, y: float, cx: float, cw: float, lab: String, 
		content: Control, h: float, draw_top: bool) -> float:
	var row: = RuleRow.new()
	row.draw_top = draw_top
	row.position = Vector2(cx, y)
	row.size = Vector2(cw, h)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(row)
	var l: = ClubUi.label(lab, 15, UiKit.DIM)
	l.position = Vector2(0, (h - 20.0) * 0.5)
	l.size = Vector2(LAB_W, 20)
	row.add_child(l)
	content.position = Vector2(COL_X, 12.0 + (2.0 if draw_top else 0.0))
	row.add_child(content)
	return y + h


func _size_chips() -> Control:
	var box: = Control.new()
	box.custom_minimum_size = Vector2(0, 58)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 6:
		var n: = i + 1
		var c: = Chip.new()
		c.setup(str(n), "size:%d" % n, n == pick_size)
		c.position = Vector2(i * 68.0, 0)
		c.pressed.connect(_on_chip.bind(c.chip_id))
		box.add_child(c)
	return box


func _locked_chip(icon: String, text: String, lock: String) -> Control:
	var box: = Control.new()
	box.custom_minimum_size = Vector2(COL_W, 78)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c: = Chip.new()
	c.setup_wide(text, icon, COL_W)
	box.add_child(c)
	var l: = ClubUi.label(lock, 12, UiKit.DIM)
	l.position = Vector2(10, 58)
	l.size = Vector2(300, 20)
	box.add_child(l)
	return box


func _on_chip(id: String) -> void :
	press(id)




func _build_challenge() -> void :
	var win: = Frame.new()
	win.position = Vector2((W - CHALLENGE_W) * 0.5, CHALLENGE_TOP)
	win.size = Vector2(CHALLENGE_W, CHALLENGE_H)
	_layer.add_child(win)
	var cx: = 3.0 + 32.0
	var cw: = CHALLENGE_W - 2.0 * cx
	var y: = 3.0 + 28.0
	var disc: = TrainerDisc.new()
	disc.set_initial(peer_name.substr(0, 1).to_upper())
	disc.position = Vector2(cx + (cw - 96.0) * 0.5, y)
	win.add_child(disc)
	y += 96.0 + 6.0
	var h2: = ClubUi.label("%s challenges you!" % peer_name, 34, UiKit.INK, UiKit.title_font())
	h2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h2.position = Vector2(cx, y)
	h2.size = Vector2(cw, 46)
	win.add_child(h2)
	y += 46.0 + 14.0
	var facts: = Control.new()
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fx: = 0.0
	for spec in [["Up to %d POKéMON" % battle.size, ""], ["Colosseum", "arena"], ["Sunny", "sun"]]:
		var p: = FactPill.new()
		p.setup(String(spec[0]), String(spec[1]))
		p.position = Vector2(fx, 0)
		facts.add_child(p)
		fx += p.size.x + 10.0
	facts.size = Vector2(fx - 10.0, 32.0)
	facts.position = Vector2(cx + (cw - facts.size.x) * 0.5, y)
	win.add_child(facts)
	y += 32.0 + 24.0
	var dec: = ClubUi.ClubButton.new()
	dec.setup("DECLINE", "pk_back")
	dec.pressed.connect( func() -> void : press("decline"))
	var acc: = ClubUi.ClubButton.new()
	acc.setup("ACCEPT", "pk_ok", true)
	acc.disabled = Game.state.healthy_count() < 1
	acc.pressed.connect( func() -> void : press("accept"))
	var btns: = Control.new()
	btns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dec.position = Vector2.ZERO
	btns.add_child(dec)
	acc.position = Vector2(dec.size.x + 14.0, 0)
	btns.add_child(acc)
	btns.size = Vector2(dec.size.x + 14.0 + acc.size.x, maxf(dec.size.y, acc.size.y))
	btns.position = Vector2(cx + (cw - btns.size.x) * 0.5, y)
	win.add_child(btns)
	y += btns.size.y + 28.0 + 3.0
	win.size = Vector2(CHALLENGE_W, y)
	if battle.declined:
		var n: = ClubUi.label("Waiting for %s to send new rules…" % peer_name, 15, UiKit.DIM)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.position = Vector2(cx, y - 20.0)
		n.size = Vector2(cw, 20)
		win.add_child(n)
	elif acc.disabled:
		var n: = ClubUi.label("You have no healthy POKéMON.", 15, UiKit.RED)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.position = Vector2(cx, y - 20.0)
		n.size = Vector2(cw, 20)
		win.add_child(n)




func _build_team() -> void :
	_ask.visible = true
	_ask.set_text("Choose your team", 
		"Pick in battle order · up to %d · pick again to remove" % battle.size)
	for i in Game.party.size():
		var card: = ClubUi.MonCard.new()
		card.setup(Game.party[i], i)
		card.base_pos = ClubUi.grid_pos(i)
		var k: int = order.find(i)
		card.selected = k >= 0
		card.cursor = i == cursor and k < 0
		card.off = Game.party[i].hp <= 0
		card.dimmed = k < 0 and order.size() >= battle.size
		card.set_badge(k + 1 if k >= 0 else 0)
		card.apply()
		card.tapped.connect(_toggle)
		_layer.add_child(card)
	_tray = Tray.new()
	_tray.pressed.connect(press)
	_tray.set_content(order.size(), " / %d" % battle.size, 
		"You can bring fewer." if order.size() < battle.size else "Team full.", 
		_species_list(order), battle.size, 
		{"id": "ready", "label": "READY", "action": "pk_start", "primary": true, 
			"disabled": order.is_empty()}, false)
	_layer.add_child(_tray)
	_tray.place(TRAY_BOTTOM)




func _build_wait() -> void :
	_ask.visible = true
	if battle.step == "wait_team":
		_ask.set_text("Team locked in", 
			"Waiting for %s to pick their team. You'll meet their POKéMON in battle." % peer_name)
		_tray = Tray.new()
		_tray.pressed.connect(press)
		_tray.set_content(order.size(), " POKéMON", "in this order", 
			_species_list(order), order.size(), 
			{"id": "change", "label": "CHANGE", "action": "pk_back"})
		_layer.add_child(_tray)
		_tray.place(TRAY_WAIT_BOTTOM)
	elif battle.role == "host":
		_ask.set_text("Challenge sent", "Waiting for %s to accept." % peer_name)
	else:
		_ask.set_text("Waiting for %s…" % peer_name, "Waiting for the host to send the rules.")


func _build_go() -> void :
	_ask.visible = true
	_ask.set_text("Both trainers are ready!", "Heading to the Colosseum…")
	_tray = Tray.new()
	_tray.set_content(order.size(), " POKéMON", "in this order", 
		_species_list(order), order.size(), {})
	_layer.add_child(_tray)
	_tray.place(TRAY_WAIT_BOTTOM)
	_banner = GoBanner.new()
	_banner.position = Vector2(0, BANNER_CY - BANNER_H * 0.5)
	add_child(_banner)


func _species_list(slots: Array) -> Array:
	var out: Array = []
	for i in slots:
		out.append([String(Game.party[int(i)].species), bool(Game.party[int(i)].shiny)])
	return out





class Frame extends Control:
	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void :
		var sb: = UiKit.window_box()
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))



class RuleRow extends Control:
	var draw_top: = true
	func _draw() -> void :
		if draw_top:
			draw_rect(Rect2(0, 0, size.x, 2), Color("eceee8"))



class Chip extends Control:
	signal pressed

	var chip_id: = ""
	var text: = ""
	var on: = false
	var wide: = false
	var locked: = false
	var icon: = ""

	func setup(t: String, id: String, is_on: = false) -> void :
		text = t
		chip_id = id
		on = is_on
		var f: = UiKit.title_font()
		var w: = maxf(58.0, f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 24.0)
		size = Vector2(w, 58.0)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_STOP
		ClubUi.tapped(self, press)

	func setup_wide(t: String, ic: String, w: float) -> void :
		text = t
		icon = ic
		wide = true
		locked = true
		size = Vector2(w, 58.0)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func press() -> void :
		if locked:
			return
		Audio.ui("sfx/ui/cursor")
		pressed.emit()

	func _draw() -> void :
		var bg: = UiKit.RED if on else (Color("eef0f3") if locked else UiKit.PAPER)
		var border: = UiKit.RIM if locked else UiKit.INK
		draw_style_box(ClubUi.box(bg, border, 3, 12), Rect2(Vector2.ZERO, size))
		var f: = UiKit.title_font()
		if wide:
			var base: = (size.y - f.get_height(22)) * 0.5 + f.get_ascent(22)
			var x: = 21.0
			if icon != "":
				BattleSetupScreen.draw_icon(self, icon, Vector2(x + 11.0, size.y * 0.5))
				x += 32.0
			draw_string(f, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiKit.INK)
			return
		var base2: = (size.y - f.get_height(28)) * 0.5 + f.get_ascent(28)
		draw_string(f, Vector2(0, base2), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, 
			Color.WHITE if on else UiKit.INK)



class Tray extends PanelContainer:
	signal pressed(id: String)

	var _row: HBoxContainer
	var _count: VBoxContainer
	var _slots: HBoxContainer
	var _btns: HBoxContainer

	func _init() -> void :

		var sb: = UiKit.window_box()
		sb.content_margin_left = 25
		sb.content_margin_right = 17
		sb.content_margin_top = 15
		sb.content_margin_bottom = 15
		add_theme_stylebox_override("panel", sb)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_row = HBoxContainer.new()
		_row.add_theme_constant_override("separation", 18)
		add_child(_row)
		_count = VBoxContainer.new()
		_count.custom_minimum_size = Vector2(150, 0)
		_count.add_theme_constant_override("separation", 2)
		_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(_count)
		_slots = HBoxContainer.new()
		_slots.add_theme_constant_override("separation", 10)
		_slots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(_slots)
		_btns = HBoxContainer.new()
		_btns.add_theme_constant_override("separation", 14)
		_btns.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(_btns)

	func set_content(number: int, rest: String, small: String, species: Array, total: int, 
			button: Dictionary, animate: = true) -> void :
		_clear(_count)
		var line: = HBoxContainer.new()
		line.add_theme_constant_override("separation", 0)
		var n: = ClubUi.label(str(number), 30, UiKit.INK, UiKit.title_font())
		line.add_child(n)
		var r: = ClubUi.label(rest, 18, UiKit.INK)
		r.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		line.add_child(r)
		_count.add_child(line)
		_count.add_child(ClubUi.label(small, 13, UiKit.DIM))
		_clear(_slots)
		for s in total:
			var full: bool = s < species.size()
			var sl: = Slot.new()
			sl.setup(s + 1, full, species[s] if full else ["", false], animate)
			_slots.add_child(sl)
		_clear(_btns)
		if not button.is_empty():
			var b: = ClubUi.ClubButton.new()
			b.setup(String(button.get("label", "")), String(button.get("action", "")), 
				bool(button.get("primary", false)))
			b.disabled = bool(button.get("disabled", false))
			var id: = String(button.get("id", ""))
			b.pressed.connect( func() -> void : pressed.emit(id))
			_btns.add_child(b)

	func _clear(c: Node) -> void :
		for ch in c.get_children():
			c.remove_child(ch)
			ch.queue_free()

	func place(bottom: float) -> void :
		size = get_combined_minimum_size()
		position = Vector2((ClubUi.W - size.x) * 0.5, ClubUi.H - bottom - size.y)



class Slot extends Control:
	var number: = 1
	var full: = false
	var _animate: = false

	func setup(n: int, is_full: bool, sp: Array, animate: = false) -> void :
		number = n
		full = is_full
		_animate = animate
		size = Vector2(BattleSetupScreen.SLOT, BattleSetupScreen.SLOT)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if full and String(sp[0]) != "":
			var spr: = ClubUi.AnimSprite.new()
			spr.animate = _animate
			spr.position = Vector2(7, 7)
			spr.size = Vector2(62, 62)
			spr.set_species(String(sp[0]), bool(sp[1]))
			add_child(spr)

	func _draw() -> void :
		var f: = UiKit.title_font()
		if full:
			draw_style_box(ClubUi.box(UiKit.RED_SOFT, UiKit.INK, 3, 12), Rect2(Vector2.ZERO, size))
			draw_circle(Vector2(4, 4), 14.0, UiKit.RED)
			draw_arc(Vector2(4, 4), 13.0, 0.0, TAU, 24, UiKit.INK, 2.0, true)
			var base: = 4.0 - f.get_height(16) * 0.5 + f.get_ascent(16)
			draw_string(f, Vector2(4 - 14.0, base), str(number), HORIZONTAL_ALIGNMENT_CENTER, 
				28.0, 16, Color.WHITE)
			return
		var faint: = Color(40.0 / 255.0, 48.0 / 255.0, 64.0 / 255.0, 0.3)
		BattleSetupScreen.dashed_round_rect(self, Rect2(Vector2.ZERO, size), 12.0, faint, 3.0)
		var base2: = (size.y - f.get_height(26)) * 0.5 + f.get_ascent(26)
		draw_string(f, Vector2(0, base2), str(number), HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, faint)



class TrainerDisc extends Control:
	var letter: = "?"

	func _init() -> void :
		size = Vector2(96, 96)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_initial(l: String) -> void :
		letter = l if l != "" else "?"
		queue_redraw()

	func _draw() -> void :
		var c: = Vector2(48, 48)
		draw_circle(c, 46.5, Color("eef0f3"))
		draw_arc(c, 46.5, 0.0, TAU, 48, UiKit.INK, 3.0, true)
		var f: = UiKit.title_font()
		var base: = c.y - f.get_height(40) * 0.5 + f.get_ascent(40)
		draw_string(f, Vector2(0, base), letter, HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, UiKit.INK)



class FactPill extends Control:
	var text: = ""
	var icon: = ""

	func setup(t: String, ic: = "") -> void :
		text = t
		icon = ic
		var f: = UiKit.body_font()
		var w: = 28.0 + f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		if ic != "":
			w += 28.0
		size = Vector2(ceilf(w), 32)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void :
		draw_style_box(ClubUi.box(Color("eef0f3"), Color.TRANSPARENT, 0, 16), 
			Rect2(Vector2.ZERO, size))
		var f: = UiKit.body_font()
		var base: = (size.y - f.get_height(16)) * 0.5 + f.get_ascent(16)
		var x: = 14.0
		if icon != "":
			BattleSetupScreen.draw_icon(self, icon, Vector2(x + 10.0, size.y * 0.5))
			x += 28.0
		draw_string(f, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.INK)




class GoBanner extends Control:
	var text: = ""
	var font_size: = BattleSetupScreen.BANNER_DIGIT

	func _init() -> void :
		size = Vector2(ClubUi.W, BattleSetupScreen.BANNER_H)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_text(t: String) -> void :
		text = t
		font_size = BattleSetupScreen.BANNER_TEXT if t.length() > 1 else BattleSetupScreen.BANNER_DIGIT
		queue_redraw()
		pivot_offset = size * 0.5
		scale = Vector2(0.6, 0.6)
		modulate.a = 0.0
		var tw: = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2.ONE, 0.5)
		tw.tween_property(self, "modulate:a", 1.0, 0.5)

	func _draw() -> void :
		var f: = UiKit.title_font()
		var base: = (size.y - f.get_height(font_size)) * 0.5 + f.get_ascent(font_size)
		var shadow: = font_size * 0.0625
		draw_string(f, Vector2(0, base + shadow), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 
			font_size, Color(0, 0, 0, 0.35))
		draw_string(f, Vector2(0, base), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 
			UiKit.PAPER)



static func draw_icon(ci: CanvasItem, kind: String, c: Vector2) -> void :
	if kind == "arena":
		var body: = Color("c8a878")
		var dark: = Color("7a5a3a")
		var w: = 20.0
		var h: = 16.0
		ci.draw_rect(Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h), body, true)
		for k in 3:
			ci.draw_rect(Rect2(c.x - w * 0.5 + w * (0.1 + 0.3 * float(k)), 
				c.y - h * 0.05, w * 0.14, h * 0.45), dark, true)
		ci.draw_rect(Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h * 0.16), dark, true)
	elif kind == "sun":
		var amber: = Color("e8b030")
		ci.draw_circle(c, 5.0, amber)
		for k in 8:
			var a: = TAU * float(k) / 8.0
			ci.draw_line(c + Vector2(cos(a), sin(a)) * 6.5, c + Vector2(cos(a), sin(a)) * 9.0, 
				amber, 2.0)



static func dashed_round_rect(ci: CanvasItem, rect: Rect2, radius: float, color: Color, 
		width: float, dash: = 7.0, gap: = 5.0) -> void :
	var pts: = _round_rect_points(rect, radius, 3.0)
	var n: = pts.size()
	var lens: = PackedFloat32Array()
	var total: = 0.0
	for i in n:
		var l: = pts[i].distance_to(pts[(i + 1) % n])
		lens.append(l)
		total += l
	var s: = 0.0
	while s < total:
		_stroke_range(ci, pts, lens, s, minf(s + dash, total), color, width)
		s += dash + gap


static func _stroke_range(ci: CanvasItem, pts: PackedVector2Array, lens: PackedFloat32Array, 
		s0: float, s1: float, color: Color, width: float) -> void :
	var a: = _point_at(pts, lens, s0)
	var s: = s0 + 3.0
	while s < s1:
		var b: = _point_at(pts, lens, s)
		ci.draw_line(a, b, color, width, true)
		a = b
		s += 3.0
	ci.draw_line(a, _point_at(pts, lens, s1), color, width, true)


static func _point_at(pts: PackedVector2Array, lens: PackedFloat32Array, s: float) -> Vector2:
	var acc: = 0.0
	for i in lens.size():
		if acc + lens[i] >= s:
			var t: = (s - acc) / maxf(lens[i], 0.0001)
			return pts[i].lerp(pts[(i + 1) % pts.size()], clampf(t, 0.0, 1.0))
		acc += lens[i]
	return pts[0]


static func _round_rect_points(rect: Rect2, radius: float, step: float) -> PackedVector2Array:
	var r: = minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var pts: = PackedVector2Array()
	var corners: = [
		[Vector2(rect.end.x - r, rect.position.y + r), - PI * 0.5, 0.0], 
		[Vector2(rect.end.x - r, rect.end.y - r), 0.0, PI * 0.5], 
		[Vector2(rect.position.x + r, rect.end.y - r), PI * 0.5, PI], 
		[Vector2(rect.position.x + r, rect.position.y + r), PI, PI * 1.5], 
	]
	for c in corners:
		var center: Vector2 = c[0]
		var a0: float = c[1]
		var a1: float = c[2]
		var n: = maxi(2, int((a1 - a0) * r / step))
		for k in n + 1:
			var a: = lerpf(a0, a1, float(k) / float(n))
			pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts
