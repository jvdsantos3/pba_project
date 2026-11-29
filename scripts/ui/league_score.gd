extends CanvasLayer







signal finished

const GOLD: = Color(1.0, 0.82, 0.36)
const PALE: = Color(0.82, 0.8, 0.95)
const BG: = Color(0.06, 0.04, 0.15)
const ROUNDS: = ["ROUND OF 16", "QUARTER-FINAL", "SEMI-FINAL", "FINAL"]

var _vp: = Vector2.ZERO
var _root: Control
var _rays: Node2D
var _ray_speed: = 0.15
var _done: = false
var _auto: = false


func _ready() -> void :
	layer = 66
	add_to_group("touch_menu")
	_vp = get_viewport().get_visible_rect().size
	_auto = bool(get_node("/root/Debug").get("auto_dialog"))
	var bg: = ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_rays = Node2D.new()
	_rays.position = _vp * Vector2(0.5, 0.62)
	add_child(_rays)
	for i in 14:
		var w: = Polygon2D.new()
		var a: = TAU * i / 14.0
		var r: = _vp.length()
		w.polygon = PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - 0.09) * r, Vector2.from_angle(a + 0.09) * r])
		w.color = Color(GOLD, 0.05)
		_rays.add_child(w)
	_root = Control.new()
	_root.size = _vp
	add_child(_root)


func _process(delta: float) -> void :
	if _rays:
		_rays.rotation += delta * _ray_speed



func show_score(reply: Dictionary, opponents: Array, cup: bool) -> void :
	var title: = _label("POKéMON LEAGUE CHAMPION", Vector2(0, _vp.y * 0.05), 52, GOLD)
	await _pop(title, 0.45)
	_label(("MASTERS CUP" if cup else "INDIGO LEAGUE") + "   ·   TITLE SCORE", Vector2(0, _vp.y * 0.15), 24, PALE)
	var why: = _not_ranked(reply)
	if why != "":
		var l: = _label(why, Vector2(0, _vp.y * 0.45), 30, Color.WHITE)
		await _pop(l, 0.3)
		await _wait_a()
		finished.emit()
		return
	var points: Array = reply.get("points", [])
	var mult: Array = preload("res://scripts/league/league.gd").data()["cup"]["round_mult"]
	for r in mini(points.size(), 4):
		await _round_row(r, String(opponents[r]) if r < opponents.size() else "", float(mult[r]), float(points[r]))
	await _total(float(reply.get("score", 0)))
	var rank: = int(reply.get("rank", 0))
	if rank > 0:
		var where: = "MASTERS CUP" if cup else "INDIGO LEAGUE"
		var l: = _label("#%d in this week's %s ranking!" % [rank, where], Vector2(0, _vp.y * 0.86), 30, Color.WHITE)
		await _pop(l, 0.35)
	await _wait_a()
	finished.emit()


static func _not_ranked(reply: Dictionary) -> String:
	if String(reply.get("_why", "")) == "legendary":
		return "Teams with legendary POKéMON don't enter the ranking."
	var st: = int(reply.get("_status", 0))
	if st == 0:
		return "No connection: your title will be sent next time."
	if st != 200:
		return "Your team could not be verified by the POKéMON LEAGUE."
	if not bool(reply.get("ranked", false)):
		return "Only full teams of 6 POKéMON enter the ranking." if String(reply.get("reason", "")) == "team_size"\
		else "This title could not be ranked."
	return ""


func _round_row(r: int, opp: String, mult: float, pts: float) -> void :
	var y: = _vp.y * (0.25 + r * 0.095)
	var row: = Control.new()
	row.position = Vector2( - _vp.x, y)
	_root.add_child(row)
	var panel: = Panel.new()
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.1, 0.32, 0.92)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(_vp.x * 0.12, 0)
	panel.size = Vector2(_vp.x * 0.76, _vp.y * 0.075)
	row.add_child(panel)
	var h: = panel.size.y
	_label(ROUNDS[r], Vector2(_vp.x * 0.14, 0), 24, GOLD, row, _vp.x * 0.22, HORIZONTAL_ALIGNMENT_LEFT, h)
	_label("vs " + opp.to_upper(), Vector2(_vp.x * 0.36, 0), 24, Color.WHITE, row, _vp.x * 0.28, HORIZONTAL_ALIGNMENT_LEFT, h)
	_label("× %.1f" % mult, Vector2(_vp.x * 0.62, 0), 22, PALE, row, _vp.x * 0.1, HORIZONTAL_ALIGNMENT_CENTER, h)
	var num: = _label("0", Vector2(_vp.x * 0.72, 0), 30, GOLD, row, _vp.x * 0.14, HORIZONTAL_ALIGNMENT_RIGHT, h)
	Audio.play("sfx/battle/bars_slide", -6.0)
	var tw: = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(row, "position:x", 0.0, 0.32 if not _auto else 0.01)
	await tw.finished
	await _count(num, pts, 0.55, 1.0)
	_flash(Color(GOLD, 0.25), 0.25)
	await _pop(num, 0.2)


