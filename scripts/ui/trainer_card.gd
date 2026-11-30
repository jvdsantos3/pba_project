class_name TrainerCard
extends Control















signal closed

const FRAME: = Rect2(64, 36, 1152, 648)
const HEADER_H: = 52.0
const MAIN_TOP: = 92.0
const FOOTER_TOP: = 648.0
const FOOTER_H: = 36.0


const CARD: = Rect2(80, 108, 1120, 524)
const CARD_HEAD: = Rect2(96, 124, 1088, 38)
const PROFILE: = Rect2(100, 172, 440, 406)
const PORTRAIT: = Rect2(120, 196, 80, 80)
const ROWS: = Rect2(116, 282, 408, 124)
const RIVAL_STRIP: = Rect2(116, 528, 408, 34)
const BADGE_PANEL: = Rect2(559, 172, 620, 406)
const GRID_POS: = Vector2(571, 282)
const TILE: = Vector2(143, 88)
const TILE_GAP: = 8.0
const BACK_LEFT: = Rect2(100, 172, 622, 406)
const BACK_RIGHT: = Rect2(738, 172, 442, 406)
const INFO_PITCH: = 30.0

const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const TrainerLevel: = preload("res://scripts/stats/trainer_level.gd")
const BreederLevel: = preload("res://scripts/stats/breeder_level.gd")

const LEVEL_BOX: = Rect2(116, 424, 198, 92)
const BREEDER_BOX: = Rect2(326, 424, 198, 92)
const BREEDER_GREEN: = Color("34d399")
const BREEDER_DARK: = Color("047857")
const PORTRAIT_PATH: = "res://assets/ui/portraits/red.png"
const PORTRAIT_GREEN_PATH: = "res://assets/ui/portraits/green.png"
const Dex: = preload("res://scripts/dex.gd")


const BADGES: = [
	["boulder", "BOULDER", Color("9aa0a8")], 
	["cascade", "CASCADE", Color("3b82f6")], 
	["thunder", "THUNDER", Color("fbbf24")], 
	["rainbow", "RAINBOW", Color("ec4899")], 
	["soul", "SOUL", Color("a855f7")], 
	["marsh", "MARSH", Color("fb923c")], 
	["volcano", "VOLCANO", Color("ef4444")], 
	["earth", "EARTH", Color("10b981")], 
]


@export var active: = false:
	set(v):
		active = v
		_armed_frame = Engine.get_process_frames()

var _front: = true

var _back_page: = 0

var _front_box: Control
var _back_box: Control

var _rows: GridContainer
var _time_value: Label

var _focus: = 0
var _armed_frame: = -1
var _last_time: = ""
var _header_overlay: Control
var _flip_rect: = Rect2()

var _tab_rects: Array[Rect2] = []



# RECOVERY_FIX: demo_end_card.gd uses TrainerCard.BadgeSlot, which the recovered script lacks. Minimal slot: a ring, filled when earned.
class BadgeSlot extends Control:
	var badge_id: String = ""
	var earned: bool = false
	func _draw() -> void:
		var c: = size / 2.0
		var r: = minf(size.x, size.y) / 2.0 - 2.0
		if earned:
			draw_circle(c, r, Color("fbbf24"))
		draw_arc(c, r, 0.0, TAU, 32, Color("94a3b8"), 2.0)


class Chrome extends Control:
	var card: Node

	func _draw() -> void :
		card._draw_chrome(self)
var _tile_rects: Array[Rect2] = []

static var _badge_meta: = {}
static var _badge_meta_loaded: = false
static var _portrait_tex: = {}


func _init() -> void :
	UiKit.setup_input()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_front_box = Control.new()
	_front_box.name = "FrontFace"
	_front_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_front_box)
	_back_box = Control.new()
	_back_box.name = "BackFace"
	_back_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_box.visible = false
	add_child(_back_box)
	_rows = GridContainer.new()
	_rows.columns = 2
	_rows.add_theme_constant_override("h_separation", 40)
	_rows.add_theme_constant_override("v_separation", 6)
	_rows.visible = false
	add_child(_rows)
	set_process(true)


func _ready() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	UiKit.connect_version(_on_version)
	UiKit.set_version(Game.state.player_gender)
	refresh()


func _build() -> void :
	if _header_overlay != null:
		return
	var header: = PkHeaderBar.new()
	header.screen_title = "TRAINER CARD"
	header.position = Vector2(FRAME.position.x, FRAME.position.y)
	header.size = Vector2(FRAME.size.x, HEADER_H)
	add_child(header)


	_header_overlay = Chrome.new()
	_header_overlay.card = self
	_header_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_header_overlay.position = Vector2(FRAME.position.x, FRAME.position.y)
	_header_overlay.size = Vector2(FRAME.size.x, HEADER_H)
	_header_overlay.gui_input.connect(_on_header_input)
	add_child(_header_overlay)

	var hints: = PkHintBar.new()
	hints.show_background = false
	hints.position = Vector2(78, 651)
	hints.size = Vector2(900, 28)
	add_child(hints)
	_update_hints(hints)


