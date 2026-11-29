class_name CableClubPanel
extends Control















const REASON_TEXT: = {
	"left": "Your friend left.", 
	"timeout": "The connection was lost.", 
	"ice_timeout": "Couldn't open a direct connection.", 
	"expired": "Nobody joined in time, so the room closed.", 
	"not_found": "There's no room with that ID.", 
	"bad_pin": "That PIN is wrong.", 
	"full": "That room is already in use.", 
	"kind": "That room is for a different activity.", 
	"version": "Your friend's game is a different version.", 
	"http": "Couldn't reach the online server.", 
	"cancelled": "", 
}


const REASON_ADVICE: = {
	"left": "Open a new room to play again.", 
	"timeout": "Check that your friend's game is still running.", 
	"ice_timeout": "A firewall, a VPN or a mobile network can block it.\nTry another Wi-Fi, on either side, then connect again.", 
	"expired": "Open a new room and share the code again.", 
	"not_found": "Check the 6-character code and try again.", 
	"bad_pin": "The PIN is the 4 digits your friend chose.", 
	"full": "Ask your friend to open a new room.", 
	"kind": "Both of you must pick TRADE or BATTLE.", 
	"version": "Battles need both games on %s or newer.\nUpdate both games — trading still works.", 
	"http": "Check your internet connection and try again.", 
}
const ID_ALPHABET: = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const PIN_ALPHABET: = "0123456789"

signal _chosen(id: String)
signal _done


var screen: = ""
var net
var kind: = ""

var _open: = false
var _pin: = ""
var _room: = ""
var _context: Label
var _list: ClubUi.Rows
var _entry: PkCodeGrid
var _dialog: ClubUi.Notice
var _hints: PkHintBar
var _header: PkHeaderBar
var _chip: PkRoomChip
var _content: ClubUi.Layer
var _t: = 0.0


var _trade: TradeSession
var trade_screen: TradeScreen
var transfer_speed: = 1.0
var _trade_finished: = false


var _ob: OnlineBattle
var battle_screen: BattleSetupScreen
var battle_host_script: Script
var battle_guest_script: Script
var _battle_started: = false


func _init() -> void :
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.setup_input()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_header = PkHeaderBar.new()
	_header.screen_title = "ONLINE PLAY"
	_header.position = ClubUi.HEADER.position
	_header.size = ClubUi.HEADER.size
	add_child(_header)

	_chip = PkRoomChip.new()
	_chip.position = Vector2(ClubUi.HEADER.end.x - 130, ClubUi.HEADER.position.y + 15)
	add_child(_chip)

	_content = ClubUi.Layer.new(_draw_screen)
	add_child(_content)

	_hints = ClubUi.hint_bar([])
	add_child(_hints)

	_context = Label.new()
	_context.visible = false
	_context.text = ""
	add_child(_context)

	_entry = PkCodeGrid.new()
	add_child(_entry)

	_dialog = ClubUi.Notice.new()
	_dialog.z_index = 100
	add_child(_dialog)

	_list = ClubUi.Rows.new()
	_list.chosen.connect(_on_chosen)
	_list.cancelled.connect(_on_back)
	_list.disabled_chosen.connect(_on_disabled)

	visible = false




func open() -> void :
	if _open:
		return
	if net == null:
		net = get_node_or_null("/root/Net")
	_open = true
	visible = true
	_room = ""
	_chip.visible = false
	Game.menu_open = true
	_set_overworld_hud(false)
	var p: = Game.get_player()
	if p:
		p.controls_enabled = false
	UiKit.sfx("menu_open")
	if net == null:
		screen = "message"
		await _dialog.say("", ["ONLINE is closed right now."])
		close()
		return
	_connect_net()

	screen = "save"
	if SaveGame.enabled:
		_set_hints()
		if not await _dialog.ask_yes_no("", "Before connecting, your game must be saved.\nSave now?"):
			close()
			return
		SaveGame.save_now()
		var hud: = Game.get_hud()
		if hud and hud.has_method("show_saving"):
			hud.show_saving()
	else:
		_set_hints()
		await _dialog.say("", ["(Dev run: saving is off, skipping the save.)"])

	while _open:
		var m: String = await _choose("mode", [
			{"id": "trade", "label": "TRADE", "disabled": Game.party.size() < 2}, 
			{"id": "battle", "label": "BATTLE", "disabled": Game.party.size() < 2}, 
			{"id": "cancel", "label": "CANCEL"}])
		if not _open or m == "cancel" or m == "back":
			close()
			return
		kind = m
		var r: String = await _choose("role", [
			{"id": "host", "label": "HOST"}, {"id": "join", "label": "JOIN"}, 
			{"id": "back", "label": "BACK"}])
		if not _open:
			return
		if r == "back" or r == "cancel":
			continue
		_pin = ""
		if r == "host":
			_pin = await _ask_code("pin", "CHOOSE A 4-DIGIT PIN", PIN_ALPHABET, 4, "host_pin")
			if not _open:
				return
			if _pin == "":
				continue
			_show_waiting("Opening a room…")
			net.host(kind, _pin)
		else:
			var rid: String = await _ask_code("id", "ENTER THE ROOM CODE", ID_ALPHABET, 6, "join_id")
			if not _open:
				return
			if rid == "":
				continue
			_room = rid
			_pin = await _ask_code("pin", "ENTER THE ROOM'S PIN", PIN_ALPHABET, 4, "join_pin")
			if not _open:
				return
			if _pin == "":
				continue
			_show_waiting("Connecting…")
			_chip.set_room(rid, _pin)
			net.join(kind, rid, _pin)
		if not _open:
			return
		await _done
		return



