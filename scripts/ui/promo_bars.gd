extends Control












const PAPER: = Color("f8f8f0")
const INK: = Color("283040")
const GOLD: = Color("f8c838")
const DIM: = Color("9098a0")
const PP_BLUE: = Color("58a0e8")
const AMBER: = Color("e8b030")
const GREEN: = Color("48a860")
const RED: = Color("e0403a")

const MARGIN_F: = 0.028
const CARD_W_F: = 0.455
const CARD_H: = 300.0
const PORTRAIT: = 220.0
const BAR_H: = 26.0
const PP_H: = 14.0
const SAFE_TOP_F: = 0.015


static var HP_DIV: = 1.0

var _battle: Node
var _font: Font
var _dex: GDScript
var _sprites: GDScript
var _bars: = 0.0
var _cards_a: = 0.0
var _title: = ""
var _subtitle: = ""


var _versus: Array = []
var _last: = {}
var _title_font: Font
var _caption: = ""
var _flash: = 0.0
var _icons: = {}

var _bars_tw: Tween
var _cards_tw: Tween


func _ready() -> void :
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle = get_node_or_null("/root/Battle")
	_font = _load_font()
	_title_font = load("res://assets/fonts/PixelifySans.ttf")
	_dex = load("res://scripts/dex.gd")
	_sprites = load("res://scripts/pokemon_sprites.gd")
	set_process(true)


func _load_font() -> Font:
	for p in ["res://assets/fonts/Nunito.ttf", "res://assets/fonts/PixelifySans.ttf"]:
		if ResourceLoader.exists(p):
			var f = load(p)
			if f is Font:
				return f
	return ThemeDB.fallback_font


func _process(delta: float) -> void :
	var vp: = get_viewport_rect().size
	if vp.x > 1.0 and size != vp:
		size = vp
	_flash = maxf(_flash - delta * 5.0, 0.0)
	queue_redraw()



func bars(on: bool, secs: = 0.45) -> void :
	if _bars_tw and _bars_tw.is_valid():
		_bars_tw.kill()
	_bars_tw = create_tween()
	_bars_tw.tween_method( func(v: float) -> void : _bars = v, _bars, 1.0 if on else 0.0, secs)\
	.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func cards(on: bool, secs: = 0.4) -> void :
	if _cards_tw and _cards_tw.is_valid():
		_cards_tw.kill()
	_cards_tw = create_tween()
	_cards_tw.tween_method( func(v: float) -> void : _cards_a = v, _cards_a, 1.0 if on else 0.0, secs)


func card(title: String, subtitle: = "") -> void :
	_title = title
	_subtitle = subtitle




func versus(hero: String, foe: String, kicker: = "") -> void :
	_versus = [] if hero == "" else [[hero.to_upper(), _tint(hero)], ["vs", PAPER], [foe.to_upper(), _tint(foe)]]
	if hero != "" and kicker != "":
		_versus.push_front([kicker.to_upper(), GOLD])


func _tint(species: String) -> Color:
	return Color(String(_dex.species(species).get("placeholder_tint", "f8f8f0")))


func caption(s: String) -> void :
	_caption = s


func flash() -> void :
	_flash = 1.0



func _draw() -> void :
	var w: = size.x
	var h: = size.y
	if _caption != "":
		_text_center(Vector2(w * 0.5, h * 0.85), _caption, 62, PAPER)
	if _title != "":
		_text_center(Vector2(w * 0.5, h * 0.4), _title, 104, PAPER)
	if _subtitle != "":
		_text_center(Vector2(w * 0.5, h * 0.4 + 104.0), _subtitle, 58, AMBER)
	if not _versus.is_empty():
		_draw_versus(w, h)
	if _cards_a > 0.001:
		_draw_cards(w, h)
	if _bars > 0.001:
		var bh: = h * 0.075 * _bars
		draw_rect(Rect2(0, 0, w, bh), Color(0.02, 0.02, 0.03, 0.95))
		draw_rect(Rect2(0, h - bh, w, bh), Color(0.02, 0.02, 0.03, 0.95))
	if _flash > 0.001:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, _flash))


func _draw_cards(w: float, h: float) -> void :
	var m: = w * MARGIN_F
	var cw: = w * CARD_W_F
	var y: = maxf(h * SAFE_TOP_F, m)
	_draw_card(Rect2(m, y, cw, CARD_H), _fighter(false), false)
	_draw_card(Rect2(w - m - cw, y, cw, CARD_H), _fighter(true), true)




func _fighter(foe: bool):
	if _battle == null:
		return null
	var body = _battle.wild if foe else _battle.partner
	if is_instance_valid(body) and body.mon != null:
		_last[foe] = {"hp": body.hp, "max_hp": body.max_hp, "pp_max": body.pp_max, "pp_base": body.pp_base, 
			"mon": {"species": body.mon.species, "display_name": body.mon.display_name, 
				"level": body.mon.level, "types": body.mon.types.duplicate()}}
		return body
	return _last.get(foe)


