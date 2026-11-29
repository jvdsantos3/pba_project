class_name PartyOrbs
extends Control









const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")

const ControlsScript: = preload("res://scripts/controls.gd")
const Dex: = preload("res://scripts/dex.gd")
const PpWarning: = preload("res://scripts/ui/pp_warning.gd")


const TILE: = 42.0
const BAR_H: = 4.0
const BAR_GAP: = 3.0
const CELL_H: = TILE + BAR_GAP + BAR_H + BAR_GAP + BAR_H
const CELL_GAP: = 6.0
const PAD: = 6.0
const PANEL_W: = TILE + 2.0 * PAD
const PANEL_H: = 2.0 * PAD + 6.0 * CELL_H + 5.0 * CELL_GAP
const CX: = PANEL_W * 0.5
const CY0: = PAD + TILE * 0.5
const PITCH: = CELL_H + CELL_GAP

const TOP: = 64.0
const ICON_PX: = 40
const ANIM: = 8.0
const FLASH: = 0.2
const NAME_HOLD: = 1.5


const PANEL_A_TOUCH: = 0.5
const PANEL_A: = 0.88


var top: = TOP

var bottom_limit: = 0.0


var suppressed: = false



var _orbs: Array = []
var _t: = 0.0
var _name_t: = {}
var _prev_fighting: = {}
var _hover: = -1




func scale_factor() -> float:
	if not ControlsScript.is_touch():
		return 1.0
	var k: = ControlsScript.ui_scale()
	var limit: = bottom_limit if bottom_limit > 0.0 else get_viewport_rect().size.y - 8.0
	var max_k: = (limit - top - 2.0 * PAD * k) / (PANEL_H - 2.0 * PAD)
	return minf(k, maxf(max_k, 1.0))



func set_top(t: float, bottom: float = 0.0) -> void :
	top = t
	bottom_limit = bottom
	size = panel_size()
	custom_minimum_size = size
	queue_redraw()



func panel_size() -> Vector2:
	return Vector2(PANEL_W, PANEL_H) * scale_factor()




func panel_alpha() -> float:
	return PANEL_A_TOUCH if ControlsScript.is_touch() else PANEL_A


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = panel_size()
	custom_minimum_size = size
	mouse_exited.connect( func(): _hover = -1)
	Game.party_changed.connect(_rebuild)
	_rebuild()



func _rebuild() -> void :
	var n: = mini(Game.party.size(), 6)
	_orbs.resize(n)
	for i in n:
		if _orbs[i] == null:
			_orbs[i] = {"hp": 1.0, "hp_shown": 1.0, "flash": 0.0}
	size = panel_size()
	custom_minimum_size = size
	queue_redraw()






func ring_ratios(i: int) -> Vector2:
	if i < 0 or i >= Game.party.size():
		return Vector2.ZERO
	var mon = Game.party[i]
	return Vector2(clampf(float(mon.hp) / maxf(float(mon.max_hp), 1.0), 0.0, 1.0), _pp_ratio(i, mon))



func orb_state(i: int) -> String:
	if i < 0 or i >= Game.party.size():
		return ""
	if Game.party[i].hp <= 0 and not Game.party[i].egg:
		return "fainted"
	if Game.is_out(i):
		var c = Game.companions[i]
		if is_instance_valid(c):
			if c.evolving:
				return "evolving"
			if Battle.in_battle and Battle.allies.has(c):
				return "fighting"
			return "out"
	return ""



func is_controlled(i: int) -> bool:
	if not Battle.in_battle or Battle.allies.size() < 2 or not Game.is_out(i):
		return false
	return Battle.partner == Game.companions[i]



func flash_name(i: int) -> void :
	if i >= 0 and i < _orbs.size():
		_name_t[i] = NAME_HOLD



func slot_center(i: int) -> Vector2:
	var k: = scale_factor()
	return Vector2(CX, CY0 + float(i) * PITCH) * k



func slot_at(p: Vector2) -> int:
	var k: = scale_factor()
	for i in mini(Game.party.size(), 6):
		var c: = slot_center(i)
		var r: = Rect2(c - Vector2(TILE, CELL_H) * 0.5 * k, Vector2(TILE, CELL_H) * k)
		if r.has_point(p):
			return i
	return -1



