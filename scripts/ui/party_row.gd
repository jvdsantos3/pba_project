extends Control








const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
const UiDraw: = preload("res://scripts/ui/ui_draw.gd")
const Dex: = preload("res://scripts/dex.gd")
const PpWarning: = preload("res://scripts/ui/pp_warning.gd")

const CARD_H: = 178.0
const CARD_PAD: = 16.0


const SPRITE_ROW_UI: = 7

var mon: RefCounted

var status: = "":
	set(v):
		status = v
		queue_redraw()

var out: = false:
	set(v):
		out = v
		queue_redraw()

var stamina: = -1.0:
	set(v):
		stamina = v
		_sync_bars()
		queue_redraw()
var selected: = false:
	set(v):
		selected = v
		_layout_card()
		queue_redraw()

var source: = false:
	set(v):
		source = v
		set_process(card or v)
		queue_redraw()


var card: = false:
	set(v):
		card = v
		custom_minimum_size = Vector2(0, CARD_H if v else 100)
		if v:
			_ensure_kit_children()
		set_process(v)
		_layout_card()
		queue_redraw()

var _badge: PkBadge
var _hp_bar: PkStatBar
var _pp_bar: PkStatBar
var _sta_bar: PkStatBar
var _t: = 0.0


func _init(m: RefCounted = null) -> void :
	mon = m
	custom_minimum_size = Vector2(0, 100)
	set_process(false)


func _ready() -> void :
	resized.connect(_layout_card)
	_layout_card()


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()



func _ensure_kit_children() -> void :
	if _badge != null:
		return
	_badge = PkBadge.new()
	_badge.kind = &"level"
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_badge)
	_hp_bar = PkStatBar.new()
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hp_bar)
	_pp_bar = PkStatBar.new()
	_pp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pp_bar.custom_minimum_size = Vector2(0, 6)
	add_child(_pp_bar)
	_sta_bar = PkStatBar.new()
	_sta_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sta_bar.custom_minimum_size = Vector2(0, 6)
	add_child(_sta_bar)



func card_rect() -> Rect2:
	return Rect2(Vector2(0, -2 if selected else 0), size)


func _layout_card() -> void :
	if not card or _badge == null:
		return
	_badge.text = TranslationServer.translate("Lv. %d") % int(mon.level) if mon != null else ""
	var bw: = _badge.custom_minimum_size.x
	var lift: = -2.0 if selected else 0.0
	_badge.size = Vector2(bw, PkBadge.HEIGHT)
	_badge.position = Vector2(size.x - CARD_PAD - bw, 11.0 + lift)
	_hp_bar.position = Vector2(104.0, 84.0 + lift)
	_hp_bar.size = Vector2(maxf(60.0, size.x - 104.0 - CARD_PAD), PkStatBar.HEIGHT)

	var right: = size.x - CARD_PAD
	var split: = 104.0 + (right - 104.0) * 0.45
	var vy: = _vitals_y() + lift
	_pp_bar.position = Vector2(104.0, vy + 14.0)
	_pp_bar.size = Vector2(maxf(40.0, split - 8.0 - 104.0), 6.0)
	_sta_bar.position = Vector2(split + 8.0, vy + 14.0)
	_sta_bar.size = Vector2(maxf(40.0, right - split - 8.0), 6.0)
	_sync_bars()



func _vitals_y() -> float:
	return size.y - 84.0



func _pills_y() -> float:
	return size.y - 58.0


func _sync_bars() -> void :
	if _pp_bar == null:
		return
	if mon != null:
		var costs: Array = []
		for id in mon.moves:
			costs.append(Dex.pp_cost(Dex.move(String(id))))
		_pp_bar.set_value(PpWarning.pp_ratio(float(mon.pp), float(mon.pp_base)) * 100.0, 100.0, 
			_pp_colour(costs))
		if stamina >= 0.0:
			_sta_bar.set_value(clampf(stamina / maxf(float(mon.pp_base), 1.0), 0.0, 1.0) * 100.0, 
				100.0, UiKit.PP_BLUE)
		else:
			_sta_bar.set_value(0.0, 100.0, UiKit.DIM)
		_hp_bar.set_value(float(mon.hp), float(mon.max_hp), UiKit.hp_color(_hp_ratio()))


