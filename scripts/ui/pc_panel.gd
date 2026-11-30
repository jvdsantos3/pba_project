extends Control





















const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
const UI: = preload("res://scripts/ui/ui_draw.gd")
const Dex: = preload("res://scripts/dex.gd")
const Items: = preload("res://scripts/items.gd")
const Controls: = preload("res://scripts/controls.gd")
const SummaryPanel: = preload("res://scripts/ui/summary_panel.gd")


const FRAME: = Rect2(64, 36, 1152, 648)
const HEADER_H: = 52.0
const MAIN_TOP: = 92.0
const FOOTER_TOP: = 648.0
const FOOTER_H: = 36.0
const PARTY_CARD: = Rect2(78, 106, 288, 528)
const BOX_CARD: = Rect2(378, 106, 596, 528)
const DETAIL_CARD: = Rect2(986, 106, 216, 528)
const ROW_H: = 74.0
const ROW_PITCH: = 80.0
const TILE: = Vector2(88, 77)
const TILE_PITCH: = Vector2(96, 85)
const GRID: = Vector2(392, 164)
const DETAIL: = Rect2(998, 118, 192, 504)
const COUNTER: = Rect2(408, 50, 204, 28)
const PARTY_CAP: = 6



signal selection_confirmed(team: Array)
signal selection_cancelled
var selection: = false
var selection_limit: = 3
var _selection_pool: Array = []
var _selection_team: Array = []

func _party() -> Array:
	return _selection_team if selection else Game.party

func _box() -> Array:
	return _selection_pool if selection else Game.state.box

func _is_out(i: int) -> bool:
	return not selection and Game.is_out(i)

func open_selection(pool: Array, team: Array, title: String, limit: = 3) -> void :
	selection = true
	selection_limit = limit
	_selection_pool = pool.duplicate()
	_selection_team = team.duplicate()
	_open = true
	visible = true
	_armed = Engine.get_process_frames()
	_wait_confirm_release = Input.is_action_pressed("pk_ok")
	party_sel = 0
	box_sel = 0
	focus = "box"
	move_from = -1
	_header.screen_title = title
	_show_browse(TranslationServer.translate("Choose %d Pokémon. Slot 1 leads.") % limit)
	Game.menu_open = true
	UiKit.sfx("menu_open")

func _review_selection() -> void :
	if _selection_team.size() != selection_limit:
		_show_browse(TranslationServer.translate("Choose exactly %d Pokémon first.") % selection_limit)
		return
	mode = "popover"
	_popover.index = 0
	_popover.set_header("CONFIRM TEAM")
	_popover.set_actions([{"id": "selection_yes", "label": "CONFIRM & FIGHT", "key": ""}, 
		{"id": "cancel", "label": "KEEP CHOOSING", "key": Controls.key_label("pk_back")}])
	_popover.set_note(" → ".join(_selection_team.map( func(m): return m.species)))
	_popover.visible = true
	_backdrop.visible = true
	_place_popover()
	_update_hints()




var mode: = "boot"

var focus: = "box"
var party_sel: = 0
var box_sel: = 0
var note: = ""
var move_from: = -1

var _open: = false
var _armed: = -1
var _wait_confirm_release: = false
var _t: = 0.0
var _boot_sel: = 0
var _boot_rects: Array = []
var _party_rects: Array = []
var _tile_rects: Array = []

var _header: PkHeaderBar
var _counter: Counter
var _popover: PkPopover
var _backdrop: ColorRect
var _hints: PkHintBar
var _summary: Control
var _party_pmd: Array = []
var _box_pmd: PmdSlot
var _box_labels: TileLabels
var _detail_pmd: PmdSlot





class PmdCanvas extends Control:
	var mon = null
	var frozen: = false
	var tint: = Color.WHITE
	var last_h: = 0
	var fill_height: = false

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_process(true)

	func _process(_delta: float) -> void :
		if mon != null and not frozen and is_visible_in_tree():
			queue_redraw()




	func _draw() -> void :
		if mon == null:
			return

		var species: = String(mon.art_species)
		var d: Dictionary = PokemonSprites.pmd_ui(species, mon.shiny)
		if not d.is_empty():
			var used: Rect2i = d.used
			if used.size.x > 0 and used.size.y > 0:
				var fw: = maxf(size.x - 4.0, 4.0)
				var fh: = maxf(size.y - 4.0, 4.0)
				var k: = maxf(1.0, roundf(minf(fw / float(used.size.x), 
					fh / float(used.size.y))))
				if fill_height:

					k = maxf(2.0, roundf(fh / float(used.size.y)))
				elif k <= 1.0 and used.size.y * 2 <= size.y + 12.0\
				and used.size.x * 2 <= size.x + 12.0:
					k = 2.0
				var w: = int(round(float(used.size.x) * k))
				var h: = int(round(float(used.size.y) * k))
				var frame: = 0 if frozen else PokemonSprites.pmd_frame(
					d, Time.get_ticks_msec() / 1000.0)
				var src: = Rect2i(used.position.x + frame * int(d.w), 
					used.position.y + int(d.row) * int(d.h), used.size.x, used.size.y)
				var pos: = Vector2(round((size.x - w) * 0.5), round(size.y - 2.0 - h))
				last_h = h
				draw_texture_rect_region(d.texture, Rect2(pos, Vector2(w, h)), src, tint)
				return
		var px: = int(minf(size.x, size.y)) - 8
		var icon: = PokemonSprites.icon_fitted(species, maxi(px, 8), 0.95, mon.shiny)
		if icon:
			var s: = icon.get_size()
			last_h = int(s.y)
			draw_texture_rect(icon, Rect2(((size - s) * 0.5).round(), s), false, tint)



class TileLabels extends Control:
	var panel: Control

	func _init(p: Control) -> void :
		panel = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void :
		if panel != null:
			panel._draw_selected_tile_labels(self)


class PmdSlot extends Control:
	var canvas: PmdCanvas

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		canvas = PmdCanvas.new()
		add_child(canvas)
		canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func set_mon(m) -> void :
		canvas.mon = m
		if m == null:
			canvas.tint = Color.WHITE
			canvas.frozen = false
		else:
			canvas.frozen = int(m.hp) <= 0
			canvas.tint = Color(0.45, 0.45, 0.45) if canvas.frozen\
			else PokemonSprites.tint(String(m.art_species), m.shiny)
		canvas.queue_redraw()