func press_slot(i: int) -> void :
	if i < 0 or i >= Game.party.size():
		return
	flash_name(i)
	Game._party_key(i, false)


func _pp_ratio(i: int, mon) -> float:
	var pool: = _pp_pool(i, mon)
	return PpWarning.pp_ratio(pool.x, pool.y)




func _pp_pool(i: int, mon) -> Vector2:
	if Battle.in_battle and Game.is_out(i):
		var c = Game.companions[i]
		if is_instance_valid(c) and Battle.allies.has(c):
			return Vector2(float(c.pp_max), float(c.pp_base))
	return Vector2(float(mon.pp), float(mon.pp_base))



func _pp_costs(mon) -> Array:
	var out: Array = []
	for id in mon.moves:
		out.append(Dex.pp_cost(Dex.move(String(id))))
	return out




func _process(delta: float) -> void :

	visible = not Battle.in_battle and not suppressed
	_t += delta
	_refresh(delta)
	for i in _orbs.size():
		if Input.is_action_just_pressed("party_%d" % (i + 1)):
			_name_t[i] = NAME_HOLD
	for i in _name_t.keys():
		_name_t[i] = float(_name_t[i]) - delta
		if float(_name_t[i]) <= 0.0:
			_name_t.erase(i)
	queue_redraw()


func _refresh(delta: float) -> void :
	for i in _orbs.size():
		var o: Dictionary = _orbs[i]
		var mon = Game.party[i]
		var hp: = clampf(float(mon.hp) / maxf(float(mon.max_hp), 1.0), 0.0, 1.0)
		if hp < float(o.hp_shown) - 0.001:
			o.flash = FLASH
		o.hp = hp
		o.hp_shown = move_toward(float(o.hp_shown), hp, delta * ANIM)
		o.flash = maxf(float(o.flash) - delta, 0.0)
		var st: = orb_state(i)
		if st == "fighting" and not _prev_fighting.get(i, false):
			_name_t[i] = NAME_HOLD
		_prev_fighting[i] = st == "fighting"




func _gui_input(e: InputEvent) -> void :
	if e is InputEventMouseMotion:
		_hover = slot_at(e.position)
	elif e is InputEventScreenTouch and e.pressed:
		var s: = slot_at(e.position)
		if s >= 0:
			_hover = s
			press_slot(s)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:



		if e.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var s: = slot_at(e.position)
		if s >= 0:
			press_slot(s)




func _draw() -> void :
	var k: = scale_factor()
	var sb: = UiKit.pill(Color(UiKit.SLATE_900, panel_alpha()), UiKit.SLATE_700, 8)
	sb.set_border_width_all(2)
	draw_style_box(sb, Rect2(Vector2.ZERO, panel_size()))
	for i in 6:
		_draw_slot(i, slot_center(i), k)


func _tile_rect(c: Vector2, k: float) -> Rect2:
	return Rect2(c - Vector2(TILE, TILE) * 0.5 * k, Vector2(TILE, TILE) * k)