func _on_version() -> void :
	queue_redraw()
	if _header_overlay:
		_header_overlay.queue_redraw()





func open_card() -> void :
	preview(true)
	UiKit.pop_in(self)
	active = true



func preview(show_front: = true) -> void :
	_front = show_front
	refresh()
	_update_sides()
	visible = true
	active = false


func flip() -> void :
	if not visible:
		return
	_front = not _front
	UiKit.sfx("cursor")
	_update_sides()

	pivot_offset = size * 0.5
	scale = Vector2(0.94, 1.0)
	var tw: = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.12)



func _draw_tabs(breeder: bool) -> void :
	var f: = UiKit.header_font()
	_tab_rects = [Rect2(928, 129, 122, 26), Rect2(1054, 129, 122, 26)]
	var labels: = ["TRAINER", "BREEDER"]
	for i in 2:
		var on: = (i == 1) == breeder
		var r: Rect2 = _tab_rects[i]
		var accent: = BREEDER_DARK if i == 1 else UiKit.accent()
		var rim: = Color("a7f3d0") if i == 1 else UiKit.accent_border()
		_card(r, accent if on else UiKit.SLATE_100, rim if on else UiKit.SLATE_300, 8)
		draw_string(f, Vector2(r.position.x, r.position.y + 18), TranslationServer.translate(labels[i]), HORIZONTAL_ALIGNMENT_CENTER, 
			r.size.x, 11, UiKit.WHITE if on else UiKit.SLATE_700)



func set_back_page(i: int) -> void :
	_back_page = clampi(i, 0, 1)
	_front = false
	UiKit.sfx("cursor")
	_update_sides()
	queue_redraw()



func toggle_page() -> void :
	if not visible:
		return
	set_back_page(1 - _back_page)


func back_page() -> int:
	return _back_page


func close() -> void :
	if not visible:
		return
	active = false
	visible = false
	closed.emit()



func back() -> void :
	close()



func refresh() -> void :
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	_row("NAME", Game.state.player_name)
	_row("RIVAL", Game.state.rival_name)
	_row("ID No.", Game.state.trainer_id)
	_row("MONEY", GameState.format_money(Game.state.money))
	if Game.flags.get("has_pokedex", false):
		_row("POKéDEX", TranslationServer.translate("%d caught") % Game.state.dex_caught_count())
	_time_value = _row("PLAY TIME", GameState.format_time(Game.state.play_time))
	var started: = GameState.format_started(Game.state.started_at)
	if started != "":
		_row("STARTED", started)
	_last_time = GameState.format_time(Game.state.play_time)
	queue_redraw()
	if _header_overlay:
		_header_overlay.queue_redraw()



func has_badge(id: String) -> bool:
	return bool(Game.flags.get("%s_badge" % id, false)) or Game.state.badges.has(id)


func badge_count() -> int:
	var n: = 0
	for b in BADGES:
		if has_badge(String(b[0])):
			n += 1
	return n


func focus_badge(i: int) -> void :
	_focus = wrapi(i, 0, BADGES.size())
	queue_redraw()


func focused_badge() -> int:
	return _focus




func _row(key: String, value: String) -> Label:
	var k: = Label.new()
	k.text = key
	k.add_theme_color_override("font_color", UiKit.BLUE)
	_rows.add_child(k)
	var v: = Label.new()
	v.text = value
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_child(v)
	return v


func _update_sides() -> void :
	if _front_box:
		_front_box.visible = _front
	if _back_box:
		_back_box.visible = not _front
	queue_redraw()


func _portrait() -> Texture2D:
	var green: = Game.state.is_green()
	if _portrait_tex.has(green):
		return _portrait_tex[green]

	var img: Image = (load(PORTRAIT_GREEN_PATH if green else PORTRAIT_PATH) as Texture2D).get_image()
	img.decompress()
	img = img.get_region(Rect2i(0, 0, img.get_width(), img.get_width()))
	img.resize(136, 136, Image.INTERPOLATE_LANCZOS)
	var tex: = ImageTexture.create_from_image(img)
	_portrait_tex[green] = tex
	return tex


func _process(_delta: float) -> void :
	if not visible:
		return
	var t: = GameState.format_time(Game.state.play_time)
	if t != _last_time:
		_last_time = t
		queue_redraw()


func _update_hints(hints: PkHintBar) -> void :
	var h: Array = [[["pk_left", "pk_right", "pk_up", "pk_down"], "Focus Badge"]]
	h.append(["pk_alt", "Flip Card"])
	h.append([["pk_prev", "pk_next"], "Trainer/Breeder"])
	h.append(["pk_back", "Close"])
	hints.set_hints(h)




