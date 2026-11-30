class_name ForgetMovePanel
extends Control











const Dex: = preload("res://scripts/dex.gd")

signal picked(slot: int)


static var auto_pick: = 0

var _moves: Array = []
var _new_move: = ""
var _name: = ""
var _level: = 0
var _win: PkWindow
var _list: PkMenuList
var _stats: PkInfoCard
var _row_move: Array = []
var _infos: Array = []
var _hint: PkHintBar
var _auto_t: = 0.0
var _closing: = false


func _init() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.setup_input()
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_win = PkWindow.new()
	_win.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_win.offset_left = -470
	_win.offset_right = 470
	_win.offset_top = -200
	_win.offset_bottom = 200
	add_child(_win)
	var col: = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_win.add_child(col)
	var q: = Label.new()
	q.text = "Which move should be forgotten?"
	col.add_child(q)
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	_stats = PkInfoCard.new()
	_stats.custom_minimum_size = Vector2(230, 0)
	_stats.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_stats)
	_list = PkMenuList.new()
	_list.custom_minimum_size = Vector2(600, 0)
	_list.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.chosen.connect(_on_chosen)
	_list.cancelled.connect( func(): _pick(-1))
	_list.moved.connect(_on_moved)
	row.add_child(_list)
	var hints: = HBoxContainer.new()
	hints.alignment = BoxContainer.ALIGNMENT_END
	_hint = PkHintBar.new()
	_hint.set_hints([["pk_ok", "Forget"], ["pk_back", "Back"]])
	hints.add_child(_hint)
	col.add_child(hints)
	visible = false




func choose(m: RefCounted, new_move: String) -> int:
	_moves = m.all_moves()
	_new_move = new_move
	_name = m.display_name
	_level = m.level
	_win.title = "%s  Lv %d" % [_name.to_upper(), _level]
	var two: bool = not m.moves2.is_empty()
	if two:
		_win.offset_top = -300
		_win.offset_bottom = 300
	var items: Array = []
	_row_move.clear()
	for k in _moves.size():
		if two and (k == 0 or k == m.moves.size()):
			items.append({"id": "hdr", "label": TranslationServer.translate("LOADOUT %d") % (1 if k == 0 else 2), "disabled": true})
			_row_move.append("")
		items.append({"id": str(k), "label": _move_name(_moves[k]).to_upper()})
		_row_move.append(_moves[k])
	items.append({"id": "gap", "label": "", "disabled": true})
	_row_move.append("")
	items.append({"id": "new", "label": _move_name(new_move).to_upper() + "  · NEW"})
	_row_move.append(new_move)
	_list.set_items(items)
	var new_label: Label = _list._labels[-1]
	new_label.add_theme_color_override("font_color", UiKit.BLUE)
	_stats.title = "%s  STATS" % _name.to_upper()
	_stats.set_rows(stat_rows(m))
	_decorate_rows()
	_on_moved(_list.index)
	visible = true
	UiKit.sfx("menu_open")
	UiKit.pop_in(_win)
	_list.active = true
	return await picked


func _move_name(id: String) -> String:
	return String(Dex.move(id).get("name", id))


func _on_chosen(id: String) -> void :
	_pick(-1 if id in ["new", "gap", "hdr"] else int(id))



static func stat_rows(m: RefCounted) -> Array:
	var rows: Array = [["TYPE", " / ".join((m.types as Array).map( func(t): return String(t).to_upper()))], 
		["HP", "%d / %d" % [maxi(m.hp, 0), m.max_hp]]]
	for k in [["atk", "ATTACK"], ["def", "DEFENSE"], ["spa", "SP. ATK"], ["spd", "SP. DEF"], ["spe", "SPEED"]]:
		rows.append([k[1], str(int(m.stats.get(k[0], 0)))])
	return rows



static func row_text(id: String) -> String:
	var mv: = Dex.move(id)
	var cat: = {"physical": "PHYS", "special": "SPEC"}.get(String(mv.get("category", "status")), "STAT") as String
	var power: = int(mv.get("power", 0))
	return TranslationServer.translate("%s · PWR %s · PP %d") % [cat, str(power) if power > 0 else "—", int(round(Dex.pp_cost(mv)))]



func _decorate_rows() -> void :
	_infos.clear()
	for i in _list._rows.size():
		var id: String = _row_move[i]
		if id == "":
			_infos.append(null)
			continue
		var m: MarginContainer = _list._rows[i]
		var l: Label = _list._labels[i]
		m.remove_child(l)
		var h: = HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var t: = String(Dex.move(id).get("type", "normal"))
		var b: = PkBadge.new()
		b.kind = &"type"
		b.compact = true
		b.text = t.to_upper()
		b.color = Dex.type_color(t)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		var info: = Label.new()
		info.text = row_text(id)
		info.custom_minimum_size = Vector2(200, 0)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		info.add_theme_font_override("font", UiKit.header_font())
		info.add_theme_font_size_override("font_size", UiKit.SIZE_BODY - 4)
		h.add_child(info)
		_infos.append(info)
		m.add_child(h)


func _on_moved(i: int) -> void :
	for k in _infos.size():
		if _infos[k] != null:
			(_infos[k] as Label).add_theme_color_override("font_color", UiKit.WHITE if k == i else UiKit.SLATE_500)




static func info_rows(id: String) -> Array:
	var mv: = Dex.move(id)
	var power: = int(mv.get("power", 0))
	var acc: = int(mv.get("accuracy", 0))
	return [
		["TYPE", String(mv.get("type", "?")).to_upper()], 
		["CATEGORY", String(mv.get("category", "?")).to_upper()], 
		["POWER", str(power) if power > 0 else "—"], 
		["ACCURACY", str(acc) if acc > 0 else "—"], 
		["PP COST", str(int(round(Dex.pp_cost(mv))))], 
	]


func _pick(slot: int) -> void :
	if _closing:
		return
	_closing = true
	_list.active = false
	UiKit.sfx("menu_close")
	await UiKit.pop_out(_win)
	picked.emit(slot)
	queue_free()


func _process(delta: float) -> void :
	if _closing or not visible:
		return
	if Debug.auto_dialog:
		_auto_t += delta
		if _auto_t > 0.6:
			_auto_t = 0.0
			_pick(auto_pick if auto_pick >= 0 and auto_pick < _moves.size() else -1)