func _draw_slot(i: int, c: Vector2, k: float) -> void :
	var tile: = _tile_rect(c, k)
	var has_mon: = i < Game.party.size()
	if not has_mon:
		draw_style_box(_box(Color.TRANSPARENT, Color(UiKit.SLATE_500, 0.35), 5, 2), tile)
		return
	var mon = Game.party[i]
	var o: Dictionary = _orbs[i]
	var st: = orb_state(i)
	var fainted: = st == "fainted"
	var grow: = 1.12 if st == "fighting" else 1.0
	var tr: = Rect2(c - Vector2(TILE, TILE) * 0.5 * k * grow, Vector2(TILE, TILE) * k * grow)

	if st == "out":
		draw_style_box(_box(Color(UiKit.accent_border(), 0.2), UiKit.accent_border(), 6, 2), tr.grow(2.0 * k))

	draw_style_box(_box(UiKit.SLATE_800, UiKit.SLATE_700, 5, 2), tr)
	draw_colored_polygon(PackedVector2Array([tr.position, tr.position + Vector2(tr.size.x, 0), tr.position + tr.size]), 
		Color(UiKit.SLATE_700, 0.55))
	var icon: = PokemonSprites.icon_fitted(mon.art_species, ICON_PX, 0.92, mon.shiny)
	if icon:
		var t: = PokemonSprites.tint(mon.species, mon.shiny)
		if fainted:
			t = Color(0.5, 0.5, 0.5, 0.55)
		draw_texture_rect(icon, tr.grow(-2.0 * k), false, t)
	_draw_state_rim(tr, st, k)

	var hp_ratio: = 0.0 if fainted else float(o.hp_shown)
	var hp_col: = UiKit.DIM if fainted else UiKit.hp_color(float(o.hp))
	if float(o.flash) > 0.0:
		hp_col = UiKit.PAPER
	elif st == "fighting" and float(o.hp) < 0.2:
		hp_col = hp_col.lerp(UiKit.PAPER, 0.5 + 0.5 * sin(_t * TAU * 2.0))
	var bw: = TILE * k
	var by: = tr.end.y + BAR_GAP * k
	_bar(Rect2(tile.position.x, by, bw, BAR_H * k), hp_ratio, hp_col, k)
	var pp_pool: = _pp_pool(i, mon)
	var pp_ratio: = 0.0 if fainted else PpWarning.pp_ratio(pp_pool.x, pp_pool.y)
	_bar(Rect2(tile.position.x, by + (BAR_H + BAR_GAP) * k, bw, BAR_H * k), pp_ratio, UiKit.PP_BLUE, k)
	if fainted:
		draw_line(tr.position + Vector2(tr.size.x * 0.15, tr.size.y * 0.85), 
			tr.position + Vector2(tr.size.x * 0.85, tr.size.y * 0.15), UiKit.RED, 3.0, true)
	if not ControlsScript.is_pad() and not ControlsScript.is_touch():
		_number_cap(tr.position + Vector2(-2.0, -7.0) * k, ControlsScript.key_label("party_%d" % (i + 1)), k)
	_draw_pp_badge(tr.position + Vector2(9.0, TILE - 9.0) * k, pp_pool, _pp_costs(mon), fainted, k)
	_draw_level_tag(mon.level, tr.position + Vector2(tr.size.x + 2.0 * k, -7.0 * k), fainted, k)
	if mon.default_wild or mon.default_assist:
		_draw_default_tag("WILD" if mon.default_wild else "ASST", tr.end + Vector2(0.0, -4.0 * k), k)
	if is_controlled(i):
		var x: = tr.position.x - 9.0 * k
		draw_colored_polygon(PackedVector2Array([Vector2(x - 7.0 * k, c.y - 7.0 * k), Vector2(x, c.y), 
			Vector2(x - 7.0 * k, c.y + 7.0 * k)]), UiKit.PAPER)
	if _name_t.has(i) or _hover == i:
		_draw_name(mon.display_name, c, tr.position.x, float(_name_t.get(i, NAME_HOLD)), k)



func _draw_pp_badge(at: Vector2, pool: Vector2, costs: Array, fainted: bool, k: float) -> void :
	if fainted:
		return
	var st: = PpWarning.state(pool.x, pool.y, costs)
	if st == PpWarning.OK:
		return
	var col: = UiKit.AMBER if st == PpWarning.LOW else UiKit.RED
	var a: = 1.0
	if st == PpWarning.REST:
		a = 0.5 + 0.5 * (0.5 + 0.5 * sin(_t * TAU / 2.0))
	var glyph: = "!" if st == PpWarning.LOW else "zZ"
	var f: = UiKit.body_font()
	var fs: = int(11.0 * k)
	draw_circle(at, 8.0 * k, Color(UiKit.INK, 0.9))
	draw_arc(at, 8.0 * k, 0.0, TAU, 24, Color(col, a), 2.0, true)
	var half: = f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5
	draw_string(f, at + Vector2( - half, 4.0 * k), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, a))



func _draw_state_rim(tr: Rect2, st: String, k: float) -> void :
	match st:
		"fighting":
			var a: = 0.6 + 0.4 * (0.5 + 0.5 * sin(_t * TAU / 1.2))
			draw_style_box(_box(Color(UiKit.RED, 0.12 * a), Color(UiKit.RED, a), 6, 2), tr.grow(2.0 * k))
		"evolving":
			var a2: = 0.5 + 0.5 * (0.5 + 0.5 * sin(_t * TAU / 1.2))
			draw_style_box(_box(Color(1, 0.85, 0.35, 0.12 * a2), Color(1, 0.85, 0.35, a2), 6, 2), tr.grow(2.0 * k))