func _total(score: float) -> void :
	_label("TOTAL", Vector2(0, _vp.y * 0.63), 28, PALE)
	var num: = _label("0", Vector2(0, _vp.y * 0.67), 96, GOLD)
	Audio.play("sfx/moves/beam_charge", -4.0)
	var spin: = create_tween()
	spin.tween_property(self, "_ray_speed", 1.6, 1.6)
	await _count(num, score, 1.6, 1.25)

	Audio.play("sfx/evolution/evo_flash")
	Audio.jingle("music/level_up")
	_flash(Color(1, 1, 1, 0.85), 0.5)
	_burst(Vector2(_vp.x * 0.5, _vp.y * 0.72))
	for w in _rays.get_children():
		(w as Polygon2D).color = Color(GOLD, 0.16)
	_shake(0.45, 18.0)
	await _pop(num, 0.35, 1.35)
	var calm: = create_tween()
	calm.tween_property(self, "_ray_speed", 0.35, 2.0)



func _count(l: Label, to: float, secs: float, grow: float) -> void :
	if _auto:
		secs = 0.05
	var t: = 0.0
	var last_tick: = 0.0
	l.pivot_offset = l.size * 0.5
	while t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()
		var k: = ease(minf(t / secs, 1.0), 0.4)
		l.text = "%.1f" % (to * k)
		l.scale = Vector2.ONE * lerpf(1.0, grow, k)
		if t - last_tick > lerpf(0.09, 0.035, k):
			last_tick = t
			Audio.ui("sfx/ui/text_blip")
	l.text = "%.1f" % to


func _pop(c: Control, secs: float, peak: = 1.2) -> void :
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ZERO
	var tw: = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE * peak, secs * 0.6)
	tw.tween_property(c, "scale", Vector2.ONE, secs * 0.4)
	await tw.finished


func _flash(c: Color, secs: float) -> void :
	var f: = ColorRect.new()
	f.color = c
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	var tw: = create_tween()
	tw.tween_property(f, "color:a", 0.0, secs)
	tw.tween_callback(f.queue_free)


func _shake(secs: float, px: float) -> void :
	var tw: = create_tween()
	var n: = int(secs / 0.03)
	for i in n:
		var k: = 1.0 - float(i) / n
		tw.tween_property(_root, "position", Vector2(randf_range( - px, px), randf_range( - px, px)) * k, 0.03)
	tw.tween_property(_root, "position", Vector2.ZERO, 0.03)


func _burst(at: Vector2) -> void :
	for spec in [[GOLD, 140, 900.0], [Color.WHITE, 60, 650.0]]:
		var p: = CPUParticles2D.new()
		p.position = at
		p.amount = spec[1]
		p.one_shot = true
		p.explosiveness = 1.0
		p.lifetime = 1.6
		p.spread = 180.0
		p.direction = Vector2.UP
		p.initial_velocity_min = float(spec[2]) * 0.35
		p.initial_velocity_max = float(spec[2])
		p.gravity = Vector2(0, 900)
		p.scale_amount_min = 4.0
		p.scale_amount_max = 9.0
		p.angular_velocity_min = -400.0
		p.angular_velocity_max = 400.0
		p.color = spec[0]
		add_child(p)
		p.emitting = true
		get_tree().create_timer(2.0).timeout.connect(p.queue_free)


func _wait_a() -> void :
	var hint: = _label("A", Vector2(_vp.x * 0.9, _vp.y * 0.92), 22, PALE)
	var tw: = create_tween().set_loops()
	tw.tween_property(hint, "modulate:a", 0.2, 0.5)
	tw.tween_property(hint, "modulate:a", 1.0, 0.5)
	_done = false
	var t: = 0.0
	while not _done and not (_auto and t > 0.5):
		await get_tree().process_frame
		t += get_process_delta_time()
	tw.kill()


func _label(t: String, at: Vector2, size: int, c: Color, parent: Node = null, w: = -1.0, 
		align: = HORIZONTAL_ALIGNMENT_CENTER, h: = -1.0) -> Label:
	var l: = Label.new()
	l.text = t
	l.position = at
	l.size = Vector2(_vp.x if w < 0 else w, size * 1.5 if h < 0 else h)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	(parent if parent else _root).add_child(l)
	return l


func _unhandled_input(e: InputEvent) -> void :
	if e.is_action_pressed("pk_ok") or e.is_action_pressed("interact") or e.is_action_pressed("ui_accept") or e.is_action_pressed("confirm"):
		get_viewport().set_input_as_handled()
		_done = true