func _unhandled_input(e: InputEvent) -> void :
	if not active or not is_visible_in_tree() or Engine.get_process_frames() == _armed_frame:
		return
	if e.is_action_pressed("pk_left") or e.is_action_pressed("pk_up"):
		_move_focus(-1 if e.is_action_pressed("pk_left") else -4)
	elif e.is_action_pressed("pk_right") or e.is_action_pressed("pk_down"):
		_move_focus(1 if e.is_action_pressed("pk_right") else 4)
	elif e.is_action_pressed("pk_prev") or e.is_action_pressed("pk_next"):
		toggle_page()
	elif e.is_action_pressed("pk_alt"):
		flip()
	elif e.is_action_pressed("pk_back"):
		close()
	else:
		return
	get_viewport().set_input_as_handled()


func _move_focus(d: int) -> void :
	var n: int = _focus + d

	if absi(d) == 4:
		n = wrapi(n, 0, BADGES.size())
	else:
		var row: = _focus / 4
		n = row * 4 + wrapi(_focus % 4 + d, 0, 4)
	if n == _focus:
		return
	_focus = n
	UiKit.sfx("cursor")
	queue_redraw()


func _on_header_input(e: InputEvent) -> void :
	if not active:
		return
	var p: = Vector2.ZERO
	var hit: = false
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		p = e.position
		hit = true
	elif e is InputEventScreenTouch and e.pressed:
		p = e.position
		hit = true
	if hit and _flip_rect.has_point(p):
		flip()
		_header_overlay.accept_event()


func _gui_input(e: InputEvent) -> void :
	if not active:
		return
	var p: = Vector2(-1, -1)
	var down: = false
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		down = e.pressed
		p = e.position
	elif e is InputEventScreenTouch:
		down = e.pressed
		p = e.position
	else:
		return
	if not down:
		return
	if not _front:
		for i in _tab_rects.size():
			if _tab_rects[i].has_point(p):
				set_back_page(i)
				accept_event()
				return
	for i in _tile_rects.size():
		if _tile_rects[i].has_point(p):
			_focus = i
			UiKit.sfx("cursor")
			queue_redraw()
			accept_event()
			return
	accept_event()