func _box(bg: Color, border: Color, radius: int, width: int) -> StyleBoxFlat:
	var sb: = UiKit.pill(bg, border, radius)
	sb.set_border_width_all(width if border.a > 0.0 else 0)
	return sb



func _bar(r: Rect2, ratio: float, col: Color, k: float) -> void :
	draw_style_box(UiKit.pill(Color("020617"), Color.TRANSPARENT, 2), r)
	var f: = clampf(ratio, 0.0, 1.0)
	if f <= 0.0 or r.size.x <= 1.0:
		return
	draw_style_box(UiKit.pill(col, Color.TRANSPARENT, 2), Rect2(r.position, Vector2(maxf(2.0 * k, r.size.x * f), r.size.y)))



func _number_cap(at: Vector2, label: String, k: float) -> void :
	if label == "":
		return
	var f: = UiKit.pixel_font()
	var fs: = int(6.0 * k)
	var w: = maxf(12.0 * k, f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 6.0 * k)
	var r: = Rect2(at, Vector2(w, 11.0 * k))
	draw_style_box(_box(UiKit.SLATE_800, UiKit.accent_border(), 3, 1), r)
	draw_string(f, Vector2(r.position.x, r.get_center().y + 3.0 * k), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, UiKit.accent_border())



func _keycap(center: Vector2, label: String, k: float) -> void :
	if label == "":
		return
	var f: = UiKit.body_font()
	var fs: = int(11.0 * k)
	var h: = 18.0 * k
	var w: = maxf(h, f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12.0 * k)
	var r: = Rect2(center - Vector2(w, h) * 0.5, Vector2(w, h))
	draw_style_box(_box(UiKit.SLATE_800, UiKit.accent_border(), 5, 1), r)
	draw_string(f, Vector2(r.position.x, r.get_center().y + 4.0 * k), label, HORIZONTAL_ALIGNMENT_CENTER, w, fs, UiKit.accent())



func _draw_level_tag(level: int, at: Vector2, fainted: bool, k: float) -> void :
	var f: = UiKit.pixel_font()
	var s: = "L%d" % level
	var fs: = int(6.0 * k)
	var w: = maxf(14.0 * k, f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 6.0 * k)
	var r: = Rect2(Vector2(at.x - w, at.y), Vector2(w, 11.0 * k))
	draw_style_box(_box(UiKit.INK, UiKit.SLATE_700, 3, 1), r)
	draw_string(f, Vector2(r.position.x, r.get_center().y + 3.0 * k), s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, 
		UiKit.DIM if fainted else UiKit.PAPER)



func _draw_default_tag(label: String, at: Vector2, k: float) -> void :
	var f: = UiKit.pixel_font()
	var fs: = int(6.0 * k)
	var w: = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 6.0 * k
	var r: = Rect2(Vector2(at.x - w + 2.0 * k, at.y - 10.0 * k), Vector2(w, 11.0 * k))
	draw_style_box(_box(UiKit.AMBER, UiKit.INK, 3, 1), r)
	draw_string(f, Vector2(r.position.x, r.get_center().y + 3.0 * k), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, UiKit.INK)



func _draw_name(name_s: String, c: Vector2, left: float, t_left: float, k: float) -> void :
	var f: = UiKit.header_font()
	var s: = name_s.to_upper()
	var w: = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(16.0 * k)).x + 20.0 * k
	var h: = 26.0 * k
	var slide: = 12.0 * k * clampf(1.0 - (NAME_HOLD - t_left) / 0.18, 0.0, 1.0)
	var r: = Rect2(Vector2(left - 6.0 * k - w + slide, c.y - h * 0.5), Vector2(w, h))
	draw_style_box(_box(Color(UiKit.SLATE_900, 0.88), UiKit.accent_border(), 4, 1), r)
	draw_string(f, Vector2(r.position.x + 10.0 * k, r.get_center().y + 5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(16.0 * k), UiKit.PAPER)