func battle_started() -> bool:
	return _battle_started


func close() -> void :
	if not _open:
		return
	_open = false
	visible = false
	screen = ""
	_list.active = false
	_entry.visible = false
	_dialog.close()
	_chip.visible = false
	_trade = null
	if trade_screen != null and is_instance_valid(trade_screen):
		trade_screen.queue_free()
	trade_screen = null
	_trade_finished = false
	battle_screen = null
	var ob: = _ob
	_ob = null
	if ob != null and is_instance_valid(ob):
		if not _battle_started and not ob.is_done():
			ob.cancel()
		_chosen.emit("cancel")
	_disconnect_net()
	Game.menu_open = false
	_set_overworld_hud(true)
	var p: = Game.get_player()
	if p and not Game.cutscene:
		p.controls_enabled = true
	UiKit.sfx("menu_close")
	_done.emit()


func _set_overworld_hud(on: bool) -> void :
	var hud: = Game.get_hud()
	if hud != null and hud.has_method("set_overworld_hud_visible"):
		hud.set_overworld_hud_visible(on)




func _choose(sid: String, items: Array) -> String:
	screen = sid
	_dialog.close()
	_entry.visible = false
	_list.set_items(items)
	_list.active = true
	_set_hints()
	_content.queue_redraw()
	var id: String = await _chosen
	_list.active = false
	return id


func _ask_code(sid: String, title_text: String, alphabet: String, length: int, variant: String) -> String:
	screen = sid
	_list.active = false
	_dialog.close()
	_entry.variant = variant
	_set_hints()
	_content.queue_redraw()
	var s: String = await _entry.ask_code(title_text, alphabet, length)
	return s


func _show_waiting(msg: String) -> void :
	screen = "waiting"
	_context.text = msg
	_list.set_items([{"id": "cancel", "label": "CANCEL"}])
	_list.active = true
	_set_hints()
	_content.queue_redraw()


func _say(lines: Array) -> void :
	_list.active = false
	await _dialog.say("", lines)
	_content.queue_redraw()


func _peer_name() -> String:
	var peer = net.peer if net != null else null
	if peer is Dictionary and String(peer.get("name", "")) != "":
		return String(peer["name"])
	return "your friend"





func _draw() -> void :
	ClubUi.draw_frame(self)
	ClubUi.draw_footer(self, "ROOM %s · PIN %s" % [_room, _pin] if _room != ""\
	else "ONLINE PLAY")


func _draw_screen(ci: CanvasItem) -> void :
	match screen:
		"mode", "save":
			_draw_mode(ci)
		"role":
			_draw_role(ci)
		"waiting":
			_draw_wait(ci)
		"message":
			_draw_mode(ci)
	if screen == "save" or screen == "message":
		ci.draw_rect(ClubUi.CONTENT, Color(15 / 255.0, 23 / 255.0, 42 / 255.0, 0.45))


func _card(ci: CanvasItem, r: Rect2) -> void :
	ci.draw_style_box(ClubUi.card_box(), r)


func _kicker(ci: CanvasItem, at: Vector2, text: String, col: = UiKit.SLATE_500) -> void :
	ci.draw_string(UiKit.pixel_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)