func _draw() -> void :

	draw_rect(Rect2(Vector2.ZERO, size), UiKit.SLATE_950)
	var main: = Rect2(66, MAIN_TOP, 1148, FOOTER_TOP - MAIN_TOP)
	draw_rect(main, Color("f8fafc").lerp(UiKit.accent_light(), 0.55))
	var band: = 90.0
	var i: = - int(main.size.y / band) - 1
	while i * band < main.size.x + main.size.y:
		var x: = main.position.x + i * band
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, main.position.y), Vector2(x + 26, main.position.y), 
			Vector2(x + 26 - main.size.y, main.end.y), Vector2(x - main.size.y, main.end.y), 
		]), Color(UiKit.accent(), 0.025))
		i += 3


	_card(CARD, UiKit.WHITE, UiKit.SLATE_300, 18)
	if _front:
		_draw_front()
	else:
		_draw_back()


	draw_line(Vector2(100, 590), Vector2(1180, 590), UiKit.SLATE_200, 1)
	var f: = UiKit.header_font()
	draw_string(f, Vector2(100, 611), TranslationServer.translate("TRAINER CARD // KANTO REGION"), 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	draw_string(f, Vector2(780, 611), 
		TranslationServer.translate("FLIP CARD: [" + Controls.key_label("pk_alt") + "] " + ("TO VIEW PROGRESSION" if _front else "TO VIEW FRONT")), 
		HORIZONTAL_ALIGNMENT_RIGHT, 400, 11, UiKit.SLATE_500)


	var rim: = UiKit.pill(Color.TRANSPARENT, UiKit.SLATE_700, 16)
	rim.set_border_width_all(2)
	draw_style_box(rim, FRAME)



func _draw_chrome(ci: CanvasItem) -> void :
	var f: = UiKit.header_font()

	var fl: = Rect2(1000 - FRAME.position.x, 48 - FRAME.position.y, 176, 30)
	_flip_rect = fl
	UiKit.skew_rect(ci, fl, UiKit.AMBER, Color("fcd34d"))
	ci.draw_string(f, Vector2(fl.position.x + 10, fl.position.y + 20), TranslationServer.translate("FLIP CARD [" + Controls.key_label("pk_alt") + "]"), 
		HORIZONTAL_ALIGNMENT_CENTER, fl.size.x - UiKit.skew_dx(fl.size.y) - 10, 12, 
		UiKit.SLATE_950)
	ci.draw_string(f, Vector2(786 - FRAME.position.x, 67 - FRAME.position.y), 
		TranslationServer.translate("%d / %d BADGES") % [badge_count(), BADGES.size()], 
		HORIZONTAL_ALIGNMENT_RIGHT, 196, 12, UiKit.SLATE_100)


func _draw_front() -> void :
	var f: = UiKit.header_font()
	_tile_rects.clear()


	UiKit.skew_rect(self, Rect2(96, 124, 84, 30), UiKit.accent(), UiKit.accent_border())
	draw_string(f, Vector2(104, 144), TranslationServer.translate("TRAINER"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.WHITE)
	draw_string(f, Vector2(194, 146), TranslationServer.translate("KANTO LEAGUE TRAINER CARD"), 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.SLATE_900)
	var n: = badge_count()
	draw_line(Vector2(98, 162), Vector2(1182, 162), UiKit.SLATE_200, 1)


	_card(PROFILE, Color("f9fafb"), UiKit.SLATE_200, 14)
	_draw_portrait()
	var x: = 214.0
	draw_string(f, Vector2(x, 208), TranslationServer.translate("IDNo. " + Game.state.trainer_id), 
		HORIZONTAL_ALIGNMENT_LEFT, 300, 11, UiKit.SLATE_500)
	draw_string(f, Vector2(x, 236), TranslationServer.translate(_fit(Game.state.player_name.to_upper(), f, 26, 300)), 
		HORIZONTAL_ALIGNMENT_LEFT, 300, 26, UiKit.SLATE_900)
	var chip_text: = "LEAGUE CHAMPION" if n >= BADGES.size() else TranslationServer.translate("%d / %d BADGES") % [n, BADGES.size()]
	var chip_col: = Color("ecfdf5") if n >= BADGES.size() else UiKit.SLATE_100
	var chip_rim: = Color("a7f3d0") if n >= BADGES.size() else UiKit.SLATE_300
	_chip(Rect2(x, 248, 132, 22), chip_text, chip_col, chip_rim, 
		Color("047857") if n >= BADGES.size() else UiKit.SLATE_700)
	draw_line(Vector2(116, 282), Vector2(524, 282), UiKit.SLATE_200, 1)


	var y: = 300.0
	y = _info_row("MONEY", GameState.format_money(Game.state.money), y)
	if Game.flags.get("has_pokedex", false):
		y = _info_row("POKéDEX", "%d / %d" % [Game.state.dex_caught_count(), 
			Dex.all_species().size()], y)
	_info_row_time(y)
	y += INFO_PITCH
	var started: = GameState.format_started(Game.state.started_at)
	if started != "":
		_info_row("STARTED", started, y)

	_draw_trainer_level()


	draw_style_box(UiKit.pill(UiKit.SLATE_200, UiKit.SLATE_300, 10), RIVAL_STRIP)
	draw_string(f, Vector2(RIVAL_STRIP.position.x + 12, RIVAL_STRIP.position.y + 21), 
		TranslationServer.translate("RIVAL:"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	draw_string(f, Vector2(RIVAL_STRIP.position.x, RIVAL_STRIP.position.y + 22), 
		TranslationServer.translate(_fit(Game.state.rival_name.to_upper(), f, 14, 300)), HORIZONTAL_ALIGNMENT_RIGHT, 
		RIVAL_STRIP.size.x - 12, 14, UiKit.SLATE_800)


	_card(BADGE_PANEL, UiKit.SLATE_900, UiKit.SLATE_700, 14)
	draw_string(f, Vector2(575, 194), TranslationServer.translate("KANTO BADGES"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 
		UiKit.SLATE_300)
	draw_string(f, Vector2(575, 194), TranslationServer.translate("%d / %d EARNED") % [n, BADGES.size()], 
		HORIZONTAL_ALIGNMENT_RIGHT, BADGE_PANEL.size.x - 32, 12, UiKit.AMBER)
	draw_line(Vector2(573, 210), Vector2(1165, 210), UiKit.SLATE_800, 1)
	for i in BADGES.size():
		var r: = _tile_rect(i)
		_tile_rects.append(r)
		_draw_tile(i, r)


	var focused: Array = BADGES[_focus]
	var meta: Dictionary = _badge_meta_for(String(focused[0]))
	var inspect: = String(focused[1]) + " BADGE"
	if not meta.is_empty():
		inspect += "  ·  " + String(meta.get("leader", ""))
	draw_string(f, Vector2(575, 545), TranslationServer.translate(_fit(inspect, f, 11, 400)), 
		HORIZONTAL_ALIGNMENT_LEFT, 400, 11, UiKit.SLATE_500)
	var earned: = has_badge(String(focused[0]))
	draw_string(f, Vector2(575, 545), TranslationServer.translate("EARNED" if earned else "LOCKED"), 
		HORIZONTAL_ALIGNMENT_RIGHT, BADGE_PANEL.size.x - 32, 11, 
		Color("34d399") if earned else UiKit.SLATE_500)



func _draw_trainer_level() -> void :
	var tp: Dictionary = TrainerLevel.progress(Game.state.trainer_exp)
	var tn: Dictionary = TrainerLevel.next_unlock(int(tp.level), Game.state.ev_read_order)
	_en_level_box(LEVEL_BOX, "TRAINER LV", int(tp.level), tp, tn, 
		UiKit.accent_light(), UiKit.accent_border(), UiKit.accent_dark(), UiKit.AMBER)
	var bp: Dictionary = BreederLevel.progress(Game.state.breeder_exp)
	var bn: Dictionary = BreederLevel.next_unlock(int(bp.level), Game.state.iv_read_order)
	_en_level_box(BREEDER_BOX, "BREEDER LV", int(bp.level), bp, bn, 
		Color("f0fdf4"), Color("a7f3d0"), BREEDER_DARK, BREEDER_GREEN)


func _en_level_box(r: Rect2, title: String, level: int, pr: Dictionary, nu: Dictionary, 
		fill: Color, rim: Color, dark: Color, bar_col: Color) -> void :
	var f: = UiKit.header_font()
	_card(r, fill, rim, 10)
	var x: = r.position.x + 12.0
	draw_string(f, Vector2(x, r.position.y + 22), TranslationServer.translate(title), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	draw_string(f, Vector2(x, r.position.y + 50), TranslationServer.translate(str(level)), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, dark)
	var exp_txt: = "MAX" if int(pr.need) == 0 else "%d / %d XP" % [pr.into, pr.need]
	draw_string(f, Vector2(r.position.x, r.position.y + 46), TranslationServer.translate(exp_txt), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 12, 10, UiKit.SLATE_700)
	var bar: = Rect2(x, r.position.y + 58, r.size.x - 24, 7)
	draw_rect(bar, UiKit.SLATE_200)
	var frac: = 1.0 if int(pr.need) == 0 else float(pr.into) / float(pr.need)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), bar_col)
	var line: = "Everything unlocked" if nu.is_empty() else TranslationServer.translate("Lv%d: %s") % [nu.level, nu.text]
	draw_string(f, Vector2(x, r.position.y + 82), TranslationServer.translate(_fit(line, f, 10, r.size.x - 24)), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.SLATE_700)


func _draw_portrait() -> void :

	UiKit.skew_rect(self, PORTRAIT, UiKit.accent_light(), UiKit.accent_border())
	var inner: = PORTRAIT.grow(-6)
	draw_style_box(UiKit.pill(UiKit.SLATE_900, UiKit.SLATE_700, 8), inner)
	var tex: = _portrait()
	var s: = minf((inner.size.x - 10) / tex.get_width(), (inner.size.y - 10) / tex.get_height())
	var d: = Vector2(tex.get_width(), tex.get_height()) * s
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	draw_texture_rect(tex, Rect2(inner.get_center() - d * 0.5, d), false)


func _info_row(key: String, value: String, y: float) -> float:
	var f: = UiKit.header_font()
	draw_string(f, Vector2(116, y), TranslationServer.translate(key + ":"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	draw_string(f, Vector2(116, y), TranslationServer.translate(_fit(value, f, 14, 400)), HORIZONTAL_ALIGNMENT_RIGHT, 
		RIVAL_STRIP.size.x, 14, UiKit.SLATE_900)
	draw_line(Vector2(116, y + 8), Vector2(524, y + 8), Color(UiKit.SLATE_200, 0.7), 1)
	return y + INFO_PITCH


func _info_row_time(y: float) -> void :
	var f: = UiKit.header_font()
	draw_string(f, Vector2(116, y), TranslationServer.translate("PLAY TIME:"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	draw_string(f, Vector2(116, y), TranslationServer.translate(_last_time), HORIZONTAL_ALIGNMENT_RIGHT, 
		RIVAL_STRIP.size.x, 14, UiKit.accent_dark())
	draw_line(Vector2(116, y + 8), Vector2(524, y + 8), Color(UiKit.SLATE_200, 0.7), 1)


func _draw_tile(i: int, r: Rect2) -> void :
	var f: = UiKit.header_font()
	var earned: = has_badge(String(BADGES[i][0]))
	var on: = i == _focus
	var rr: = r
	if on:
		rr = Rect2(r.position - Vector2(0, 2), r.size)
	var bg: = UiKit.card_highlight() if on else UiKit.SLATE_950
	var rim: = UiKit.accent_border() if on else UiKit.SLATE_800
	var sb: = UiKit.pill(bg, rim, 12)
	sb.set_border_width_all(3 if on else 1)
	draw_style_box(sb, rr)
	var c: = Color(BADGES[i][2])
	_badge_art(String(BADGES[i][0]), rr.get_center() - Vector2(0, 10), 22.0, c, earned)
	var ink: = UiKit.SLATE_800 if on and earned else (UiKit.SLATE_500 if on else UiKit.SLATE_300)
	if not earned:
		ink = UiKit.SLATE_500
	draw_string(f, Vector2(rr.position.x, rr.position.y + rr.size.y - 12), 
		TranslationServer.translate(String(BADGES[i][1])), HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 11, ink)



func _draw_progression() -> void :
	var f: = UiKit.header_font()
	var breeder: = _back_page == 1
	UiKit.skew_rect(self, Rect2(96, 124, 112, 30), 
		BREEDER_DARK if breeder else UiKit.accent(), 
		Color("a7f3d0") if breeder else UiKit.accent_border())
	draw_string(f, Vector2(104, 144), TranslationServer.translate("PROGRESSION"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.WHITE)
	draw_string(f, Vector2(222, 146), 
		TranslationServer.translate("BREEDER LEVEL - WHAT YOU UNLOCK" if breeder else "TRAINER LEVEL - WHAT YOU UNLOCK"), 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.SLATE_900)
	_draw_tabs(breeder)
	draw_line(Vector2(98, 162), Vector2(1182, 162), UiKit.SLATE_200, 1)
	if breeder:
		_draw_breeder_page()
	else:
		_draw_trainer_page()



func _draw_trainer_page() -> void :
	var f: = UiKit.header_font()
	var tl: int = Game.state.trainer_level()
	var order: Array = Game.state.ev_read_order
	var nu: Dictionary = TrainerLevel.next_unlock(tl, order)
	_card(BACK_LEFT, Color("f9fafb"), UiKit.SLATE_200, 14)
	var rows: Array = [[1, "Total EVs visible - fights show \"+N EV\""]]
	for l in range(2, TrainerLevel.max_level() + 1):
		var lines: = TrainerLevel.unlock_lines(l, order)
		if not lines.is_empty():
			rows.append([l, " - ".join(lines)])
	var y: = 184.0
	for r in rows:
		var l: = int(r[0])
		var done: = l <= tl
		var nxt: = not nu.is_empty() and int(nu.level) == l
		var rim: = Color("34d399") if done else (UiKit.AMBER if nxt else UiKit.SLATE_200)
		_card(Rect2(112, y, 594, 36), Color("f0fdf4") if done else UiKit.WHITE, rim, 8)
		_chip(Rect2(120, y + 7, 54, 22), TranslationServer.translate("Lv%d") % l, UiKit.SLATE_100, UiKit.SLATE_300, UiKit.SLATE_700)
		draw_string(f, Vector2(186, y + 23), TranslationServer.translate(_fit(String(r[1]), f, 12, 420)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 
			UiKit.SLATE_900 if done or nxt else UiKit.SLATE_500)
		draw_string(f, Vector2(112, y + 23), TranslationServer.translate("DONE" if done else ("NEXT" if nxt else "")), 
			HORIZONTAL_ALIGNMENT_RIGHT, 594 - 12, 11, Color("059669") if done else UiKit.AMBER)
		y += 42.0

	_card(BACK_RIGHT, UiKit.SLATE_900, UiKit.SLATE_700, 14)
	var known: Array = Game.state.ev_known()
	draw_string(f, Vector2(754, 194), TranslationServer.translate("EV READING  %d / 6") % known.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.SLATE_300)
	draw_line(Vector2(752, 210), Vector2(1164, 210), UiKit.SLATE_800, 1)
	for i in StatCalc.STATS.size():
		var s: String = StatCalc.STATS[i]
		var ok: = known.has(s)
		var rx: = 754.0 + (i % 2) * 206.0
		var ry: = 226.0 + (i / 2) * 62.0
		_card(Rect2(rx, ry, 196, 54), UiKit.SLATE_800, UiKit.SLATE_700, 8)
		draw_string(f, Vector2(rx + 10, ry + 22), TranslationServer.translate(StatCalc.STAT_NAMES[s].to_upper()), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_300)
		var learn_at: = TrainerLevel.learn_level(order.find(s))
		draw_string(f, Vector2(rx + 10, ry + 44), TranslationServer.translate("READ" if ok else TranslationServer.translate("unlocks at Lv%d") % learn_at), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("34d399") if ok else UiKit.SLATE_500)
	var mult: int = Game.state.ev_multiplier()
	_chip(Rect2(754, 424, 90, 24), "EV x%d" % mult, Color("065f46") if mult > 1 else UiKit.SLATE_800, UiKit.SLATE_700, 
		UiKit.WHITE)
	var rs: bool = TrainerLevel.respec_unlocked(tl)
	_chip(Rect2(852, 424, 170, 24), "EV RESPEC READY" if rs else TranslationServer.translate("EV RESPEC Lv%d") % int(TrainerLevel.table().get("respec_level", 15)), 
		Color("065f46") if rs else UiKit.SLATE_800, UiKit.SLATE_700, UiKit.WHITE)
	var cap: int = TrainerLevel.obey_cap(tl)
	_chip(Rect2(1030, 424, 124, 24), TranslationServer.translate("OBEY Lv%d") % cap if tl < TrainerLevel.max_level() else "OBEY ANY LEVEL", 
		UiKit.SLATE_800, UiKit.SLATE_700, UiKit.WHITE)
	draw_multiline_string(f, Vector2(758, 472), _wrap("The total EV count is always visible. EV stats you cannot read yet only show as \"+N EV\" after a fight.\n\nPokémon above your obedience level may ignore you in battle. Friendship moves it by -10 to +20 levels. Trainer level 15 commands every level.", f, 11, 390), 
		HORIZONTAL_ALIGNMENT_LEFT, 390, 11, 3, UiKit.SLATE_500)



func _draw_breeder_page() -> void :
	var f: = UiKit.header_font()
	var bl: int = Game.state.breeder_level()
	var order: Array = Game.state.iv_read_order
	var nu: Dictionary = BreederLevel.next_unlock(bl, order)
	_card(BACK_LEFT, Color("f9fafb"), UiKit.SLATE_200, 14)
	var rows: Array = [[1, "Potential icon: Common / Good"]]
	for l in range(2, BreederLevel.max_level() + 1):
		var lines: = BreederLevel.unlock_lines(l, order)
		if not lines.is_empty():
			rows.append([l, " · ".join(lines)])
	var y: = 180.0
	for r in rows:
		var l: = int(r[0])
		var done: = l <= bl
		var nxt: = not nu.is_empty() and int(nu.level) == l
		var rim: = BREEDER_GREEN if done else (UiKit.AMBER if nxt else UiKit.SLATE_200)
		_card(Rect2(112, y, 594, 24), Color("f0fdf4") if done else UiKit.WHITE, rim, 7)
		_chip(Rect2(119, y + 2, 46, 20), TranslationServer.translate("Lv%d") % l, UiKit.SLATE_100, UiKit.SLATE_300, UiKit.SLATE_700)
		draw_string(f, Vector2(174, y + 16), TranslationServer.translate(_fit(String(r[1]), f, 11, 430)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 
			UiKit.SLATE_900 if done or nxt else UiKit.SLATE_500)
		draw_string(f, Vector2(112, y + 16), TranslationServer.translate("DONE" if done else ("NEXT" if nxt else "")), 
			HORIZONTAL_ALIGNMENT_RIGHT, 594 - 12, 10, BREEDER_DARK if done else UiKit.AMBER)
		y += 28.0

	_card(BACK_RIGHT, UiKit.SLATE_900, UiKit.SLATE_700, 14)
	var known: Array = Game.state.iv_known()
	draw_string(f, Vector2(754, 194), TranslationServer.translate("IV APPRAISAL  %d / 6") % known.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.SLATE_300)
	draw_line(Vector2(752, 210), Vector2(1164, 210), UiKit.SLATE_800, 1)
	for i in StatCalc.STATS.size():
		var s: String = StatCalc.STATS[i]
		var ok: = known.has(s)
		var rx: = 754.0 + (i % 2) * 206.0
		var ry: = 226.0 + (i / 2) * 62.0
		_card(Rect2(rx, ry, 196, 54), UiKit.SLATE_800, UiKit.SLATE_700, 8)
		draw_string(f, Vector2(rx + 10, ry + 22), TranslationServer.translate(StatCalc.STAT_NAMES[s].to_upper()), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_300)
		var learn_at: = BreederLevel.learn_level(order.find(s))
		draw_string(f, Vector2(rx + 10, ry + 44), TranslationServer.translate("READ" if ok else TranslationServer.translate("unlocks at Lv%d") % learn_at), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, BREEDER_GREEN if ok else UiKit.SLATE_500)
	var sex_lv: int = int(BreederLevel.table().get("sex_level", 2))
	var nat_lv: int = int(BreederLevel.table().get("nature_level", 4))
	_chip(Rect2(754, 424, 124, 24), "GENDER VISIBLE" if BreederLevel.sex_visible(bl) else TranslationServer.translate("GENDER Lv%d") % sex_lv, 
		Color("065f46") if BreederLevel.sex_visible(bl) else UiKit.SLATE_800, UiKit.SLATE_700, UiKit.WHITE)
	_chip(Rect2(886, 424, 124, 24), "NATURE VISIBLE" if BreederLevel.nature_visible(bl) else TranslationServer.translate("NATURE Lv%d") % nat_lv, 
		Color("065f46") if BreederLevel.nature_visible(bl) else UiKit.SLATE_800, UiKit.SLATE_700, UiKit.WHITE)
	var plan: = BreederLevel.egg_iv_plan(bl)
	var egg: = "NO EGG BONUS"
	if int(plan.get("perfect", 0)) > 0:
		egg = TranslationServer.translate("EGG %dx31 + %d AVG") % [int(plan.perfect), int(plan.above)]
	_chip(Rect2(1018, 424, 146, 24), egg, Color("065f46") if int(plan.get("perfect", 0)) > 0 else UiKit.SLATE_800, 
		UiKit.SLATE_700, UiKit.WHITE)
	draw_multiline_string(f, Vector2(758, 472), _wrap("The potential icon rates all six IVs at once, as precisely as your level allows. Above average counts as IV %d or more. Hold OBSERVE on a wild Pokémon to read the stats you have learned; the rest stay \"?\"." % BreederLevel.above_average_min(), f, 11, 390), 
		HORIZONTAL_ALIGNMENT_LEFT, 390, 11, 3, UiKit.SLATE_500)



func _draw_back() -> void :
	_tile_rects.clear()
	_draw_progression()



func _badge_art(id: String, c: Vector2, r: float, col: Color, earned: bool) -> void :
	var fill: = col if earned else col.darkened(0.55)
	if not earned:
		fill.a = 0.45
	var rim: = col.lightened(0.45) if earned else UiKit.SLATE_500
	if not earned:
		rim.a = 0.7
	var inner: = col.lightened(0.25) if earned else fill
	match id:
		"boulder":
			_poly(c, r, 5, - PI * 0.5, fill, rim)
			_poly(c, r * 0.66, 5, - PI * 0.5, inner)
		"cascade":

			var pts: = PackedVector2Array([c + Vector2(0, - r), c + Vector2(r * 0.78, r * 0.18), 
				c + Vector2(0, r), c + Vector2( - r * 0.78, r * 0.18)])
			draw_colored_polygon(pts, fill)
			var loop: = pts.duplicate()
			loop.append(pts[0])
			draw_polyline(loop, rim, 2.0, true)
			draw_circle(c + Vector2(0, r * 0.18), r * 0.44, inner)
		"thunder":
			_star(c, r, fill, rim)
			draw_circle(c, r * 0.3, inner)
		"rainbow":
			for k in 4:
				var a: = TAU * k / 4.0
				draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.42, r * 0.34, fill)
			draw_circle(c, r * 0.36, inner)
		"soul":
			_poly(c, r, 4, - PI * 0.5, fill, rim)
			_poly(c, r * 0.62, 4, - PI * 0.5, inner)
		"marsh":
			draw_circle(c, r, fill)
			draw_arc(c, r, 0, TAU, 28, rim, 2.0, true)
			draw_circle(c, r * 0.62, inner)
			draw_circle(c, r * 0.24, UiKit.WHITE)
		"volcano":
			var pts2: = PackedVector2Array([c + Vector2(0, - r), c + Vector2(r * 0.64, r * 0.1), 
				c + Vector2(r * 0.42, r), c + Vector2(0, r * 0.72), 
				c + Vector2( - r * 0.42, r), c + Vector2( - r * 0.64, r * 0.1)])
			draw_colored_polygon(pts2, fill)
			var loop2: = pts2.duplicate()
			loop2.append(pts2[0])
			draw_polyline(loop2, rim, 2.0, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, - r * 0.55), 
				c + Vector2(r * 0.32, r * 0.12), c + Vector2(0, r * 0.45), 
				c + Vector2( - r * 0.32, r * 0.12)]), inner)
		"earth":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, - r), 
				c + Vector2(r, r * 0.7), c + Vector2( - r, r * 0.7)]), fill)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, - r * 0.45), 
				c + Vector2(r * 0.55, r * 0.42), c + Vector2( - r * 0.55, r * 0.42)]), inner)
		_:
			draw_circle(c, r, fill)