func _draw_card(r: Rect2, body, foe: bool) -> void :
	var a: = _cards_a
	_round(r, Color(INK.r, INK.g, INK.b, 0.72 * a), 18.0, 2.0, Color(PAPER.r, PAPER.g, PAPER.b, 0.3 * a))
	var pad: = 20.0
	var pr: = Rect2(r.position + Vector2(pad, (r.size.y - PORTRAIT) * 0.5), Vector2(PORTRAIT, PORTRAIT))
	if foe:
		pr.position.x = r.end.x - pad - PORTRAIT
	var tx: = r.position.x + pad + (PORTRAIT + 22.0 if not foe else 22.0)
	var tw: = r.size.x - PORTRAIT - 22.0 - pad * 3.0
	if body == null or (body is Object and not is_instance_valid(body)) or body.mon == null:
		_text(Vector2(tx, r.position.y + 170.0), "—", 60, DIM)
		return
	_draw_portrait(pr, String(body.mon.species), a)
	var name: = String(body.mon.display_name)
	_text(Vector2(tx, r.position.y + 74.0), name, 54, PAPER)
	_text(Vector2(tx + _text_w(name, 54) + 16.0, r.position.y + 74.0), TranslationServer.translate("Lv%d") % int(body.mon.level), 40, DIM)
	var px: = tx
	for t in body.mon.types:
		px += _type_pill(Vector2(px, r.position.y + 96.0), String(t), 26.0, a) + 10.0
	var hp_track: = Rect2(tx, r.position.y + 160.0, maxf(tw, 180.0), BAR_H)
	var ratio: = float(body.hp) / maxf(float(body.max_hp), 1.0)
	_bar(hp_track, ratio, _hp_color(ratio), a)
	_text(Vector2(hp_track.position.x + 3.0, r.position.y + 230.0), 
		"HP   %d / %d" % [int(round(body.hp / HP_DIV)), int(body.max_hp / HP_DIV)], 36, PAPER)
	var pp_track: = Rect2(tx, r.position.y + 252.0, maxf(tw * 0.72, 140.0), PP_H)
	var pp_ratio: = float(body.pp_max) / maxf(float(body.pp_base), 1.0)
	_bar(pp_track, pp_ratio, PP_BLUE, a)
	_text(Vector2(pp_track.end.x + 18.0, r.position.y + 268.0), "PP", 32, PP_BLUE)


func _draw_portrait(r: Rect2, species: String, a: float) -> void :
	if species == "" or _sprites == null:
		return
	if not _icons.has(species):
		_icons[species] = _sprites.icon_fitted(species, 220)
	var tex: Texture2D = _icons[species]
	if tex:
		draw_texture_rect(tex, r, false, Color(1, 1, 1, a))



func _draw_versus(w: float, h: float) -> void :
	var y: = h * (0.3 if _versus.size() > 3 else 0.36)
	for i in _versus.size():
		var line: Array = _versus[i]
		var fs: = 84 if line[0] == "vs" or (i == 0 and _versus.size() > 3) else 132
		_title_text(Vector2(w * 0.5, y + fs * 0.8), line[0], fs, line[1])
		y += fs * 1.15



func _title_text(center: Vector2, s: String, fs: int, col: Color) -> void :
	var f: = _title_font if _title_font else _font
	var pos: = Vector2(center.x - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, center.y)
	var bw: = maxi(3, fs / 11)
	var sh: = Vector2(0, maxi(2, fs / 16))
	draw_string_outline(f, pos + sh, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, bw * 2, Color(0, 0, 0, 0.45))
	draw_string_outline(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, bw * 2, INK)
	draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _text(pos: Vector2, s: String, fs: int, col: Color) -> void :
	var c: = col
	c.a *= 1.0
	if _font:
		draw_string_outline(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.8))
		draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)


func _text_center(center: Vector2, s: String, fs: int, col: Color) -> void :
	_text(Vector2(center.x - _text_w(s, fs) * 0.5, center.y), s, fs, col)


func _text_w(s: String, fs: int) -> float:
	return _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if _font else float(s.length() * fs) * 0.5


func _round(r: Rect2, col: Color, radius: = 6.0, border: = 0.0, border_col: = Color.TRANSPARENT) -> void :
	var sb: = StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	if border > 0.0:
		sb.set_border_width_all(int(border))
		sb.border_color = border_col
	sb.anti_aliasing = true
	draw_style_box(sb, r)


func _bar(r: Rect2, ratio: float, col: Color, a: float) -> void :
	_round(r, Color(0.1, 0.1, 0.12, 0.72 * a), 5.0)
	var f: = clampf(ratio, 0.0, 1.0)
	if f > 0.0:
		var c: = col
		c.a *= a
		_round(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), c, 5.0)


func _type_pill(pos: Vector2, type_name: String, fs: = 14.0, a: = 1.0) -> float:
	var col: = _type_color(type_name)
	var w: = _text_w(type_name.to_upper(), int(fs)) + 18.0
	var r: = Rect2(pos, Vector2(w, fs + 8.0))
	var c: = col
	c.a *= a
	_round(r, c, r.size.y * 0.5, 1.0, Color(1, 1, 1, 0.55 * a))
	_text(Vector2(pos.x + 9.0, pos.y + fs + 1.0), type_name.to_upper(), int(fs), Color(0.1, 0.1, 0.1, a))
	return w


func _type_color(t: String) -> Color:
	if _dex:
		var c = _dex.type_color(t)
		if c is Color:
			return c
	return DIM


func _hp_color(ratio: float) -> Color:
	if ratio > 0.5:
		return GREEN
	if ratio > 0.2:
		return AMBER
	return RED
