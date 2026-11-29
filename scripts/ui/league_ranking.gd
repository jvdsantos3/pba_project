extends CanvasLayer










signal closed

const ART: = "res://assets/ui/league_ranking.png"
const ART_SIZE: = Vector2(1536, 1024)
const LeagueNet: = preload("res://scripts/league/league_net.gd")
const TYPES: = ["offline", "online"]
const TAB_LABELS: = ["INDIGO LEAGUE", "MASTERS CUP"]
const GOLD: = Color(1.0, 0.84, 0.42)
const DIM: = Color(0.62, 0.58, 0.78)
const WHITE: = Color(1, 1, 1)
const ME: = Color(0.6, 1.0, 0.7)

const TABS: = [Rect2(364, 186, 382, 49), Rect2(791, 186, 380, 49)]
const ROW_Y: = [270, 325, 381, 436, 490, 544, 599, 652, 706, 759]
const ROW_H: = 39.0
const OWN_Y: = 848.0
const COL_RANK: = Rect2(107, 0, 57, 0)
const COL_NAME: = Rect2(186, 0, 790, 0)
const COL_SCORE: = Rect2(1005, 0, 200, 0)
const COL_TIME: = Rect2(1223, 0, 216, 0)
const STATUS_Y: = 238.0
const LIFT: = 3.0

var _tab: = 0
var _scale: = 1.0
var _origin: = Vector2.ZERO
var _layer_text: Control
var _tab_labels: Array[Label] = []
var _cache: = {}
var _busy: = false
var focus: = {}
var _played: = false


func _ready() -> void :
	layer = maxi(layer, 60)
	add_to_group("touch_menu")
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var vp: = get_viewport().get_visible_rect().size
	_scale = min(vp.x * 0.96 / ART_SIZE.x, vp.y * 0.96 / ART_SIZE.y)
	_origin = (vp - ART_SIZE * _scale) * 0.5
	var art: = TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.texture = load(ART)
	art.position = _origin
	art.size = ART_SIZE * _scale
	add_child(art)
	for i in TABS.size():
		_tab_labels.append(_text(TAB_LABELS[i], TABS[i], 30, DIM, HORIZONTAL_ALIGNMENT_CENTER, self))
	_layer_text = Control.new()
	add_child(_layer_text)
	_show(maxi(TYPES.find(String(focus.get("type", "offline"))), 0))


func _show(tab: int) -> void :
	_tab = tab
	for i in _tab_labels.size():
		_tab_labels[i].add_theme_color_override("font_color", GOLD if i == _tab else DIM)
	for c in _layer_text.get_children():
		c.queue_free()
	var type: String = TYPES[_tab]
	if not _cache.has(type):
		_status("Loading...")
		if _busy:
			return
		_busy = true
		var reply: Dictionary = await LeagueNet.board(type)
		_busy = false
		if not is_inside_tree():
			return
		_cache[type] = reply
		if _tab != tab:
			_show(_tab)
			return
		for c in _layer_text.get_children():
			c.queue_free()
	_fill(_cache[type])