func _poly(c: Vector2, r: float, sides: int, rot: float, fill: Color, rim: = Color.TRANSPARENT) -> void :
	var pts: = PackedVector2Array()
	for i in sides:
		var a: = rot + TAU * i / sides
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, fill)
	if rim.a > 0.0:
		var loop: = pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, rim, 2.0, true)


func _star(c: Vector2, r: float, fill: Color, rim: Color) -> void :
	var pts: = PackedVector2Array()
	for i in 10:
		var a: = - PI * 0.5 + TAU * i / 10.0
		var rr: = r if i % 2 == 0 else r * 0.46
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, fill)
	var loop: = pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, rim, 2.0, true)


func _tile_rect(i: int) -> Rect2:
	var col: = i % 4
	var row: = i / 4
	return Rect2(GRID_POS + Vector2(col * (TILE.x + TILE_GAP), row * (TILE.y + TILE_GAP)), TILE)


func _chip(r: Rect2, text: String, fill: Color, rim: Color, ink: Color) -> void :
	var sb: = UiKit.pill(fill, rim, 8)
	draw_style_box(sb, r)
	draw_string(UiKit.header_font(), Vector2(r.position.x, r.position.y + 16), TranslationServer.translate(text), 
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, ink)


func _card(r: Rect2, fill: Color, border: Color, radius: int) -> void :
	draw_style_box(UiKit.pill(fill, border, radius), r)