class Counter extends Control:
	var count: = 0:
		set(v):
			count = v
			queue_redraw()
	var page: = 0:
		set(v):
			page = v
			queue_redraw()

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.connect_version(queue_redraw)

	func _draw() -> void :
		UiKit.skew_rect(self, Rect2(Vector2.ZERO, size), UiKit.SLATE_800, UiKit.SLATE_700)
		var f: = UiKit.header_font()
		var x: = 6.0 + UiKit.skew_dx(size.y) * 0.5
		draw_string(UiKit.pixel_font(), Vector2(x, size.y * 0.5 + 4.0), TranslationServer.translate("BOX %d") % (page + 1), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.accent_border())
		x += UiKit.pixel_font().get_string_size(TranslationServer.translate("BOX %d") % (page + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0
		draw_string(f, Vector2(x, size.y * 0.5 + 5.0), TranslationServer.translate("·"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 
			UiKit.SLATE_500)
		x += 9.0
		draw_string(f, Vector2(x, size.y * 0.5 + 5.0), TranslationServer.translate(str(count)), HORIZONTAL_ALIGNMENT_LEFT, 
			-1, 15, UiKit.SLATE_100)
		x += f.get_string_size(TranslationServer.translate(str(count)), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 5.0
		draw_string(f, Vector2(x, size.y * 0.5 + 5.0), TranslationServer.translate("/ 30"), HORIZONTAL_ALIGNMENT_LEFT, 
			-1, 12, UiKit.DIM)




func _ready() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	UiKit.setup_input()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_build()
	UiKit.connect_version(_on_version)
	UiKit.set_version(Game.state.player_gender)


func _build() -> void :
	if _header != null:
		return
	_header = PkHeaderBar.new()
	_header.screen_title = "POKÉMON STORAGE SYSTEM"
	_header.position = Vector2(FRAME.position.x, FRAME.position.y)
	_header.size = Vector2(FRAME.size.x, HEADER_H)
	add_child(_header)

	_counter = Counter.new()
	_counter.position = COUNTER.position
	_counter.size = COUNTER.size
	add_child(_counter)


	for i in 6:
		var ps: = PmdSlot.new()
		ps.visible = false
		add_child(ps)
		_party_pmd.append(ps)
	_box_pmd = PmdSlot.new()
	_box_pmd.canvas.fill_height = true
	_box_pmd.visible = false
	add_child(_box_pmd)
	_box_labels = TileLabels.new(self)
	_box_labels.visible = false
	add_child(_box_labels)
	_detail_pmd = PmdSlot.new()
	_detail_pmd.canvas.fill_height = true
	_detail_pmd.visible = false
	add_child(_detail_pmd)


	_backdrop = ColorRect.new()
	_backdrop.color = Color(UiKit.SLATE_950, 0.42)
	_backdrop.position = Vector2(FRAME.position.x, MAIN_TOP)
	_backdrop.size = Vector2(FRAME.size.x, FOOTER_TOP - MAIN_TOP)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.visible = false
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)

	_popover = PkPopover.new()
	_popover.panel_w = 348.0
	_popover.active = false
	_popover.visible = false
	_popover.chosen.connect(_on_chosen)
	_popover.cancelled.connect(_close_popover)
	add_child(_popover)

	_hints = PkHintBar.new()
	_hints.show_background = false
	_hints.position = Vector2(78, 651)
	_hints.size = Vector2(900, 28)
	add_child(_hints)

	_summary = SummaryPanel.new()
	_summary.z_index = 80
	_summary.visible = false
	add_child(_summary)

	_update_hints()


func _on_version() -> void :
	_counter.queue_redraw()
	queue_redraw()





func open() -> void :
	selection = false
	_header.screen_title = "POKÉMON STORAGE SYSTEM"
	_open = true
	visible = true
	_armed = Engine.get_process_frames()
	_wait_confirm_release = Input.is_action_pressed("pk_ok")
	party_sel = 0
	box_sel = 0
	move_from = -1
	note = ""
	_show_boot()
	Game.menu_open = true
	Analytics.track("pc_opened")
	var p: = Game.get_player()
	if p:
		p.controls_enabled = false
	UiKit.sfx("menu_open")


func close() -> void :
	if not _open:
		return
	_open = false
	visible = false
	mode = "boot"
	move_from = -1
	_hide_overlays()
	if _summary:
		_summary.visible = false
	if selection:
		UiKit.sfx("menu_close")
		selection_cancelled.emit()
		return
	Game.menu_open = false
	var p: = Game.get_player()
	if p and not Game.cutscene:
		p.controls_enabled = true
	UiKit.sfx("menu_close")



func demo() -> void :
	open()
	_show_browse()
	_armed = Engine.get_process_frames()
	_wait_confirm_release = Input.is_action_pressed("pk_ok")


func _hide_overlays() -> void :
	if _popover:
		_popover.visible = false
	if _backdrop:
		_backdrop.visible = false




func _show_boot(msg: = "") -> void :
	mode = "boot"
	move_from = -1
	note = msg
	_boot_sel = 0
	_hide_overlays()
	_refresh()


func _show_browse(msg: = "") -> void :
	mode = "browse"
	move_from = -1
	note = msg
	_hide_overlays()
	_refresh()



func _show_menu(msg: = "") -> void :
	_show_browse(msg)


func _show_withdraw() -> void :
	focus = "box"
	_show_browse()


func _show_deposit() -> void :
	focus = "party"
	_show_browse()


func _show_move(msg: = "") -> void :
	if _party().size() < 2:
		_show_browse("You need at least two Pokémon to reorder.")
		return
	focus = "party"
	mode = "move"
	move_from = party_sel
	note = msg
	_hide_overlays()
	_refresh()




func _rebuild() -> void :
	party_sel = clampi(party_sel, 0, _party().size() if selection else maxi(_party().size() - 1, 0))
	box_sel = clampi(box_sel, 0, GameState.BOX_CAPACITY - 1)
	_refresh()


func _refresh() -> void :
	if _counter != null:
		_counter.page = _page()
		_counter.count = _page_count(_page())
	_update_hints()
	queue_redraw()


func _update_hints() -> void :
	if _hints == null:
		return
	if selection and mode == "browse":
		_hints.set_hints([[["pk_up", "pk_down", "pk_left", "pk_right"], "Move"], ["pk_ok", "Actions"], 
			["pk_start", "Team / Pool"], ["pk_next", "Confirm team"], ["pk_back", "Challenges"]])
		return
	match mode:
		"boot":
			_hints.set_hints([[["pk_up", "pk_down"], "Choose"], ["pk_ok", "Select"], 
				["pk_back", "Log off"]])
		"popover":
			_hints.set_hints([[["pk_up", "pk_down"], "Choose"], ["pk_ok", "Confirm"], 
				["pk_back", "Cancel"]])
		"move":
			_hints.set_hints([[["pk_up", "pk_down"], "Pick target"], ["pk_ok", "Place"], 
				["pk_back", "Cancel"]])
		"summary":
			_hints.set_hints([["pk_back", "Back"]])
		_:
			_hints.set_hints([[["pk_up", "pk_down"], "Move"], ["pk_ok", "Actions"], 
				["pk_start", "Party / Box"], [["pk_prev", "pk_next"], "Switch box"], 
				["pk_back", "See ya!"]])



func _status_key(i: int) -> String:
	if i >= _party().size():
		return ""
	if _party()[i].hp <= 0 and not _party()[i].egg:
		return "faint"
	if not _is_out(i):
		return ""
	var c = Game.companions[i]
	if c == null or not is_instance_valid(c):
		return ""
	return String(c.status)



func _page() -> int:
	return box_sel / GameState.BOX_SLOTS


func _page_count(p: int) -> int:
	return clampi(_box().size() - p * GameState.BOX_SLOTS, 0, GameState.BOX_SLOTS)



func _flip_box(d: int) -> void :
	if selection:
		return
	var p: = posmod(_page() + d, GameState.BOX_COUNT)
	box_sel = p * GameState.BOX_SLOTS + box_sel % GameState.BOX_SLOTS


func _box_mon(j: int):
	return _box()[j] if j >= 0 and j < _box().size() else null


func _party_mon(i: int):
	return _party()[i] if i >= 0 and i < _party().size() else null


func _confirm_selected() -> bool:
	return selection and focus == "party" and party_sel == _party().size()


func _focused_mon():
	if mode == "move" and move_from >= 0:
		return _party_mon(move_from)
	return _box_mon(box_sel) if focus == "box" else _party_mon(party_sel)



func _detail_party() -> int:
	return move_from if mode == "move" and move_from >= 0 else party_sel


func _dex_no(m) -> int:
	return int(Dex.species(String(m.species)).get("dex_no", 0))


func _ot(m) -> String:
	var o: = String(m.owner)
	if o == "player" or o == "":
		return String(Game.state.player_name).to_upper()
	return o.to_upper()


func _ball(m) -> String:
	var id: = String(m.ball)
	if id == "":
		return "—"
	var n: = Items.item_name(id)
	return n if n != "" else id.capitalize()


func _met(m, sep: = " · Lv ") -> String:
	if String(m.met_zone) == "" and int(m.met_level) <= 0:
		return "—"
	return "%s%s%d" % [String(m.met_zone), sep, int(m.met_level)]


func _fit(text: String, font: Font, fs: int, maxw: float) -> String:
	if font.get_string_size(TranslationServer.translate(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= maxw:
		return text
	var t: = text
	while t.length() > 1 and font.get_string_size(TranslationServer.translate(t + "…"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > maxw:
		t = t.substr(0, t.length() - 1)
	return t + "…"




func _open_popover() -> void :
	var m = _focused_mon()
	if m == null:
		note = "There's nothing here."
		UiKit.sfx("error")
		_refresh()
		return
	mode = "popover"
	_popover.index = 0
	_popover.set_header(String(m.display_name).to_upper())
	_popover.set_actions(_actions())
	_popover.set_note(_refusal_note())
	_popover.visible = true
	_backdrop.visible = true
	_place_popover()
	UiKit.sfx("menu_open")
	_update_hints()


func _place_popover() -> void :
	var sz: = _popover.get_combined_minimum_size()
	_popover.size = sz
	_popover.position = ((size - sz) * 0.5).round()


func _close_popover() -> void :
	mode = "browse"
	_hide_overlays()
	UiKit.sfx("cancel")
	_refresh()


func _actions() -> Array:



	var cancel_key: = Controls.key_label("pk_back")
	if selection:
		var m = _focused_mon()
		var selected: = _selection_team.has(m)
		var actions: Array = [{"id": "deposit" if selected else "withdraw", "label": "REMOVE FROM TEAM" if selected else "ADD TO TEAM", "key": ""}]
		if focus == "party":
			actions.append({"id": "move", "label": "MOVE POKéMON", "key": ""})
		actions.append_array([{"id": "summary", "label": "SUMMARY", "key": ""}, 
			{"id": "selection_review", "label": "CONFIRM TEAM", "key": ""}, 
			{"id": "cancel", "label": "CANCEL", "key": cancel_key}])
		return actions
	if focus == "box":
		return [
			{"id": "withdraw", "label": "WITHDRAW POKéMON", "key": ""}, 
			{"id": "summary", "label": "SUMMARY", "key": ""}, 
			{"id": "release", "label": "RELEASE POKéMON", "key": ""}, 
			{"id": "cancel", "label": "CANCEL", "key": cancel_key}, 
		]
	return [
		{"id": "deposit", "label": "DEPOSIT POKéMON", "key": ""}, 
		{"id": "move", "label": "MOVE POKéMON", "key": ""}, 
		{"id": "summary", "label": "SUMMARY", "key": ""}, 
		{"id": "cancel", "label": "CANCEL", "key": cancel_key}, 
	]



func _refusal_note() -> String:
	if selection:
		return "Team full — remove a Pokémon first." if _selection_team.size() >= selection_limit and not _selection_team.has(_focused_mon()) else ""
	if focus == "box":
		if _party().size() >= PARTY_CAP:
			return "Your party is full!"
		return ""
	var m = _party_mon(party_sel)
	if m == null:
		return ""
	if _is_out(party_sel):
		return TranslationServer.translate("%s is still out of its ball. Recall it first.") % String(m.display_name)
	if int(m.hp) > 0 and Game.state.healthy_count() <= 1:
		return "Can't deposit your last healthy Pokémon."
	if _box().size() >= GameState.BOX_CAPACITY:
		return "The box is full!"
	return ""



func _on_chosen(id: String) -> void :
	match id:
		"selection_review":
			_review_selection()
		"selection_yes":
			if selection and _selection_team.size() == selection_limit:
				_open = false
				visible = false
				_hide_overlays()
				selection_confirmed.emit(_selection_team.duplicate())
		"someone":
			_show_browse()
		"player":
			_show_boot("No items stored.")
		"logoff", "seeya":
			close()
		"withdraw":
			_withdraw()
		"deposit":
			_deposit()
		"move":
			_show_move()
		"summary":
			_open_summary()
		"release":
			_confirm_release()
		"release_yes":
			_release()
		"release_no", "cancel":
			_close_popover()


func _withdraw() -> void :
	if selection:
		var mon = _box_mon(box_sel)
		if mon == null or _selection_team.has(mon) or _selection_team.size() >= selection_limit:
			_popover.set_note("Choose a different Pokémon or remove one from the team.")
			UiKit.sfx("error")
			return
		_selection_team.append(mon)
		UiKit.sfx("confirm")
		_rebuild()
		_show_browse("%s added. %d/%d chosen." % [mon.species, _selection_team.size(), selection_limit])
		return
	var mon = _box_mon(box_sel)
	var r: Dictionary = Game.state.withdraw_from_box(box_sel)
	UiKit.sfx("confirm" if r.get("ok", false) else "error")
	if r.get("ok", false):
		if mon != null:
			Analytics.track("pokemon_withdrawn", {"species": mon.species, "level": mon.level})
		Game.party_changed.emit()
		_rebuild()
		_show_browse(String(r.text))
	else:
		note = String(r.text)
		_popover.set_note(note)
		_refresh()



func _confirm_release() -> void :
	if selection:
		return
	var m = _box_mon(box_sel)
	if m == null:
		return
	_popover.set_actions([
		{"id": "release_no", "label": "NO", "key": Controls.key_label("pk_back")}, 
		{"id": "release_yes", "label": "YES", "key": ""}, 
	])
	_popover.index = 0
	_popover.set_note(TranslationServer.translate("Once released, %s can never come back.") % String(m.display_name))
	_place_popover()
	UiKit.sfx("menu_open")


func _release() -> void :
	if selection:
		return
	var mon = _box_mon(box_sel)
	var r: Dictionary = Game.state.release_from_box(box_sel)
	UiKit.sfx("confirm" if r.get("ok", false) else "error")
	if r.get("ok", false):
		if mon != null:
			Analytics.track("pokemon_released", {"species": mon.species, "level": mon.level})
		Game.party_changed.emit()
		_rebuild()
		_show_browse(String(r.text))
	else:
		note = String(r.text)
		_popover.set_note(note)
		_refresh()


func _deposit() -> void :
	if selection:
		_selection_team.erase(_focused_mon())
		UiKit.sfx("confirm")
		_rebuild()
		_show_browse("Pokémon removed from the team.")
		return
	var mon = _party_mon(party_sel)
	var r: Dictionary = Game.state.deposit_to_box(party_sel)
	UiKit.sfx("confirm" if r.get("ok", false) else "error")
	if r.get("ok", false):
		if mon != null:
			Analytics.track("pokemon_deposited", {"species": mon.species, "level": mon.level})
		Game.party_changed.emit()
		_rebuild()
		_show_browse(String(r.text))
	else:
		note = String(r.text)
		_popover.set_note(note)
		_refresh()



func _open_summary() -> void :
	var m = _focused_mon()
	if m == null or m.egg:
		return
	mode = "summary"
	_hide_overlays()
	_summary.show_mon(m, "", true)
	_summary.visible = true
	UiKit.sfx("confirm")
	_refresh()


func _close_summary() -> void :
	if _summary:
		_summary.visible = false
	mode = "browse"
	UiKit.sfx("cancel")
	_refresh()


func _place_move() -> void :
	if move_from < 0 or move_from == party_sel:
		_show_browse()
		return
	if selection:
		var mon = _selection_team[move_from]
		_selection_team[move_from] = _selection_team[party_sel]
		_selection_team[party_sel] = mon
	else:
		Game.state.swap_party(move_from, party_sel)
		Game.party_changed.emit()
	_rebuild()
	_show_browse("The party order changed.")





func _ok() -> void :
	match mode:
		"boot":
			_choose_boot(_boot_sel)
		"popover":
			_popover.confirm()
		"move":
			_place_move()
		"browse":
			_open_popover()
		_:
			pass


func _back() -> void :
	match mode:
		"summary":
			_close_summary()
		"popover":
			_close_popover()
		"move":
			_show_browse()
		"browse":
			close()
		_:
			close()


func _choose_boot(i: int) -> void :
	match i:
		0: _on_chosen("someone")
		1: _on_chosen("player")
		_: _on_chosen("logoff")


func _process(delta: float) -> void :
	_t += delta
	if mode == "move" or mode == "popover":
		queue_redraw()
	if not _open or Engine.get_process_frames() == _armed:
		return

	if _wait_confirm_release:
		_wait_confirm_release = Input.is_action_pressed("pk_ok")
		return

	if mode == "summary":
		if Input.is_action_just_pressed("pk_back"):
			_close_summary()
		return

	if mode == "popover":
		if Input.is_action_just_pressed("pk_back"):
			_close_popover()
		elif Input.is_action_just_pressed("pk_up"):
			_popover.move(-1)
		elif Input.is_action_just_pressed("pk_down"):
			_popover.move(1)
		elif Input.is_action_just_pressed("pk_ok"):
			_popover.confirm()
		return

	if mode == "boot":
		if Input.is_action_just_pressed("pk_up"):
			_boot_sel = posmod(_boot_sel - 1, 3)
			UiKit.sfx("cursor")
			_refresh()
		elif Input.is_action_just_pressed("pk_down"):
			_boot_sel = posmod(_boot_sel + 1, 3)
			UiKit.sfx("cursor")
			_refresh()
		elif Input.is_action_just_pressed("pk_ok"):
			_choose_boot(_boot_sel)
		elif Input.is_action_just_pressed("pk_back"):
			close()
		return

	if mode == "move":
		if Input.is_action_just_pressed("pk_back"):
			_show_browse()
		elif Input.is_action_just_pressed("pk_up"):
			party_sel = posmod(party_sel - 1, maxi(_party().size(), 1))
			UiKit.sfx("cursor")
			_refresh()
		elif Input.is_action_just_pressed("pk_down"):
			party_sel = posmod(party_sel + 1, maxi(_party().size(), 1))
			UiKit.sfx("cursor")
			_refresh()
		elif Input.is_action_just_pressed("pk_ok"):
			_place_move()
		return


	if selection and Input.is_action_just_pressed("pk_next"):
		_review_selection()
		return
	if Input.is_action_just_pressed("pk_back"):
		close()
		return
	if Input.is_action_just_pressed("pk_start") or (
			not selection and focus == "party" and (Input.is_action_just_pressed("pk_left")
			or Input.is_action_just_pressed("pk_right"))):
		focus = "party" if focus == "box" else "box"
		UiKit.sfx("cursor")
		_refresh()
		return
	if focus == "box":
		if Input.is_action_just_pressed("pk_prev"):
			_flip_box(-1)
		elif Input.is_action_just_pressed("pk_next"):
			_flip_box(1)
		elif Input.is_action_just_pressed("pk_up"):
			box_sel = maxi(0, box_sel - 6)
		elif Input.is_action_just_pressed("pk_down"):
			box_sel = mini((_box().size() if selection else GameState.BOX_CAPACITY) - 1, box_sel + 6)
		elif Input.is_action_just_pressed("pk_left"):
			if selection and box_sel % 6 == 0:
				focus = "party"
				party_sel = mini(int(box_sel / 6), _party().size())
			else:
				box_sel = maxi(0, box_sel - 1)
		elif Input.is_action_just_pressed("pk_right"):
			box_sel = mini((_box().size() if selection else GameState.BOX_CAPACITY) - 1, box_sel + 1)
		elif Input.is_action_just_pressed("pk_ok"):
			_open_popover()
			return
		else:
			return
	else:
		if selection and Input.is_action_just_pressed("pk_right"):
			focus = "box"
			box_sel = mini(party_sel, 4) * 6
		elif Input.is_action_just_pressed("pk_up"):
			party_sel = posmod(party_sel - 1, maxi(_party().size() + (1 if selection else 0), 1))
		elif Input.is_action_just_pressed("pk_down"):
			party_sel = posmod(party_sel + 1, maxi(_party().size() + (1 if selection else 0), 1))
		elif Input.is_action_just_pressed("pk_ok"):
			if _confirm_selected():
				_review_selection()
			else:
				_open_popover()
			return
		else:
			return
	UiKit.sfx("cursor")
	_refresh()


func _gui_input(e: InputEvent) -> void :
	var press: bool = (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed)\
	or (e is InputEventScreenTouch and e.pressed)
	if not press:
		return
	var p: Vector2 = e.position
	if mode == "boot":
		for i in _boot_rects.size():
			if (_boot_rects[i] as Rect2).has_point(p):
				_boot_sel = i
				_choose_boot(i)
				accept_event()
				return
	elif mode == "browse":
		if selection and Rect2(88, 148 + 3 * ROW_PITCH, 268, 40).has_point(p):
			focus = "party"
			party_sel = _party().size()
			_review_selection()
			accept_event()
			return
		for i in _party_rects.size():
			if (_party_rects[i] as Rect2).has_point(p):
				_select_party(i)
				accept_event()
				return
		for j in _tile_rects.size():
			if (_tile_rects[j] as Rect2).has_point(p):
				_select_box(_page() * GameState.BOX_SLOTS + j)
				accept_event()
				return
		for d in [-1, 1]:
			if Rect2(910 if d < 0 else 938, 130, 22, 22).has_point(p):
				focus = "box"
				_flip_box(d)
				UiKit.sfx("cursor")
				_refresh()
				accept_event()
				return
	elif mode == "move":
		for i in _party_rects.size():
			if (_party_rects[i] as Rect2).has_point(p):
				party_sel = i
				_place_move()
				accept_event()
				return


func _select_party(i: int) -> void :
	if focus == "party" and party_sel == i:
		_open_popover()
		return
	focus = "party"
	party_sel = i
	UiKit.sfx("cursor")
	_refresh()


func _select_box(j: int) -> void :
	if focus == "box" and box_sel == j:
		_open_popover()
		return
	focus = "box"
	box_sel = j
	UiKit.sfx("cursor")
	_refresh()


func _on_backdrop_input(e: InputEvent) -> void :
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		if mode == "popover":
			_close_popover()




func _draw() -> void :

	draw_rect(Rect2(Vector2.ZERO, size), UiKit.SLATE_950)

	var main: = Rect2(66, MAIN_TOP, 1148, FOOTER_TOP - MAIN_TOP)
	var tint: = Color("f8fafc").lerp(UiKit.accent_light(), 0.55)
	draw_rect(main, tint)
	var band: = 90.0
	var i: = - int(main.size.y / band) - 1
	while i * band < main.size.x + main.size.y:
		var x: = main.position.x + i * band
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, main.position.y), Vector2(x + 26, main.position.y), 
			Vector2(x + 26 - main.size.y, main.end.y), Vector2(x - main.size.y, main.end.y), 
		]), Color(UiKit.accent(), 0.025))
		i += 3

	_card(PARTY_CARD)
	_card(BOX_CARD)
	_card(DETAIL_CARD)
	_draw_party()
	_draw_box()
	_draw_detail()
	_draw_footer()

	if mode == "boot":
		_draw_boot()
	if mode == "move":
		_draw_move_fx()


	var rim: = UiKit.pill(Color.TRANSPARENT, UiKit.SLATE_700, 16)
	rim.set_border_width_all(2)
	draw_style_box(rim, FRAME)


func _card(r: Rect2, fill: = Color.WHITE, border: = UiKit.SLATE_300, radius: = 16) -> void :
	var sb: = UiKit.pill(fill, border, radius)
	draw_style_box(sb, r)


func _draw_party() -> void :
	_party_rects.clear()
	for ps in _party_pmd:
		ps.visible = false
	var f: = UiKit.header_font()
	draw_string(UiKit.pixel_font(), Vector2(88, 128), TranslationServer.translate("PARTY"), HORIZONTAL_ALIGNMENT_LEFT, 
		-1, 11, UiKit.SLATE_500)
	draw_string(UiKit.pixel_font(), Vector2(300, 128), TranslationServer.translate("%d / %d") % [_party().size(), selection_limit if selection else PARTY_CAP], 
		HORIZONTAL_ALIGNMENT_RIGHT, 60, 11, UiKit.SLATE_500)

	if selection:
		var confirm_rect: = Rect2(88, 148 + 3 * ROW_PITCH, 268, 40)
		var selected: = _confirm_selected()
		var ready: = _party().size() == selection_limit
		var style: = UiKit.pill(UiKit.accent() if selected else UiKit.WHITE, 
			UiKit.accent_border() if selected else UiKit.SLATE_200, 10)
		style.set_border_width_all(3 if selected else 1)
		draw_style_box(style, confirm_rect)
		var glyph: = Controls.key_label("pk_ok")
		var text: = "CONFIRM TEAM" + ("  [%s]" % glyph if selected and glyph != "" else "")
		draw_string(f, confirm_rect.position + Vector2(0, 25), TranslationServer.translate(text), HORIZONTAL_ALIGNMENT_CENTER, 
			confirm_rect.size.x, 14, UiKit.WHITE if selected else UiKit.INK if ready else UiKit.SLATE_500)
	for i in _party().size():
		var m = _party()[i]
		var r: = Rect2(88, 148 + i * ROW_PITCH, 268, ROW_H)
		_party_rects.append(r)
		var is_sel: = mode != "summary" and focus == "party" and i == party_sel\
		and (mode == "browse" or mode == "popover" or mode == "move")
		var is_src: = mode == "move" and i == move_from
		var is_target: = mode == "move" and i == party_sel and i != move_from
		var bg: = UiKit.card_highlight() if (is_sel and mode != "move") or is_target else Color.WHITE
		var border: = UiKit.accent_border() if (is_sel and mode != "move") or is_target else UiKit.SLATE_200
		var bw: = 3 if (is_sel and mode != "move") or is_target else 2
		if is_src:
			var pulse: = 0.5 + 0.5 * sin(_t * TAU / 1.2)
			border = Color("f59e0b").lerp(UiKit.accent_border(), pulse * 0.5)
			bg = UiKit.accent_light()
			bw = 3
		var sb: = UiKit.pill(bg, border, 13)
		sb.set_border_width_all(bw)
		if is_sel and mode != "move":
			sb.shadow_color = Color(UiKit.accent_glow())
			sb.shadow_size = 10
			sb.shadow_offset = Vector2(0, 4)
		draw_style_box(sb, r)
		if is_target:
			_dashed_rect(r.grow(-2.0), UiKit.accent_border())

		if is_src:
			_dashed_rect(r.grow(-2.0), Color("f59e0b"))
			continue

		var faint: bool = int(m.hp) <= 0 and not m.egg

		var tile: = Rect2(r.position + Vector2(9, 15), Vector2(44, 44))
		draw_style_box(UiKit.pill(UiKit.SLATE_100, UiKit.SLATE_200, 10), tile)
		var slot: PmdSlot = _party_pmd[i]
		slot.position = tile.position
		slot.size = tile.size
		slot.set_mon(m)
		slot.visible = true
		slot.modulate = Color(1, 1, 1, 0.32 if mode == "boot" else 1.0)

		var x: = r.position.x + 61.0
		var name: = _fit(String(m.display_name).to_upper(), f, 14, 108.0)
		draw_string(f, Vector2(x, r.position.y + 27), TranslationServer.translate(name), HORIZONTAL_ALIGNMENT_LEFT, 
			-1, 14, UiKit.SLATE_500 if faint else UiKit.INK)
		x += f.get_string_size(TranslationServer.translate(name), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 5.0
		var male: = String(m.gender) == "male"
		if male or String(m.gender) == "female":
			draw_string(f, Vector2(x, r.position.y + 27), TranslationServer.translate("♂" if male else "♀"), 
				HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.BLUE if male else UiKit.RED)
		_lv_badge(Rect2(r.end.x - 70, r.position.y + 9, 61, 16), int(m.level))

		var ratio: = clampf(float(m.hp) / maxf(float(m.max_hp), 1.0), 0.0, 1.0)

		var bar_x: = r.position.x + 61.0
		_hp_bar(Rect2(bar_x, r.position.y + 40, r.end.x - 70.0 - bar_x, 6), ratio)
		draw_string(f, Vector2(r.end.x - 66, r.position.y + 47), TranslationServer.translate("%d/%d") % [maxi(int(m.hp), 0), int(m.max_hp)], HORIZONTAL_ALIGNMENT_RIGHT, 58, 11, 
			UiKit.SLATE_500)

		var sx: = r.position.x + 61.0
		var st: = _status_key(i)
		if st != "":
			sx += UI.status_pill(self, Vector2(sx, r.position.y + 51), st, 11) + 5.0
		if _is_out(i):
			var ow: = f.get_string_size(TranslationServer.translate("OUT"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 12.0
			UiKit.skew_rect(self, Rect2(sx, r.position.y + 52, ow, 17), UiKit.BLUE)
			draw_string(f, Vector2(sx, r.position.y + 64), TranslationServer.translate("OUT"), HORIZONTAL_ALIGNMENT_CENTER, 
				ow, 11, UiKit.WHITE)
		draw_string(f, Vector2(r.end.x - 16, r.end.y - 5), TranslationServer.translate(str(i + 1)), 
			HORIZONTAL_ALIGNMENT_RIGHT, 10, 11, UiKit.SLATE_300)


func _draw_selected_tile_labels(ci: CanvasItem) -> void :
	var m = _box_mon(box_sel)
	if m == null or _tile_rects.is_empty():
		return
	var tr: Rect2 = _tile_rects[box_sel % GameState.BOX_SLOTS]
	_lv_badge(Rect2(tr.end.x - 35, tr.position.y + 7, 28, 15), int(m.level), 11, false, ci)
	var male: = String(m.gender) == "male"
	if male or String(m.gender) == "female":
		ci.draw_string(UiKit.header_font(), Vector2(tr.end.x - 22, tr.position.y + 35), 
			TranslationServer.translate("♂" if male else "♀"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 
			UiKit.BLUE if male else UiKit.RED)


func _draw_box() -> void :
	_tile_rects.clear()
	_box_pmd.visible = false
	_box_labels.visible = false
	var f: = UiKit.header_font()
	draw_string(UiKit.pixel_font(), Vector2(390, 142), TranslationServer.translate("BOX %d") % (_page() + 1), HORIZONTAL_ALIGNMENT_LEFT, 
		-1, 12, UiKit.INK)
	var sub: = "REORDER PARTY — SLOT 1 LEADS" if mode == "move" else ("RENTAL POOL" if selection else "POKéMON STORAGE")
	draw_string(f, Vector2(472, 142), TranslationServer.translate(sub), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 
		Color("b45309") if mode == "move" else UiKit.DIM)

	draw_string(UiKit.pixel_font(), Vector2(810, 142), TranslationServer.translate("%d / 30") % _page_count(_page()), 
		HORIZONTAL_ALIGNMENT_RIGHT, 86, 11, UiKit.SLATE_500)
	_arrow(Rect2(910, 130, 22, 22), "‹")
	_arrow(Rect2(938, 130, 22, 22), "›")
	draw_line(Vector2(390, 156), Vector2(962, 156), UiKit.SLATE_200, 1)

	for j in GameState.BOX_SLOTS:
		var c: = j % 6
		var r: = j / 6
		var tr: = Rect2(GRID + Vector2(c * TILE_PITCH.x, r * TILE_PITCH.y), TILE)
		_tile_rects.append(tr)
		var g: = _page() * GameState.BOX_SLOTS + j
		var m = _box_mon(g)
		var is_sel: = mode != "summary" and focus == "box" and g == box_sel\
		and (mode == "browse" or mode == "popover")
		if m == null:
			_dashed_rect(tr.grow(-1.0), UiKit.SLATE_300)
			draw_string(f, Vector2(tr.position.x, tr.position.y + 45), TranslationServer.translate("%02d") % (j + 1), 
				HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 11, UiKit.SLATE_300)
			continue
		var sb: = UiKit.pill(UiKit.card_highlight() if is_sel else Color.WHITE, 
			UiKit.accent_border() if is_sel else UiKit.SLATE_200, 12)
		sb.set_border_width_all(3 if is_sel else 2)
		if is_sel:
			sb.shadow_color = Color(UiKit.accent_glow())
			sb.shadow_size = 9
			sb.shadow_offset = Vector2(0, 4)
		draw_style_box(sb, tr)
		if is_sel:
			_box_pmd.position = tr.position + Vector2(6, 4)
			_box_pmd.size = Vector2(76, 48)
			_box_pmd.set_mon(m)
			_box_pmd.visible = true
			_box_labels.visible = true
			_box_labels.queue_redraw()
		else:
			var icon: = PokemonSprites.icon_fitted(String(m.art_species), 46, 0.95, m.shiny)
			if icon:
				draw_texture_rect(icon, Rect2(tr.position + Vector2(7, 6), Vector2(46, 46)), 
					false, PokemonSprites.tint(String(m.species)))
		_lv_badge(Rect2(tr.end.x - 35, tr.position.y + 7, 28, 15), int(m.level), 11, false)
		var male: = String(m.gender) == "male"
		if male or String(m.gender) == "female":
			draw_string(f, Vector2(tr.end.x - 22, tr.position.y + 35), TranslationServer.translate("♂" if male else "♀"), 
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.BLUE if male else UiKit.RED)
		var nm: = _fit(String(m.species).to_upper(), f, 11, tr.size.x - 14.0)
		draw_string(f, Vector2(tr.position.x + 7, tr.position.y + 58), TranslationServer.translate(nm), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_700)
		var st: = String(m.status)
		if st != "" and UI.STATUS_TAGS.has(st):
			var col: Color = UI.STATUS_TAGS[st][1]
			draw_circle(tr.position + Vector2(10, 65), 3.5, col)
		draw_string(f, Vector2(tr.end.x - 13, tr.end.y - 4), TranslationServer.translate("%02d") % (j + 1), 
			HORIZONTAL_ALIGNMENT_RIGHT, 10, 11, UiKit.SLATE_300)


	draw_line(Vector2(390, 589), Vector2(962, 589), UiKit.SLATE_200, 1)
	draw_circle(Vector2(395, 609), 3.5, Color("22c55e"))
	draw_string(f, Vector2(403, 613), TranslationServer.translate("FIXED RENTALS" if selection else "HEALED IN BOX"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 
		UiKit.DIM)
	draw_circle(Vector2(505, 609), 3.5, Color("f59e0b"))
	draw_string(f, Vector2(513, 613), TranslationServer.translate("SELECTED"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 
		UiKit.DIM)
	var tail: = note
	if tail == "":
		tail = "MOVE MODE — PICK A PARTY SLOT, THEN CONFIRM" if mode == "move"\
		else ("CHOOSE THREE · SLOT 1 LEADS" if selection else TranslationServer.translate("Q / W SWITCH BOX — %d BOXES") % GameState.BOX_COUNT)
	draw_string(f, Vector2(590, 613), TranslationServer.translate(tail), HORIZONTAL_ALIGNMENT_RIGHT, 372, 11, 
		UiKit.AMBER if note != "" else UiKit.SLATE_300)


func _draw_detail() -> void :
	_detail_pmd.visible = false
	var m = _focused_mon()
	var f: = UiKit.header_font()
	var x: = DETAIL.position.x
	draw_string(UiKit.pixel_font(), Vector2(x, 131), TranslationServer.translate("PARTY ENTRY" if focus == "party" else "BOX ENTRY"), 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.DIM)
	if m == null and _confirm_selected():
		draw_string(f, Vector2(x, 300), TranslationServer.translate("TEAM %d / %d") % [_party().size(), selection_limit], 
			HORIZONTAL_ALIGNMENT_CENTER, DETAIL.size.x, 20, UiKit.INK)
		var hint: = Controls.key_label("pk_ok")
		if hint == "": hint = "Confirm Team"
		draw_multiline_string(UiKit.small_font(), Vector2(x, 330), 
			TranslationServer.translate("Press %s to review\nyour selected team.") % hint if _party().size() == selection_limit else TranslationServer.translate("Choose %d Pokémon\nto confirm your team.") % selection_limit, 
			HORIZONTAL_ALIGNMENT_CENTER, DETAIL.size.x, 13, 2, UiKit.SLATE_500)
		return
	if m == null:
		draw_string(f, Vector2(x, 300), TranslationServer.translate("BOX IS EMPTY" if focus == "box" else "NO POKéMON"), 
			HORIZONTAL_ALIGNMENT_CENTER, DETAIL.size.x, 14, UiKit.SLATE_300)
		return

	var no: = "#%03d" % _dex_no(m)
	var nw: = UiKit.pixel_font().get_string_size(TranslationServer.translate(no), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 12.0
	UiKit.skew_rect(self, Rect2(DETAIL.end.x - nw, 118, nw, 18), UiKit.SLATE_800, UiKit.SLATE_700)
	draw_string(UiKit.pixel_font(), Vector2(DETAIL.end.x - nw, 131), TranslationServer.translate(no), 
		HORIZONTAL_ALIGNMENT_CENTER, nw, 11, UiKit.AMBER)

	var art: = Rect2(x, 148, DETAIL.size.x, 88)
	UiKit.skew_rect(self, art, Color("eef1f6"), Color("dbe1ea"))
	_detail_pmd.position = Vector2(x + 16, 140)
	_detail_pmd.size = Vector2(160, 96)
	_detail_pmd.set_mon(m)
	_detail_pmd.visible = true
	_detail_pmd.modulate = Color(1, 1, 1, 0.32 if mode == "boot" else 1.0)

	draw_string(f, Vector2(x, 262), TranslationServer.translate(_fit(String(m.display_name).to_upper(), f, 22, 150)), 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiKit.INK)
	var male: = String(m.gender) == "male"
	if male or String(m.gender) == "female":
		draw_string(f, Vector2(x, 282), TranslationServer.translate("♂" if male else "♀"), HORIZONTAL_ALIGNMENT_LEFT, 
			-1, 14, UiKit.BLUE if male else UiKit.RED)
	_lv_badge(Rect2(DETAIL.end.x - 66, 266, 66, 17), int(m.level))

	var tx: = x
	for t in m.types:
		tx += _type_tag(Vector2(tx, 294), String(t)) + 4.0
	if _status_key(_detail_party()) != "" and focus == "party":
		var st: = _status_key(_detail_party())
		if UI.STATUS_TAGS.has(st):
			UI.status_pill(self, Vector2(tx, 293), st, 11)

	var ratio: = clampf(float(m.hp) / maxf(float(m.max_hp), 1.0), 0.0, 1.0)
	draw_string(UiKit.pixel_font(), Vector2(x, 330), TranslationServer.translate("HP"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 
		UiKit.DIM)
	draw_string(f, Vector2(x, 331), TranslationServer.translate("%d / %d") % [maxi(int(m.hp), 0), int(m.max_hp)], 
		HORIZONTAL_ALIGNMENT_RIGHT, DETAIL.size.x, 13, 
		Color("dc2626") if ratio <= 0.2 else UiKit.INK)
	_hp_bar(Rect2(x, 338, DETAIL.size.x, 8), ratio)
	draw_line(Vector2(x, 358), Vector2(x + DETAIL.size.x, 358), UiKit.SLATE_200, 1)

	_fact("NATURE", String(m.nature).capitalize(), 374)
	var ab: = Rect2(x, 384, DETAIL.size.x, 60)
	draw_style_box(UiKit.pill(Color("f8fafc"), UiKit.SLATE_200, 9), ab)
	draw_string(f, Vector2(x + 8, 401), TranslationServer.translate(_fit(String(m.ability_name), f, 12, DETAIL.size.x - 16)), 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.INK)
	draw_multiline_string(UiKit.small_font(), Vector2(x + 8, 415), 
		String(m.ability_desc), HORIZONTAL_ALIGNMENT_LEFT, DETAIL.size.x - 16, 11, 2, 
		UiKit.SLATE_500)
	if selection:
		_draw_detail_moves(m)
		return
	_fact("HELD ITEM", Items.item_name(m.held) if m.held != "" else "—", 460)
	_fact("BALL", _ball(m), 480)
	_fact("CAUGHT", _met(m), 500)
	_fact("OT", _ot(m), 520)
	draw_line(Vector2(x, 538), Vector2(x + DETAIL.size.x, 538), UiKit.SLATE_200, 1)
	var out_txt: = "FIXED IV15 / EV84 EACH · HARDY" if selection else "READY · DEPOSITED POKéMON ARE HEALED"
	if _is_out(_detail_party()) and focus == "party":
		out_txt = "OUT OF ITS BALL · RECALL BEFORE DEPOSIT"
	elif int(m.hp) <= 0:
		out_txt = "FAINTED · HEALS ON DEPOSIT"
	draw_multiline_string(UiKit.small_font(), Vector2(x, 558), out_txt, 
		HORIZONTAL_ALIGNMENT_LEFT, DETAIL.size.x, 11, 2, UiKit.SLATE_300)


func _draw_detail_moves(mon) -> void :
	var x: = DETAIL.position.x
	var font: = UiKit.header_font()
	draw_string(font, Vector2(x, 464), TranslationServer.translate("MOVES"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.DIM)
	for i in mini(mon.moves.size(), 4):
		var move: = Dex.move(String(mon.moves[i]))
		var type: = String(move.get("type", "normal"))
		var type_width: = font.get_string_size(TranslationServer.translate(type.to_upper()), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 12
		var y: = 472.0 + i * 34
		draw_style_box(UiKit.pill(UiKit.SLATE_100, UiKit.SLATE_200, 5), Rect2(x, y, DETAIL.size.x, 30))
		draw_string(font, Vector2(x + 6, y + 12), 
			TranslationServer.translate(_fit(String(move.get("name", mon.moves[i])), font, 12, DETAIL.size.x - type_width - 18)), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.INK)
		_type_tag(Vector2(DETAIL.end.x - type_width - 4, y + 6), type)
		var category: = String(move.get("category", "status")).capitalize()
		var specs: = category + (TranslationServer.translate(" · PWR %d") % int(move.get("power", 0)) if category != "Status" else "")
		draw_string(UiKit.small_font(), Vector2(x + 6, y + 25), TranslationServer.translate(specs), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.SLATE_500)


func _fact(k: String, v: String, y: float) -> void :
	var f: = UiKit.header_font()
	draw_string(f, Vector2(DETAIL.position.x, y), TranslationServer.translate(k), HORIZONTAL_ALIGNMENT_LEFT, 
		-1, 11, UiKit.DIM)
	draw_string(f, Vector2(DETAIL.position.x, y), TranslationServer.translate(_fit(v, f, 12, 120)), 
		HORIZONTAL_ALIGNMENT_RIGHT, DETAIL.size.x, 12, UiKit.SLATE_800)


func _draw_footer() -> void :
	draw_rect(Rect2(66, FOOTER_TOP, 1148, FOOTER_H), UiKit.SLATE_900)
	draw_rect(Rect2(66, FOOTER_TOP, 1148, 2), UiKit.SLATE_700)
	draw_string(UiKit.pixel_font(), Vector2(1064, 670), TranslationServer.translate("RENTAL TEAM" if selection else "STORAGE v1.0"), 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)


func _draw_boot() -> void :
	_boot_rects.clear()
	draw_rect(Rect2(66, MAIN_TOP, 1148, FOOTER_TOP - MAIN_TOP), Color(UiKit.SLATE_950, 0.42))
	var card: = Rect2(430, 229, 420, 262)
	var sb: = UiKit.pill(Color.WHITE, UiKit.SLATE_300, 18)
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 26
	sb.shadow_offset = Vector2(0, 12)
	draw_style_box(sb, card)
	draw_style_box(UiKit.pill(UiKit.accent(), Color.TRANSPARENT, 4), 
		Rect2(card.position + Vector2(2, 2), Vector2(card.size.x - 4, 6)))
	var f: = UiKit.header_font()

	UiKit.skew_rect(self, Rect2(446, 249, 30, 30), UiKit.accent(), UiKit.accent_border())
	draw_string(UiKit.pixel_font(), Vector2(446, 269), TranslationServer.translate("PC"), HORIZONTAL_ALIGNMENT_CENTER, 
		30, 11, UiKit.WHITE)
	draw_string(UiKit.pixel_font(), Vector2(486, 261), TranslationServer.translate("POKéMON CENTER TERMINAL"), 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	draw_string(UiKit.pixel_font(), Vector2(486, 276), TranslationServer.translate("BOOT SEQUENCE"), HORIZONTAL_ALIGNMENT_LEFT, 
		-1, 11, UiKit.SLATE_700)
	draw_string(f, Vector2(446, 306), TranslationServer.translate("Booted up the PC."), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 
		UiKit.INK)
	draw_line(Vector2(446, 317), Vector2(834, 317), UiKit.SLATE_200, 1)
	var items: = ["SOMEONE'S PC", TranslationServer.translate("%s'S PC") % String(Game.state.player_name).to_upper(), "LOG OFF"]
	for i in items.size():
		var r: = Rect2(446, 327 + i * 42, 388, 36)
		_boot_rects.append(r)
		var sel: = i == _boot_sel
		var rsb: = UiKit.pill(UiKit.card_highlight() if sel else Color.WHITE, 
			UiKit.accent_border() if sel else Color.TRANSPARENT, 10)
		rsb.set_border_width_all(2 if sel else 0)
		draw_style_box(rsb, r)
		draw_rect(Rect2(r.position.x + 6, r.position.y + 10, 5, 16), 
			UiKit.accent() if sel else UiKit.SLATE_300)
		draw_string(f, Vector2(r.position.x + 19, r.position.y + 23), TranslationServer.translate(items[i]), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.INK if sel else UiKit.SLATE_700)
		var key: = Controls.key_label("pk_back") if i == 2 else ""
		if key != "":
			draw_string(f, Vector2(r.end.x - 28, r.position.y + 23), TranslationServer.translate(key), 
				HORIZONTAL_ALIGNMENT_RIGHT, 20, 11, UiKit.DIM)
	var hint: = note
	if hint == "":
		hint = TranslationServer.translate("%s/%s CHOOSE · %s SELECT · %s LOG OFF") % [
			Controls.key_label("pk_up"), Controls.key_label("pk_down"), 
			Controls.key_label("pk_ok"), Controls.key_label("pk_back")]
	draw_string(f, Vector2(446, 477), TranslationServer.translate(hint), HORIZONTAL_ALIGNMENT_CENTER, 388, 11, 
		Color("dc2626") if note != "" else UiKit.DIM)


func _draw_move_fx() -> void :
	var m = _party_mon(move_from)
	if m == null:
		return

	var r: = Rect2(88, 148 + move_from * ROW_PITCH - 8, 268, ROW_H)
	var pulse: = 0.5 + 0.5 * sin(_t * TAU / 1.2)
	var sb: = UiKit.pill(UiKit.accent_light(), Color("f59e0b").lerp(UiKit.accent_border(), pulse), 
		13)
	sb.set_border_width_all(3)
	sb.shadow_color = Color(0.96, 0.62, 0.04, 0.45)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 8)
	draw_style_box(sb, r)
	var icon: = PokemonSprites.icon_fitted(String(m.art_species), 44, 0.95, m.shiny)
	if icon:
		draw_texture_rect(icon, Rect2(r.position + Vector2(9, 15), Vector2(44, 44)), 
			false, PokemonSprites.tint(String(m.species)))
	var f: = UiKit.header_font()
	draw_string(f, Vector2(r.position.x + 61, r.position.y + 27), 
		TranslationServer.translate(_fit(String(m.display_name).to_upper(), f, 14, 150)), HORIZONTAL_ALIGNMENT_LEFT, -1, 
		14, UiKit.INK)
	draw_string(f, Vector2(r.position.x + 61, r.position.y + 48), 
		TranslationServer.translate("Lv %d · PICKED UP — %s") % [int(m.level), ("FAINTED" if int(m.hp) <= 0 else "READY")], 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("92400e"))
	var tag: = "MOVE"
	var tw: = f.get_string_size(TranslationServer.translate(tag), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 10.0
	UiKit.skew_rect(self, Rect2(r.end.x - tw - 9, r.position.y + 28, tw, 16), 
		Color("fde68a"), Color("f59e0b"))
	draw_string(f, Vector2(r.end.x - tw - 9, r.position.y + 40), TranslationServer.translate(tag), 
		HORIZONTAL_ALIGNMENT_CENTER, tw, 11, Color("78350f"))




func _lv_badge(r: Rect2, level: int, fs: = 11, prefix: = true, 
		ci: CanvasItem = null) -> void :
	var c: CanvasItem = ci if ci != null else self
	UiKit.skew_rect(c, r, UiKit.SLATE_800, UiKit.SLATE_700)
	var label: = (TranslationServer.translate("Lv %d") % level) if prefix else str(level)
	c.draw_string(UiKit.pixel_font(), Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 4.0), 
		TranslationServer.translate(label), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - UiKit.skew_dx(r.size.y) * 0.5, 
		fs, UiKit.SLATE_100)


func _hp_bar(r: Rect2, ratio: float) -> void :
	draw_style_box(UiKit.pill(UiKit.SLATE_200, Color.TRANSPARENT, 4), r)
	if ratio > 0.0:
		draw_style_box(UiKit.pill(UiKit.hp_color(ratio), Color.TRANSPARENT, 4), 
			Rect2(r.position, Vector2(maxf(3.0, r.size.x * ratio), r.size.y)))


func _type_tag(pos: Vector2, t: String) -> float:
	var f: = UiKit.header_font()
	var label: = t.to_upper()
	var tw: = f.get_string_size(TranslationServer.translate(label), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var w: = tw + 12.0
	var col: Color = Dex.type_color(t)
	var ink: = UiKit.WHITE if col.get_luminance() < 0.62 else UiKit.INK
	if col.get_luminance() > 0.9:
		col = col.darkened(0.12)
	UiKit.skew_rect(self, Rect2(pos.x, pos.y, w, 18), col)
	draw_string(f, Vector2(pos.x, pos.y + 13), TranslationServer.translate(label), HORIZONTAL_ALIGNMENT_CENTER, w, 11, ink)
	return w


func _arrow(r: Rect2, glyph: String) -> void :
	draw_style_box(UiKit.pill(UiKit.SLATE_100, UiKit.SLATE_200, 5), r)
	draw_string(UiKit.header_font(), Vector2(r.position.x, r.position.y + 16), TranslationServer.translate(glyph), 
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, UiKit.DIM)


func _dashed_rect(r: Rect2, col: Color) -> void :
	draw_style_box(UiKit.pill(Color(0.98, 0.99, 1.0, 0.62), Color.TRANSPARENT, 12), r)
	var dash: = 5.0
	var gap: = 4.0
	var x: = r.position.x
	while x < r.end.x:
		draw_line(Vector2(x, r.position.y), Vector2(minf(x + dash, r.end.x), r.position.y), col, 1.0)
		draw_line(Vector2(x, r.end.y), Vector2(minf(x + dash, r.end.x), r.end.y), col, 1.0)
		x += dash + gap
	var y: = r.position.y
	while y < r.end.y:
		draw_line(Vector2(r.position.x, y), Vector2(r.position.x, minf(y + dash, r.end.y)), col, 1.0)
		draw_line(Vector2(r.end.x, y), Vector2(r.end.x, minf(y + dash, r.end.y)), col, 1.0)
		y += dash + gap
