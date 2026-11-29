extends CanvasLayer






signal finished

const Sprites: = preload("res://scripts/pokemon_sprites.gd")
const LeagueNet: = preload("res://scripts/league/league_net.gd")
const MUSIC: = ["music/hall_of_fame", "music/title"]
const BG: = Color(0.07, 0.05, 0.16)
const GOLD: = Color(1.0, 0.82, 0.36)
const PER_MON: = 2.6
const PER_MON_AUTO: = 0.2

var _team: Array = []
var _root: Control
var _done: = false



static func record(team: Array) -> Dictionary:
	var mons: = []
	for m in team:
		if m != null and not m.egg:
			mons.append(LeagueNet.mon_payload(m))
	var d: = Time.get_datetime_dict_from_system()
	var entry: = {"n": int(Game.flags.get("league_titles", 1)), "trainer": Game.hero_name(), 
		"date": "%04d-%02d-%02d" % [d.year, d.month, d.day], "team": mons, 
		"run": preload("res://scripts/league/league.gd").server_run()}
	var hof: Array = Game.flags.get("hall_of_fame", [])
	hof.append(entry)
	Game.flags["hall_of_fame"] = hof
	var q: Array = Game.flags.get("hof_upload_queue", [])
	q.append(entry)
	Game.flags["hof_upload_queue"] = q
	return entry


func show_team(team: Array) -> void :
	_team = team.filter( func(m): return m != null)
	layer = 64
	add_to_group("touch_menu")
	var bg: = ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	Audio.push_music("hall_of_fame", Audio.resolve(MUSIC), 0.5)
	var vp: = get_viewport().get_visible_rect().size
	_label("HALL OF FAME", Vector2(0, vp.y * 0.06), vp.x, 46, GOLD)
	for m in _team:
		await _card(m, vp)
	await _group(vp)
	Audio.pop_music("hall_of_fame", 1.5)
	finished.emit()


func _card(m, vp: Vector2) -> void :
	var card: = Control.new()
	_root.add_child(card)
	card.modulate.a = 0.0
	var tex: = TextureRect.new()
	tex.texture = Sprites.front(m.species, m.shiny)
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var s: = vp.y * 0.5
	tex.position = Vector2((vp.x - s) * 0.5, vp.y * 0.16)
	tex.size = Vector2(s, s)
	card.add_child(tex)
	var nm: = String(m.nickname) if String(m.nickname) != "" else String(m.species)
	_label(nm.to_upper(), Vector2(0, vp.y * 0.7), vp.x, 40, Color.WHITE, card)
	_label("%s   Lv %d" % [String(m.species).to_upper(), m.level], Vector2(0, vp.y * 0.78), vp.x, 26, GOLD, card)
	_label("OT  %s" % Game.hero_name().to_upper(), Vector2(0, vp.y * 0.84), vp.x, 22, Color(0.8, 0.8, 0.95), card)
	var tw: = create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.35)
	await tw.finished
	Audio.cry(m.species)
	await get_tree().create_timer(PER_MON_AUTO if bool(get_node("/root/Debug").get("auto_dialog")) else PER_MON).timeout
	tw = create_tween()
	tw.tween_property(card, "modulate:a", 0.0, 0.3)
	await tw.finished
	card.queue_free()


func _group(vp: Vector2) -> void :
	var n: int = max(_team.size(), 1)
	var w: = vp.x * 0.86 / n
	var s: float = min(w, vp.y * 0.3)
	for i in _team.size():
		var tex: = TextureRect.new()
		tex.texture = Sprites.front(_team[i].species, _team[i].shiny)
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.position = Vector2(vp.x * 0.07 + w * i + (w - s) * 0.5, vp.y * 0.22)
		tex.size = Vector2(s, s)
		_root.add_child(tex)
	_label("POKéMON LEAGUE CHAMPION", Vector2(0, vp.y * 0.62), vp.x, 34, GOLD)
	_label(Game.hero_name().to_upper(), Vector2(0, vp.y * 0.7), vp.x, 48, Color.WHITE)
	_done = false
	var d: = Time.get_datetime_dict_from_system()
	_label("%04d-%02d-%02d" % [d.year, d.month, d.day], Vector2(0, vp.y * 0.8), vp.x, 22, Color(0.8, 0.8, 0.95))
	var t: = 0.0
	var auto: = bool(get_node("/root/Debug").get("auto_dialog"))
	while not _done and not (auto and t > 1.5):
		await get_tree().process_frame
		t += get_process_delta_time()


func _label(t: String, at: Vector2, w: float, size: int, c: Color, parent: Node = null) -> Label:
	var l: = Label.new()
	l.text = t
	l.position = at
	l.size = Vector2(w, size * 1.6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	(parent if parent else _root).add_child(l)
	return l


func _unhandled_input(e: InputEvent) -> void :
	if _root == null:
		return
	if e.is_action_pressed("pk_ok") or e.is_action_pressed("interact") or e.is_action_pressed("ui_accept") or e.is_action_pressed("confirm"):
		get_viewport().set_input_as_handled()
		_done = true