func _fit(text: String, font: Font, fs: int, width: float) -> String:
	if font.get_string_size(TranslationServer.translate(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= width:
		return text
	var out: = text
	while out.length() > 1 and font.get_string_size(TranslationServer.translate(out + "…"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		out = out.substr(0, out.length() - 1)
	return out + "…"


func _wrap(text: String, font: Font, fs: int, width: float) -> String:
	var words: = text.split(" ")
	var line: = ""
	var out: = PackedStringArray()
	for w in words:
		var test: = w if line == "" else line + " " + w
		if font.get_string_size(TranslationServer.translate(test), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width and line != "":
			out.append(line)
			line = w
		else:
			line = test
	if line != "":
		out.append(line)
	return "\n".join(out)



static func _badge_meta_for(id: String) -> Dictionary:
	if not _badge_meta_loaded:
		_badge_meta_loaded = true
		var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/trainers.json"))
		if raw is Dictionary:
			for key in raw:
				var d = raw[key]
				if not (d is Dictionary) or String(d.get("badge", "")) == "":
					continue
				var speech: Array = d.get("badge_speech", [])
				_badge_meta[String(d["badge"])] = {
					"leader": "LEADER " + String(d.get("name", "")).to_upper(), 
					"effect": String(speech[0]) if not speech.is_empty() else "", 
				}
	return _badge_meta.get(id, {})