func _pp_colour(costs: Array) -> Color:
	match PpWarning.state(float(mon.pp), float(mon.pp_base), costs):
		PpWarning.LOW:
			return UiKit.AMBER
		PpWarning.REST:
			return UiKit.RED
		_:
			return UiKit.PP_BLUE




func _draw() -> void :
	if card:
		_draw_card()
		return
	if mon == null:
		return
	var m = mon
	var r: = Rect2(Vector2.ZERO, size).grow_individual(-6, 0, -6, 0)
	if source:
		draw_style_box(UiKit.pill(Color(UiKit.accent(), 0.1), UiKit.accent_border(), 12), r)
	elif selected:
		draw_style_box(UiKit.pill(UiKit.accent_light(), UiKit.accent_border(), 12), r)
	var f: = UiKit.body_font()
	var icon: = PokemonSprites.icon_fitted(m.art_species, 60, 0.95, m.shiny)
	if icon:
		var t: = PokemonSprites.tint(m.art_species, m.shiny)
		if m.hp <= 0 and not m.egg:
			t = Color(0.4, 0.4, 0.4)
		draw_texture_rect(icon, Rect2(Vector2(12, (size.y - 60) * 0.5), Vector2(60, 60)), false, t)
	var name_s: String = m.display_name.to_upper()
	var ink: Color = UiKit.INK if (m.hp > 0 or m.egg) else UiKit.DIM
	draw_string(f, Vector2(84, 40), TranslationServer.translate(name_s), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SIZE_BODY, ink)
	var x: = 84.0 + f.get_string_size(TranslationServer.translate(name_s), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SIZE_BODY).x
	if m.gender == "male" or m.gender == "female":
		var male: bool = m.gender == "male"
		var sym: = "♂" if male else "♀"
		x += 8.0
		draw_string(f, Vector2(x, 40), TranslationServer.translate(sym), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SIZE_BODY, 
			UiKit.BLUE if male else UiKit.RED)
		x += f.get_string_size(TranslationServer.translate(sym), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SIZE_BODY).x
	if out:
		x += 12.0
		var ow: = f.get_string_size(TranslationServer.translate("OUT"), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SIZE_SMALL).x + 16.0
		var orc: = Rect2(Vector2(x, 19), Vector2(ow, 22))
		draw_style_box(UiKit.pill(UiKit.BLUE, Color.TRANSPARENT, 11), orc)
		draw_string(f, Vector2(orc.position.x, orc.get_center().y + 5), TranslationServer.translate("OUT"), HORIZONTAL_ALIGNMENT_CENTER, 
			ow, UiKit.SIZE_SMALL, UiKit.WHITE)
		x = orc.end.x
	x = _draw_default_tags(f, x + 6.0, 19.0, UiKit.SIZE_SMALL, 22.0)
	draw_string(f, Vector2(size.x - 116, 40), TranslationServer.translate("Lv %d") % m.level, HORIZONTAL_ALIGNMENT_RIGHT, 104, 
		UiKit.SIZE_BODY, ink)

	var bar_x: = 84.0
	if status != "":
		bar_x += UiDraw.status_pill(self, Vector2(84, 52), status, 13) + 10.0
	var bar: = Rect2(Vector2(bar_x, 56), Vector2(size.x - 144 - bar_x, 12))
	draw_rect(bar, Color(UiKit.DIM, 0.5))
	var ratio: = _hp_ratio()
	if ratio > 0.0:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), UiKit.hp_color(ratio))
	draw_string(f, Vector2(size.x - 126, 67), TranslationServer.translate("HP %d/%d") % [maxi(m.hp, 0), m.max_hp], 
		HORIZONTAL_ALIGNMENT_LEFT, 110, UiKit.SIZE_SMALL, ink)


func _hp_ratio() -> float:
	if mon == null:
		return 0.0
	return clampf(float(mon.hp) / maxf(float(mon.max_hp), 1.0), 0.0, 1.0)