func _fill(reply: Dictionary) -> void :
	if int(reply.get("_status", 0)) != 200:
		_status("Can't reach the POKéMON LEAGUE network right now.")
		return
	var entries: Array = reply.get("entries", [])
	if not focus.is_empty() and not _played and String(focus.get("type", "")) == TYPES[_tab]:
		_played = true
		_status_line(reply, entries)
		_insert(entries)
		return
	for i in mini(entries.size(), ROW_Y.size()):
		_row(entries[i], float(ROW_Y[i]), false)
	var personal = reply.get("personal")
	if personal is Dictionary:
		var mine: Dictionary = personal.duplicate()
		mine["name"] = BattleTower.public_name()
		_row(mine, OWN_Y, true)
	else:
		var how: = "Win the INDIGO LEAGUE this week to enter this ranking!" if _tab == 0\
		else "Win the MASTERS CUP this week to enter this ranking!"
		_text(how, Rect2(COL_NAME.position.x, OWN_Y - LIFT, COL_NAME.size.x, ROW_H), 20, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	_status_line(reply, entries)


func _status_line(reply: Dictionary, entries: Array) -> void :
	var days: = int(ceil((float(reply.get("resets_at", 0)) - Time.get_unix_time_from_system()) / 86400.0))
	var what: = "No titles this week yet." if entries.is_empty() and focus.is_empty() else "Week of %s" % String(reply.get("week", ""))
	_status("%s   ·   New week in %d day%s" % [what, maxi(days, 0), "" if days == 1 else "s"])



func _row(e: Dictionary, y: float, own: bool) -> Control:
	var row: = Control.new()
	_layer_text.add_child(row)
	var c: = ME if own else WHITE
	y -= LIFT
	var rk: = _text(str(int(e.get("rank", 0))), Rect2(COL_RANK.position.x, y, COL_RANK.size.x, ROW_H), 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER, row)
	row.set_meta("rank_label", rk)
	_text(String(e.get("name", "Trainer")) + ("  (you)" if own else ""), Rect2(COL_NAME.position.x, y, COL_NAME.size.x, ROW_H), 22, c, HORIZONTAL_ALIGNMENT_LEFT, row)
	_text("%.1f" % float(e.get("score", 0)), Rect2(COL_SCORE.position.x, y, COL_SCORE.size.x, ROW_H), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER, row)
	_text(time_text(int(e.get("time_ms", 0))), Rect2(COL_TIME.position.x, y, COL_TIME.size.x, ROW_H), 21, c, HORIZONTAL_ALIGNMENT_CENTER, row)
	return row



func _insert(entries: Array) -> void :
	var me: = String(focus.get("player_id", ""))
	var others: = entries.filter( func(e): return String(e.get("player_id", "")) != me)
	var k: = maxi(int(focus.get("rank", 1)), 1)
	var rows: Array[Control] = []
	for i in mini(others.size(), ROW_Y.size()):
		var e: Dictionary = (others[i] as Dictionary).duplicate()
		e["rank"] = i + 1
		rows.append(_row(e, float(ROW_Y[i]), false))
	var mine: = {"name": focus.get("name", "You"), "score": focus.get("score", 0), "time_ms": focus.get("time_ms", 0), "rank": k}
	var own_row: = _row(mine, OWN_Y, true)
	own_row.modulate.a = 0.0
	await get_tree().create_timer(0.7 if not _auto() else 0.01).timeout
	if not is_inside_tree():
		return
	var step: = (float(ROW_Y[1]) - float(ROW_Y[0])) * _scale
	var vp: = get_viewport().get_visible_rect().size
	if k <= ROW_Y.size():

		var tw: = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		for i in range(k - 1, rows.size()):
			tw.tween_property(rows[i], "position:y", step, 0.45)
			(rows[i].get_meta("rank_label") as Label).text = str(i + 2)
			if i == ROW_Y.size() - 1:
				tw.tween_property(rows[i], "modulate:a", 0.0, 0.45)
		if rows.size() >= k:
			Audio.play("sfx/battle/bars_slide", -4.0)
			await tw.finished
		else:
			tw.kill()
		var slot: = _glow(float(ROW_Y[k - 1]))
		var row: = _row(mine, float(ROW_Y[k - 1]), true)
		await _fly_in(row, vp.x)
		_pulse(slot)
	else:
		var slot: = _glow(OWN_Y)
		var rl: = own_row.get_meta("rank_label") as Label
		own_row.position.x = vp.x
		own_row.modulate.a = 1.0
		await _fly_in(own_row, vp.x)
		var t: = 0.0
		var from: = k + 40
		while t < 1.0 and not _auto():
			await get_tree().process_frame
			t += get_process_delta_time()
			rl.text = str(int(lerpf(from, k, ease(minf(t, 1.0), 0.3))))
			Audio.ui("sfx/ui/text_blip")
		rl.text = str(k)
		_pulse(slot)
		return
	own_row.position.x = vp.x
	own_row.modulate.a = 1.0
	await _fly_in(own_row, vp.x)


func _fly_in(row: Control, from_x: float) -> void :
	row.position.x = from_x
	Audio.play("sfx/evolution/evo_flash", -8.0)
	var tw: = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(row, "position:x", 0.0, 0.5 if not _auto() else 0.01)
	await tw.finished



func _glow(y: float) -> ColorRect:
	var g: = ColorRect.new()
	g.color = Color(GOLD, 0.0)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.position = _origin + Vector2(COL_RANK.position.x - 6, y - 4) * _scale
	g.size = Vector2(COL_TIME.end.x - COL_RANK.position.x + 12, ROW_H + 8) * _scale
	_layer_text.add_child(g)
	_layer_text.move_child(g, 0)
	return g


func _pulse(g: ColorRect) -> void :
	var tw: = create_tween()
	tw.tween_property(g, "color:a", 0.55, 0.15)
	tw.tween_property(g, "color:a", 0.18, 0.5)
	var loop: = create_tween().set_loops()
	loop.tween_property(g, "color:a", 0.32, 0.7)
	loop.tween_property(g, "color:a", 0.14, 0.7)


func _auto() -> bool:
	return bool(get_node("/root/Debug").get("auto_dialog"))



static func time_text(ms: int) -> String:
	var s: = ms / 1000
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]


func _status(t: String) -> void :
	_text(t, Rect2(COL_NAME.position.x, STATUS_Y - 1, COL_NAME.size.x, 30), 15, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	_text("SCORE", Rect2(COL_SCORE.position.x, STATUS_Y - 1, COL_SCORE.size.x, 30), 15, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_text("TIME", Rect2(COL_TIME.position.x, STATUS_Y - 1, COL_TIME.size.x, 30), 15, DIM, HORIZONTAL_ALIGNMENT_CENTER)



func _text(t: String, r: Rect2, size: int, col: Color, align: int, parent: Node = null) -> Label:
	var l: = Label.new()
	l.text = t
	l.position = _origin + r.position * _scale
	l.size = r.size * _scale
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.add_theme_font_size_override("font_size", int(size * _scale * 1.4))
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 5)
	(parent if parent else _layer_text).add_child(l)
	return l



func _input(e: InputEvent) -> void :
	var at: = Vector2(-1, -1)
	if e is InputEventScreenTouch and e.pressed:
		at = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		at = e.position
	if at.x < 0:
		return
	for i in TABS.size():
		var r: Rect2 = TABS[i]
		if Rect2(_origin + r.position * _scale, r.size * _scale).has_point(at):
			get_viewport().set_input_as_handled()
			if i != _tab:
				Audio.ui("sfx/ui/cursor")
				_show(i)
			return


func _unhandled_input(e: InputEvent) -> void :
	if e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right") or e.is_action_pressed("move_left")\
	or e.is_action_pressed("move_right") or e.is_action_pressed("pk_left") or e.is_action_pressed("pk_right"):
		get_viewport().set_input_as_handled()
		_show(1 - _tab)
	elif e.is_action_pressed("pk_ok") or e.is_action_pressed("pk_back") or e.is_action_pressed("interact") or e.is_action_pressed("ui_accept") or e.is_action_pressed("confirm")\
	or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
		queue_free()