func _wrap(ci: CanvasItem, text: String, at: Vector2, width: float, fs: int, col: = UiKit.SLATE_500) -> void :
	var f: = UiKit.body_font()
	var line: = ""
	var y: = at.y + fs
	for w in text.split(" "):
		var test: = (line + " " + w).strip_edges()
		if f.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width and line != "":
			ci.draw_string(f, Vector2(at.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, width, fs, col)
			y += fs + 3
			line = w
		else:
			line = test
	if line != "":
		ci.draw_string(f, Vector2(at.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, width, fs, col)


func _pill(ci: CanvasItem, r: Rect2, text: String, bg: Color, fg: Color) -> void :
	ci.draw_style_box(ClubUi.box(bg, Color.TRANSPARENT, 0, 999), r)
	ci.draw_string(UiKit.header_font(), Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 4), 
		text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, fg)


func _draw_mode(ci: CanvasItem) -> void :
	_card(ci, ClubUi.INFO_CARD)
	_card(ci, ClubUi.MENU_CARD)

	_kicker(ci, Vector2(99, 126), "ONLINE")
	_pill(ci, Rect2(ClubUi.INFO_CARD.end.x - 98, 116, 78, 20), "ONLINE", UiKit.SLATE_100, UiKit.SLATE_700)
	ci.draw_style_box(ClubUi.box(UiKit.accent(), UiKit.accent_border(), 0, 9), 
		Rect2(99, 150, 64, 64))
	ci.draw_string(UiKit.header_font(), Vector2(99, 193), "⇄", HORIZONTAL_ALIGNMENT_CENTER, 64, 30, Color.WHITE)
	ci.draw_string(UiKit.header_font(), Vector2(99, 258), "PLAY WITH A FRIEND", HORIZONTAL_ALIGNMENT_LEFT, 
		370, 24, UiKit.SLATE_900)
	_wrap(ci, "Open a room on one game, type its code and PIN on the other, then trade POKéMON or challenge your friend to a battle.", 
		Vector2(99, 270), 370, 12)
	var items: = ["At least 2 POKéMON in your party.", 
		"Trade one POKéMON each, or choose your battle team.", 
		"A direct link. No account, no friend list, no chat."]
	for i in items.size():
		var y: = 336.0 + i * 34.0
		ci.draw_circle(Vector2(109, y - 4), 9, UiKit.accent_light())
		ci.draw_string(UiKit.header_font(), Vector2(105, y), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 
			UiKit.accent_dark())
		_wrap(ci, items[i], Vector2(126, y - 12), 320, 11, UiKit.SLATE_700)
	var steps: = ["SAVE YOUR GAME", "ROOM + PIN", "TRADE OR BATTLE"]
	for i in steps.size():
		var y: = 470.0 + i * 30.0
		_kicker(ci, Vector2(99, y), "0%d" % (i + 1), UiKit.accent())
		ci.draw_string(UiKit.header_font(), Vector2(130, y), steps[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 
			UiKit.SLATE_700)
	ci.draw_style_box(ClubUi.box(Color("f8fafc"), UiKit.SLATE_200, 1, 8), Rect2(99, 566, 382, 38))
	_wrap(ci, "You need at least 2 POKéMON in your party to play online.", Vector2(110, 574), 360, 11, 
		UiKit.SLATE_700)

	_kicker(ci, Vector2(531, 126), "WHAT WOULD YOU LIKE TO DO?")
	_pill(ci, Rect2(ClubUi.MENU_CARD.end.x - 110, 116, 90, 20), "WITH FRIENDS", UiKit.SLATE_100, UiKit.SLATE_700)
	var subs: = ["Link with a friend and swap one POKéMON each.", "Challenge a friend with your chosen team.", ""]
	var tags: = ["", "", ""]
	for i in _list.items.size():
		var it: Dictionary = _list.items[i]
		var r: = Rect2(ClubUi.MODE_ROW.position.x, ClubUi.MODE_ROW.position.y + i * ClubUi.MODE_PITCH, 
			ClubUi.MODE_ROW.size.x, ClubUi.MODE_ROW.size.y)
		var sel: = i == _list.index and _list.active
		var dis: = bool(it.get("disabled", false))
		var sb: = ClubUi.card_box(UiKit.card_highlight() if sel else Color.WHITE, 
			UiKit.accent_border() if sel else UiKit.SLATE_200, 12)
		sb.set_border_width_all(2 if sel else 1)
		ci.draw_style_box(sb, r)
		if sel:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 16, r.position.y + 24), 
				Vector2(r.position.x + 26, r.position.y + 32), Vector2(r.position.x + 16, r.position.y + 40)]), 
				UiKit.accent())
		var title: = String(it.get("label", ""))
		ci.draw_string(UiKit.header_font(), Vector2(r.position.x + 36, r.position.y + 32), title, 
			HORIZONTAL_ALIGNMENT_LEFT, 400, 20, UiKit.SLATE_500 if dis else UiKit.SLATE_900)
		if subs[i] != "":
			_wrap(ci, subs[i], Vector2(r.position.x + 36, r.position.y + 34), 460, 11, 
				UiKit.SLATE_500 if dis else UiKit.SLATE_500)
		if tags[i] != "":
			_pill(ci, Rect2(r.end.x - 150, r.position.y + 22, 54, 20), tags[i], UiKit.SLATE_100, UiKit.SLATE_500)
		var gl: = "—" if dis else Controls.key_label("pk_back" if title == "CANCEL" else "pk_ok")
		ci.draw_style_box(ClubUi.box(UiKit.SLATE_100, Color.TRANSPARENT, 0, 4), 
			Rect2(r.end.x - 76, r.position.y + 22, 58, 20))
		ci.draw_string(UiKit.body_font(), Vector2(r.end.x - 76, r.position.y + 36), gl, 
			HORIZONTAL_ALIGNMENT_CENTER, 58, 11, UiKit.SLATE_500)
	_kicker(ci, Vector2(547, 610), "1 POKéMON EACH · PARTY ONLY")
	var press: = "PRESS %s ON TRADE" % Controls.key_label("pk_ok")
	var pw: = UiKit.pixel_font().get_string_size(press, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	ci.draw_string(UiKit.pixel_font(), Vector2(ClubUi.MENU_CARD.end.x - 20 - pw, 610), press, 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)


func _draw_role(ci: CanvasItem) -> void :
	_kicker(ci, Vector2(80, 130), "TRADE", UiKit.accent())
	ci.draw_string(UiKit.header_font(), Vector2(80, 166), "HOST OR JOIN A ROOM?", HORIZONTAL_ALIGNMENT_LEFT, 
		800, 26, UiKit.SLATE_900)
	ci.draw_string(UiKit.body_font(), Vector2(80, 190), 
		"One player opens the room. The other types its code and PIN.", HORIZONTAL_ALIGNMENT_LEFT, 
		700, 12, UiKit.SLATE_500)
	var tiles: = [ClubUi.HOST_TILE, ClubUi.JOIN_TILE]
	var previews: = [ClubUi.HOST_PREVIEW, ClubUi.JOIN_PREVIEW]
	var titles: = ["HOST A ROOM", "JOIN A ROOM"]
	var blurbs: = [
		"You choose a 4-digit PIN. The game gives you a 6-character room code to read to your friend.", 
		"Your friend reads you their 6-character room code and 4-digit PIN. Type both to connect."]
	var steps: = [
		["Choose a PIN.", "Read out the room code and PIN.", "Wait for the link, then pick a POKéMON."], 
		["Type the 6-character room code.", "Type the 4-digit PIN.", "Wait for the link, then pick a POKéMON."]]
	var prev: = [["ROOM PREVIEW", "K 7 Q X 2 M", "PIN • • • •"], 
		["YOU WILL TYPE", "K 7 Q X 2 M", "PIN • • • •"]]
	for i in 2:
		var r: Rect2 = tiles[i]
		var sel: = i == _list.index and _list.active
		var sb: = ClubUi.card_box(UiKit.card_highlight() if sel else Color.WHITE, 
			UiKit.accent_border() if sel else UiKit.SLATE_200, 16)
		sb.set_border_width_all(3 if sel else 1)
		ci.draw_style_box(sb, r)
		ci.draw_style_box(ClubUi.box(UiKit.accent() if i == 0 else UiKit.SLATE_800, 
			UiKit.accent_border() if i == 0 else UiKit.SLATE_700, 0, 9), Rect2(r.position + Vector2(24, 24), Vector2(64, 64)))
		ci.draw_string(UiKit.header_font(), r.position + Vector2(24, 69), "＋" if i == 0 else "→", 
			HORIZONTAL_ALIGNMENT_CENTER, 64, 30, Color.WHITE)
		ci.draw_string(UiKit.header_font(), r.position + Vector2(24, 128), titles[i], 
			HORIZONTAL_ALIGNMENT_LEFT, 400, 22, UiKit.SLATE_900)
		_wrap(ci, blurbs[i], r.position + Vector2(24, 142), 500, 12)
		for s in 3:
			var y: = r.position.y + 200.0 + s * 30.0
			ci.draw_circle(Vector2(r.position.x + 32, y - 4), 9, UiKit.accent_light())
			ci.draw_string(UiKit.header_font(), Vector2(r.position.x + 28, y), str(s + 1), 
				HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.accent_dark())
			ci.draw_string(UiKit.body_font(), Vector2(r.position.x + 48, y), steps[i][s], 
				HORIZONTAL_ALIGNMENT_LEFT, 470, 11, UiKit.SLATE_700)
		var pr: Rect2 = previews[i]
		ci.draw_style_box(ClubUi.box(Color("f8fafc"), UiKit.SLATE_200, 1, 8), pr)
		_kicker(ci, pr.position + Vector2(12, 17), prev[i][0])
		ci.draw_string(UiKit.pixel_font(), pr.position + Vector2(12, 36), prev[i][1], 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.SLATE_900)
		ci.draw_string(UiKit.pixel_font(), pr.position + Vector2(12, 48), String(prev[i][2]), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)

	var br: = ClubUi.BACK_ROW
	ci.draw_style_box(ClubUi.card_box(Color.WHITE, UiKit.SLATE_200, 12), br)
	ci.draw_string(UiKit.header_font(), br.position + Vector2(24, 32), "BACK", HORIZONTAL_ALIGNMENT_LEFT, 
		-1, 16, UiKit.SLATE_900)
	ci.draw_style_box(ClubUi.box(UiKit.SLATE_100, Color.TRANSPARENT, 0, 4), 
		Rect2(br.end.x - 74, br.position.y + 15, 58, 20))
	ci.draw_string(UiKit.body_font(), Rect2(br.end.x - 74, br.position.y + 15, 58, 20).position + Vector2(0, 14), 
		Controls.key_label("pk_back"), HORIZONTAL_ALIGNMENT_CENTER, 58, 11, UiKit.SLATE_500)


func _draw_wait(ci: CanvasItem) -> void :
	var join: = _room != "" and _context.text.begins_with("Connecting")
	_card(ci, ClubUi.ROOM_CARD)
	_card(ci, ClubUi.NEXT_CARD)
	_kicker(ci, Vector2(99, 130), "CONNECTING" if join else "ROOM READY")
	_pill(ci, Rect2(ClubUi.ROOM_CARD.end.x - 155, 118, 136, 24), "CONNECTING" if join else "WAITING", 
		Color("ecfdf5"), UiKit.GREEN)
	_kicker(ci, Vector2(99, 162), "REACHING THE ROOM" if join else "GIVE YOUR FRIEND BOTH CODES", 
		UiKit.SLATE_500)
	ci.draw_string(UiKit.pixel_font(), Vector2(99, 214), _room if _room != "" else "K7QX2M", 
		HORIZONTAL_ALIGNMENT_LEFT, 522, 32, UiKit.SLATE_900)
	if not join:
		ci.draw_string(UiKit.body_font(), Vector2(99, 252), "OR READ IT OUT LOUD", 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.SLATE_500)
	else:
		ci.draw_string(UiKit.body_font(), Vector2(99, 252), "YOU TYPED THIS CODE", 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.SLATE_500)
	ci.draw_string(UiKit.body_font(), Vector2(99, 286), "PIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	var pin_txt: = ""
	for ch in _pin:
		pin_txt += ch + " "
	ci.draw_string(UiKit.pixel_font(), Vector2(150, 288), pin_txt.strip_edges(), 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.SLATE_900)
	var pulse: = 0.5 + 0.5 * sin(_t * TAU / 1.4)
	ci.draw_circle(Vector2(105, 318), 5, Color(UiKit.AMBER, 0.5 + 0.5 * pulse))
	ci.draw_string(UiKit.header_font(), Vector2(118, 324), 
		"Connecting to the room…" if join else "Waiting for a friend…", HORIZONTAL_ALIGNMENT_LEFT, 
		480, 14, UiKit.SLATE_900)
	_wrap(ci, "Both games must be online at the same time." if join else
		"The room closes when it is full, cancelled, or after 10 minutes.", Vector2(99, 330), 500, 11)
	var fr: = ClubUi.FRIEND_CHECK
	var lines: Array = [
		"Your game is saved and online.", 
		"Connecting to the room…" if join else ("Room %s is open." % _room if _room != "" else "Opening a room…"), 
		"Waiting for the room to answer…" if join else "Waiting for a friend to join…"]
	for i in 3:
		var y: = fr.position.y + 8 + i * 27.0
		ci.draw_string(UiKit.header_font(), Vector2(fr.position.x, y + 4), "✓" if i < 2 else "→", 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.GREEN if i < 2 else UiKit.AMBER)
		ci.draw_string(UiKit.body_font(), Vector2(fr.position.x + 22, y + 4), String(lines[i]), 
			HORIZONTAL_ALIGNMENT_LEFT, 490, 12, UiKit.SLATE_700)
	var sr: = ClubUi.ROOM_SUMMARY
	ci.draw_style_box(ClubUi.box(Color.WHITE, UiKit.SLATE_200, 1, 8), sr)
	for i in 3:
		var cx: = sr.position.x + 14 + i * sr.size.x / 3.0
		_kicker(ci, Vector2(cx, sr.position.y + 13), ["MODE", "ROLE", "POKéMON"][i])
		ci.draw_string(UiKit.header_font(), Vector2(cx, sr.position.y + 30), 
			["TRADE", "JOINING" if join else "HOSTING", "1 EACH"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 
			UiKit.SLATE_900)
	ci.draw_style_box(ClubUi.box(Color.WHITE, UiKit.SLATE_300, 2, 10), Rect2(99, 552, 240, 44))
	ci.draw_string(UiKit.header_font(), Vector2(99, 579), "CANCEL %s" % ("CONNECTION" if join else "ROOM"), 
		HORIZONTAL_ALIGNMENT_CENTER, 240, 14, UiKit.SLATE_900)

	_kicker(ci, Vector2(675, 130), "WHAT HAPPENS NEXT")
	_pill(ci, Rect2(ClubUi.NEXT_CARD.end.x - 80, 118, 60, 20), "1 / 3", UiKit.SLATE_100, UiKit.SLATE_700)
	ci.draw_string(UiKit.header_font(), Vector2(675, 168), "Knock, knock." if join else "Wait for your friend.", 
		HORIZONTAL_ALIGNMENT_LEFT, 500, 20, UiKit.SLATE_900)
	_wrap(ci, "The room will answer when your friend's game accepts the PIN." if join else
		"Your friend types the code and PIN. You both stay on this screen until the link opens.", 
		Vector2(675, 182), 500, 12)
	var wl: = [["1", "GAME SAVED", "Both sides keep a clean save."], 
		["2", ("ROOM + PIN ENTERED" if join else "ROOM OPEN"), "%s · PIN %s" % [_room, _pin]], 
		["3", "CHOOSE A POKéMON", "Only after the link opens."]]
	for i in wl.size():
		var y: = 250.0 + i * 64.0
		var done: = i < 2
		ci.draw_style_box(ClubUi.box(UiKit.accent() if done else Color.WHITE, 
			UiKit.accent_border() if done else UiKit.SLATE_300, 2, 999), Rect2(675, y, 24, 24))
		ci.draw_string(UiKit.header_font(), Vector2(675, y + 17), wl[i][0], HORIZONTAL_ALIGNMENT_CENTER, 24, 
			11, Color.WHITE if done else UiKit.SLATE_500)
		ci.draw_string(UiKit.header_font(), Vector2(711, y + 12), wl[i][1], HORIZONTAL_ALIGNMENT_LEFT, 
			480, 12, UiKit.SLATE_900)
		ci.draw_string(UiKit.body_font(), Vector2(711, y + 27), wl[i][2], HORIZONTAL_ALIGNMENT_LEFT, 
			480, 10, UiKit.SLATE_500)
	ci.draw_string(UiKit.pixel_font(), Vector2(675, 600), "ROOMS EXPIRE AFTER 10 MINUTES", 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)


func _set_hints() -> void :
	if _hints == null:
		return
	match screen:
		"mode", "save":
			_hints.set_hints([[["pk_up", "pk_down"], "Choose"], ["pk_ok", "Select"], ["pk_back", "Back"]])
		"role":
			_hints.set_hints([[["pk_left", "pk_right"], "Choose"], ["pk_ok", "Select"], ["pk_back", "Back"]])
		"pin", "id":
			_hints.set_hints([[["pk_left", "pk_right", "pk_up", "pk_down"], "Move"], ["pk_ok", "Type"], 
				["pk_back", "Delete"], ["pk_start", "End"]])
		"waiting":
			_hints.set_hints([[Controls.key_label("pk_ok") + " / " + Controls.key_label("pk_back"), 
				"Cancel"]])
		"message":
			_hints.set_hints([[Controls.key_label("pk_ok") + " / " + Controls.key_label("pk_back"), 
				"Back to game"]])
		_:
			_hints.set_hints([])
	_hints.custom_minimum_size = _hints.get_combined_minimum_size()
	_hints.size = _hints.custom_minimum_size


func _process(delta: float) -> void :
	_t += delta
	if screen == "waiting":
		_content.queue_redraw()




func _unhandled_input(e: InputEvent) -> void :
	if not _open or _dialog.visible or _entry.visible:
		return
	if trade_screen != null and is_instance_valid(trade_screen):
		return
	if battle_screen != null and is_instance_valid(battle_screen):
		return
	if screen == "mode" or screen == "role":
		if e.is_action_pressed("pk_up"):
			_list.move(-1)
		elif e.is_action_pressed("pk_down"):
			_list.move(1)
		elif screen == "role" and e.is_action_pressed("pk_left"):
			_list.move(-1)
		elif screen == "role" and e.is_action_pressed("pk_right"):
			_list.move(1)
		elif e.is_action_pressed("pk_ok"):
			_list.confirm()
		elif e.is_action_pressed("pk_back"):
			_list.back()
		else:
			return
		_content.queue_redraw()
		get_viewport().set_input_as_handled()
	elif screen == "waiting":
		if e.is_action_pressed("pk_ok") or e.is_action_pressed("pk_back"):
			net.leave()
			get_viewport().set_input_as_handled()




func _start_trade() -> void :
	screen = "trade"
	_trade = TradeSession.new()
	_trade.mirror = net != null and net.has_method("peer_legacy") and net.peer_legacy()
	_trade_finished = false
	_list.active = false
	_entry.visible = false
	_dialog.close()
	_hints.visible = false
	trade_screen = TradeScreen.new()
	trade_screen.net = net
	trade_screen.session = _trade
	trade_screen.peer_name = _peer_name()
	trade_screen.transfer_speed = transfer_speed
	trade_screen.finished.connect(_on_trade_finished)
	add_child(trade_screen)
	_content.queue_redraw()


func _on_trade_msg(msg: Dictionary) -> void :
	if trade_screen == null or not _open or screen != "trade":
		return
	trade_screen.handle(msg)


func _on_trade_finished(result: String) -> void :
	if _trade_finished or not _open or _trade == null:
		return
	_trade_finished = true
	if result == "left":
		net.leave()
		close()
		return
	if result == "cancelled":
		Analytics.track("online_trade_cancelled", {"step": _trade.step_name()})
		await _say(["The trade was cancelled."])
		net.leave()
		close()
		return
	if _trade.mirror:
		var rr: Dictionary = TradeApply.receive(_trade.their_mon)
		if not bool(rr.get("ok", false)):
			await _say(["The transfer failed."])
			net.leave()
			close()
			return
		Analytics.track("online_transfer_done", {"got_species": rr.mon.species, "to_box": bool(rr.get("to_box", false))})
		net.leave()
		close()
		var where: = " It was sent to the PC box." if bool(rr.get("to_box", false)) else ""
		Game._msg("%s received %s!%s" % [Game.state.player_name, String(rr.mon.display_name), where], 3.5)
		return
	var gave: = String(_trade.my_mon.get("species", ""))
	var slot: int = _trade.my_slot
	var r: Dictionary = TradeApply.apply(slot, _trade.their_mon)
	if not bool(r.get("ok", false)):
		await _say(["The trade failed."])
		net.leave()
		close()
		return
	var into: String = String(r.get("evolve_into", ""))
	Analytics.track("online_trade_done", {"gave_species": gave, 
		"got_species": r.mon.species, "evolved": into != ""})
	await trade_screen.play_transfer(r.mon)
	net.leave()
	close()
	if into != "":
		await Progression.trade_evolve(slot, into)


func _on_disabled(id: String) -> void :
	if not _open:
		return
	var msg: = ""
	if screen == "mode" and id == "trade":
		msg = "You need at least two POKéMON to trade."
	if screen == "mode" and id == "battle":
		msg = "You need at least two POKéMON to battle online."
	if msg == "":
		return
	await _say([msg])
	if not _open:
		return
	_list.active = true
	_set_hints()
	_content.queue_redraw()




func _start_battle(role_str: String) -> void :
	screen = "battle"
	_list.active = false
	_entry.visible = false
	_dialog.close()
	_hints.visible = false
	_battle_started = false
	var ob: = OnlineBattle.new()
	if battle_host_script != null:
		ob.host_engine_script = battle_host_script
	if battle_guest_script != null:
		ob.guest_engine_script = battle_guest_script
	ob.finished.connect(_on_battle_finished)
	_ob = ob
	get_tree().root.add_child(ob)
	ob.begin(net, role_str, _peer_name())
	battle_screen = BattleSetupScreen.new()
	battle_screen.net = net
	battle_screen.battle = ob
	battle_screen.peer_name = _peer_name()
	battle_screen.finished.connect(_on_battle_setup_finished)
	add_child(battle_screen)


func _on_battle_setup_finished(result: String) -> void :
	if not _open or _ob == null:
		return
	if result == "loading":
		_battle_started = true
	close()


func _on_battle_finished(result: String) -> void :
	var ob: = _ob
	_ob = null
	if not _open:
		return
	_disconnect_net()
	net.leave()
	var lines: Array = []
	if result == "aborted":
		var text: String = reason_body(String(ob.reason)) if ob != null else ""
		lines = [text if text != "" else "The battle was interrupted."]
	if not lines.is_empty():
		screen = "message"
		await _say(lines)
	close()




func _connect_net() -> void :
	if not net.room_ready.is_connected(_on_room_ready):
		net.room_ready.connect(_on_room_ready)
	if not net.connected.is_connected(_on_connected):
		net.connected.connect(_on_connected)
	if not net.closed.is_connected(_on_closed):
		net.closed.connect(_on_closed)
	if not net.message.is_connected(_on_trade_msg):
		net.message.connect(_on_trade_msg)


func _disconnect_net() -> void :
	if net == null or not is_instance_valid(net):
		return
	if net.room_ready.is_connected(_on_room_ready):
		net.room_ready.disconnect(_on_room_ready)
	if net.connected.is_connected(_on_connected):
		net.connected.disconnect(_on_connected)
	if net.closed.is_connected(_on_closed):
		net.closed.disconnect(_on_closed)
	if net.message.is_connected(_on_trade_msg):
		net.message.disconnect(_on_trade_msg)


func _on_room_ready(id: String) -> void :
	if not _open or screen != "waiting":
		return
	_room = id
	_context.text = "Room %s · PIN %s\nTell your friend both codes.\nWaiting for a friend…" % [_room, _pin]
	_chip.set_room(_room, _pin)
	_chip.position.x = ClubUi.HEADER.end.x - 14.0 - _chip.size.x
	_content.queue_redraw()


func _on_connected(role_str: String) -> void :
	if not _open:
		return
	if kind == "trade":
		_start_trade()
		return
	_start_battle(role_str)


func _on_closed(reason: String) -> void :
	if not _open:
		return
	if _ob != null and not _ob.is_done():
		return
	if _trade != null and _trade.state == TradeSession.State.DONE:
		return
	var text: String = reason_body(reason)
	if text == "":
		close()
		return
	screen = "message"
	_list.active = false
	_set_hints()
	_content.queue_redraw()
	await _dialog.say_error(reason, text)
	close()




static func reason_body(reason: String) -> String:
	var head: = String(REASON_TEXT.get(reason, REASON_TEXT["http"]))
	if head == "":
		return ""
	var advice: = String(REASON_ADVICE.get(reason, ""))
	if advice.contains("%s"):
		advice = advice % String(ProjectSettings.get_setting("application/config/version", ""))
	return head if advice == "" else head + "\n" + advice


func _on_chosen(id: String) -> void :
	if screen == "waiting" and id == "cancel":
		net.leave()
		return
	_chosen.emit(id)


func _on_back() -> void :
	if screen == "waiting":
		net.leave()
		return
	_chosen.emit("back")





func pick(id: String) -> void :
	for i in _list.items.size():
		if String(_list.items[i].get("id", "")) == id:
			_list.index = i
			_list.confirm()
			return



func enter_code(s: String) -> void :
	for i in s.length():
		_entry.type(s[i])
	_entry.finish_now()



func rects() -> Dictionary:
	match screen:
		"save":
			return {"dialog": ClubUi.SAVE_DIALOG, 
				"cancel": Rect2(518, 455, 129, 44), "save": Rect2(655, 455, 197, 44)}
		"mode":
			return {"info": ClubUi.INFO_CARD, "menu": ClubUi.MENU_CARD, 
				"trade": ClubUi.MODE_ROW, 
				"battle": Rect2(531, 227, 654, 64), "cancel": Rect2(531, 299, 654, 64)}
		"role":
			return {"head": ClubUi.ROLE_HEAD, "host": ClubUi.HOST_TILE, "join": ClubUi.JOIN_TILE, 
				"host_preview": ClubUi.HOST_PREVIEW, "join_preview": ClubUi.JOIN_PREVIEW, 
				"back": ClubUi.BACK_ROW}
		"pin", "id":
			return _entry.rects()
		"waiting":
			return {"room": ClubUi.ROOM_CARD, "next": ClubUi.NEXT_CARD, "code": ClubUi.ROOM_CODE, 
				"check": ClubUi.FRIEND_CHECK, "summary": ClubUi.ROOM_SUMMARY}
		"message":
			return {"dialog": ClubUi.ERROR_DIALOG, "message": Rect2(418, 301, 444, 32), 
				"body": Rect2(418, 346, 444, 17), "changed": Rect2(418, 373, 444, 34), 
				"back": Rect2(685, 440, 177, 44)}
	return {}