func _draw_default_tags(f: Font, x: float, y: float, fs: int, h: float) -> float:
	if mon == null:
		return x
	for tag in [["WILD", mon.default_wild], ["ASSIST", mon.default_assist]]:
		if not tag[1]:
			continue
		var w: = f.get_string_size(TranslationServer.translate(tag[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16.0
		draw_style_box(UiKit.pill(UiKit.AMBER, Color.TRANSPARENT, int(h * 0.5)), Rect2(x, y, w, h))
		draw_string(f, Vector2(x, y + h * 0.5 + fs * 0.35), TranslationServer.translate(tag[0]), HORIZONTAL_ALIGNMENT_CENTER, w, fs, UiKit.INK)
		x += w + 6.0
	return x


func _draw_card() -> void :
	var lift: = -2.0 if selected else 0.0
	var r: = Rect2(Vector2(0, lift), size)
	if source:

		var pulse: = 0.5 + 0.5 * sin(_t * TAU / 1.2)
		var col: = UiKit.accent_border().lerp(UiKit.AMBER, pulse)
		draw_style_box(_card_box(UiKit.accent_light(), col, 16, 3), r)
		draw_style_box(UiKit.pill(Color(col, 0.18), Color.TRANSPARENT, 20), r.grow(5.0))
	elif selected:
		var sb: = _card_box(UiKit.card_highlight(), UiKit.accent_border(), 16, 3)
		sb.shadow_color = UiKit.accent_glow()
		sb.shadow_size = 14
		sb.shadow_offset = Vector2(0, 6)
		draw_style_box(sb, r)
	else:
		draw_style_box(_card_box(UiKit.PAPER, UiKit.SLATE_300, 16, 2), r)
	if mon == null:
		_draw_empty(r)
		return
	var m = mon
	var fainted: bool = int(m.hp) <= 0
	var ink: = UiKit.SLATE_500 if fainted else UiKit.INK


	var frame: = Rect2(Vector2(CARD_PAD, 52.0 + lift), Vector2(80, 80))
	UiKit.skew_rect(self, frame, UiKit.SLATE_100, UiKit.SLATE_300)
	var tint: = PokemonSprites.tint(m.art_species, m.shiny)
	if fainted:
		tint = Color(0.45, 0.45, 0.45)
	var dst: = Rect2(frame.position + Vector2(-4, -18), frame.size + Vector2(8, 16))
	if not PokemonSprites.draw_pmd(self, m.art_species, dst, Time.get_ticks_msec() / 1000.0, tint, 
			fainted, m.shiny):
		var icon: = PokemonSprites.icon_fitted(m.art_species, 64, 0.95, m.shiny)
		if icon:
			draw_texture_rect(icon, Rect2(frame.position + Vector2(8, 8), Vector2(64, 64)), false, tint)

	var name_s: String = String(m.display_name).to_upper()
	draw_string(UiKit.header_font(), Vector2(CARD_PAD, 32.0 + lift), TranslationServer.translate(name_s), 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
	var x: = CARD_PAD + UiKit.header_font().get_string_size(TranslationServer.translate(name_s), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	if m.gender == "male" or m.gender == "female":
		var male: bool = m.gender == "male"
		draw_string(UiKit.header_font(), Vector2(x + 8, 32.0 + lift), TranslationServer.translate("♂" if male else "♀"), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiKit.BLUE if male else UiKit.RED)

	var hx: = 104.0
	var hy: = 72.0 + lift
	draw_string(UiKit.small_font(), Vector2(hx, hy), TranslationServer.translate("HP"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiKit.SLATE_500)
	draw_string(UiKit.body_font(), Vector2(CARD_PAD, hy), TranslationServer.translate("%d / %d") % [maxi(m.hp, 0), m.max_hp], 
		HORIZONTAL_ALIGNMENT_RIGHT, size.x - CARD_PAD * 2.0, 17, ink)

	var right: = size.x - CARD_PAD
	var split: = 104.0 + (right - 104.0) * 0.45
	var vy: = _vitals_y() + lift
	var pp_costs: Array = []
	for id in m.moves:
		pp_costs.append(Dex.pp_cost(Dex.move(String(id))))
	draw_string(UiKit.small_font(), Vector2(104.0, vy + 11.0), TranslationServer.translate("PP"), HORIZONTAL_ALIGNMENT_LEFT, 
		-1, 12, UiKit.accent_dark())
	draw_string(UiKit.small_font(), Vector2(104.0, vy + 11.0), TranslationServer.translate("%d / %d") % [int(round(m.pp)), 
		int(round(m.pp_base))], HORIZONTAL_ALIGNMENT_RIGHT, split - 8.0 - 104.0, 12, 
		_pp_colour(pp_costs))
	draw_string(UiKit.small_font(), Vector2(split + 8.0, vy + 11.0), TranslationServer.translate("STAMINA"), 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.accent_dark())
	if stamina >= 0.0:
		draw_string(UiKit.small_font(), Vector2(split + 8.0, vy + 11.0), 
			TranslationServer.translate("%d / %d") % [int(round(stamina)), int(round(m.pp_base))], 
			HORIZONTAL_ALIGNMENT_RIGHT, right - split - 8.0, 12, UiKit.INK)
	else:
		draw_string(UiKit.small_font(), Vector2(split + 8.0, vy + 11.0), TranslationServer.translate("rests in ball"), 
			HORIZONTAL_ALIGNMENT_RIGHT, right - split - 8.0, 12, UiKit.DIM)

	var mx: = 104.0
	var my: = _pills_y() + lift
	if status != "":
		mx += UiDraw.status_pill(self, Vector2(mx, my), status, 13) + 8.0
	if out:
		var ow: = UiKit.small_font().get_string_size(TranslationServer.translate("OUT"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16.0
		draw_style_box(UiKit.pill(UiKit.BLUE, Color.TRANSPARENT, 10), Rect2(mx, my, ow, 22))
		draw_string(UiKit.small_font(), Vector2(mx, my + 16), TranslationServer.translate("OUT"), HORIZONTAL_ALIGNMENT_CENTER, 
			ow, 14, UiKit.WHITE)
		mx += ow + 6.0
	_draw_default_tags(UiKit.small_font(), mx, my, 14, 22.0)

	var ty: = size.y - 30.0 + lift
	var tx: = CARD_PAD
	for t in m.types:
		var tname: = String(t).to_upper()
		var col: Color = Dex.type_color(String(t))
		if col.get_luminance() > 0.85:
			col = col.darkened(0.25)
		var tw: = UiKit.small_font().get_string_size(TranslationServer.translate(tname), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16.0
		draw_style_box(UiKit.pill(col, Color.TRANSPARENT, 6), Rect2(tx, ty, tw, 20))
		draw_string(UiKit.small_font(), Vector2(tx, ty + 15), TranslationServer.translate(tname), HORIZONTAL_ALIGNMENT_CENTER, 
			tw, 13, UiKit.WHITE if col.get_luminance() < 0.6 else UiKit.INK)
		tx += tw + 6.0

	if m.held != "":
		draw_string(UiKit.small_font(), Vector2(tx + 6, ty + 15), 
			TranslationServer.translate(preload("res://scripts/items.gd").item_name(m.held)), HORIZONTAL_ALIGNMENT_LEFT, 
			maxf(0.0, size.x - tx - CARD_PAD - 6), 12, UiKit.SLATE_700)


func _draw_empty(r: Rect2) -> void :
	draw_style_box(UiKit.pill(Color(UiKit.SLATE_200, 0.5), Color(UiKit.SLATE_300, 0.7), 16), r)
	draw_string(UiKit.header_font(), Vector2(0, r.get_center().y + 6), TranslationServer.translate("EMPTY SLOT"), 
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, UiKit.DIM)


func _card_box(bg: Color, border: Color, radius: int, width: int) -> StyleBoxFlat:
	var sb: = UiKit.pill(bg, border, radius)
	sb.set_border_width_all(width)
	sb.anti_aliasing = true
	return sb
