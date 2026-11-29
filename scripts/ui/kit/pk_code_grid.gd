class_name PkCodeGrid
extends Control






signal done(value: String)

const FRAME: = Rect2(64, 36, 1152, 648)
const CODE_CARD: = Rect2(80, 108, 700, 524)
const SIDE_CARD: = Rect2(796, 108, 404, 524)
const SLOT_Y: = 226.0
const SLOT_W: = 52.0
const SLOT_H: = 56.0
const SLOT_PITCH: = 62.0
const GRID_X: = 99.0
const GRID_Y: = 298.0
const KEY_W: = 79.0
const KEY_H: = 40.0
const KEY_PITCH_X: = 83.0
const KEY_PITCH_Y: = 46.0
const COLS: = 8
const NOTE: = Rect2(99, 538, 662, 34)
const SUMMARY: = Rect2(99, 454, 662, 59)

var keys: Array = []
var max_len: = 4
var value: = ""
var cursor: = 0
var alphabet: = ""

var variant: = "host_pin"
var title: = ""
var help: = ""
var _armed: = -1


func _init() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	UiKit.setup_input()
	visible = false



func ask_code(title_text: String, alpha: String, length: int) -> String:
	title = title_text
	alphabet = alpha
	max_len = length
	value = ""
	cursor = 0
	keys = []
	for ch in alpha:
		keys.append(ch)
	keys.append("DEL")
	keys.append("END")
	visible = true
	_armed = Engine.get_process_frames()
	queue_redraw()
	var out: String = await done
	visible = false
	return out


func type(ch: String) -> void :
	if ch == "DEL":
		delete()
		return
	if ch == "END":
		finish_now()
		return
	if value.length() >= max_len:
		return
	value += ch
	Audio.ui("sfx/ui/text_blip")
	queue_redraw()


func delete() -> void :
	if value.is_empty():
		Audio.ui("sfx/ui/cancel")
		done.emit("")
		return
	value = value.substr(0, value.length() - 1)
	Audio.ui("sfx/ui/cancel")
	queue_redraw()


func finish_now() -> void :
	Audio.ui("sfx/ui/confirm")
	done.emit(value)


func _unhandled_input(e: InputEvent) -> void :
	if not visible or Engine.get_process_frames() == _armed:
		return
	var used: = true
	if e.is_action_pressed("pk_left"):
		cursor = wrapi(cursor - 1, 0, keys.size())
	elif e.is_action_pressed("pk_right"):
		cursor = wrapi(cursor + 1, 0, keys.size())
	elif e.is_action_pressed("pk_up"):
		cursor = wrapi(cursor - COLS, 0, keys.size())
	elif e.is_action_pressed("pk_down"):
		cursor = wrapi(cursor + COLS, 0, keys.size())
	elif e.is_action_pressed("pk_ok"):
		type(String(keys[cursor]))
	elif e.is_action_pressed("pk_start"):
		finish_now()
	elif e.is_action_pressed("pk_back"):
		delete()
	else:
		used = false
	if used:
		queue_redraw()
		get_viewport().set_input_as_handled()


func _gui_input(e: InputEvent) -> void :
	var at: = Vector2.INF
	if e is InputEventScreenTouch and e.pressed:
		at = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed\
	and e.device != InputEvent.DEVICE_ID_EMULATION:
		at = e.position
	if at == Vector2.INF:
		return
	for i in keys.size():
		if _key_rect(i).has_point(at):
			cursor = i
			Audio.ui("sfx/ui/cursor")
			type(String(keys[i]))
			queue_redraw()
			return


func _key_rect(i: int) -> Rect2:
	return Rect2(GRID_X + float(i % COLS) * KEY_PITCH_X, 
		GRID_Y + float(i / COLS) * KEY_PITCH_Y, KEY_W, KEY_H)



func rects() -> Dictionary:
	return {"code_card": CODE_CARD, "side_card": SIDE_CARD, 
		"slot0": Rect2(GRID_X, SLOT_Y, SLOT_W, SLOT_H), 
		"grid": Rect2(GRID_X, GRID_Y, 662, 
			KEY_PITCH_Y * float(ceili(keys.size() / float(COLS)) - 1) + KEY_H), 
		"key0": _key_rect(0), "note": NOTE, "summary": SUMMARY}


func _step_text() -> String:
	match variant:
		"join_id": return "JOIN A ROOM · STEP 1 OF 2"
		"join_pin": return "JOIN A ROOM · STEP 2 OF 2"
		_: return "HOST A ROOM"


func _help_text() -> String:
	match variant:
		"join_id": return "Type the 6-character code your friend reads to you. It never contains 0, O, 1, I or L."
		"join_pin": return "Type the 4-digit PIN your friend chose for this room."
		_: return "Pick a PIN only you and your friend will know. Read it out together with the room code."


func _side_lines() -> Array:
	match variant:
		"join_id":
			return [["ROOM CODE", "6 CHARACTERS", "No 0, O, 1, I or L — they are left out on purpose."], 
				["NEXT", "THE 4-DIGIT PIN", "Your friend chooses it when they host the room."]]
		"join_pin":
			return [["ROOM CODE", "K7QX2M", "Already entered. The PIN is the last step."], 
				["BEFORE YOU CONNECT", "SAVE IS DONE", "Both sides keep their pre-trade save until the commit."]]
		_:
			return [["YOU WILL GET", "A ROOM CODE", "6 characters, like K7QX2M. Read it to your friend."], 
				["THE PIN", "4 DIGITS", "It protects the room. Do not post it publicly."]]


func _draw() -> void :
	draw_style_box(ClubUi.card_box(), CODE_CARD)
	draw_style_box(ClubUi.card_box(), SIDE_CARD)

	var px: = UiKit.pixel_font()
	var f: = UiKit.header_font()
	draw_string(px, Vector2(99, 132), _step_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	draw_string(px, Vector2(599, 132), "%d CHARACTERS" % max_len, HORIZONTAL_ALIGNMENT_RIGHT, 160, 11, 
		UiKit.SLATE_500)
	draw_string(f, Vector2(99, 176), title, HORIZONTAL_ALIGNMENT_LEFT, 660, 28, UiKit.SLATE_900)
	_draw_wrapped(help if help == "" else _help_text(), Vector2(99, 194), 660, 12, UiKit.SLATE_500)

	for i in max_len:
		var r: = Rect2(GRID_X + float(i) * SLOT_PITCH, SLOT_Y, SLOT_W, SLOT_H)
		var filled: = i < value.length()
		var caret: = i == mini(value.length(), max_len - 1)
		var bg: = Color.WHITE if filled else UiKit.SLATE_100
		var border: = UiKit.accent_border() if filled or caret else UiKit.SLATE_300
		var sb: = ClubUi.box(bg, border, 2 if (filled or caret) else 1, 8)
		draw_style_box(sb, r)
		var shown: = value[i] if filled else "·"
		draw_string(UiKit.pixel_font(), Vector2(r.position.x, r.position.y + 38), shown, 
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, UiKit.SLATE_900 if filled else UiKit.SLATE_300)

	for i in keys.size():
		var r: = _key_rect(i)
		var sel: = i == cursor
		var cmd: = String(keys[i]) in ["DEL", "END"]
		var sb: = ClubUi.box(UiKit.accent() if sel else (UiKit.SLATE_100 if cmd else Color.WHITE), 
			UiKit.accent_border() if sel else UiKit.SLATE_200, 2 if sel else 1, 8)
		draw_style_box(sb, r)
		draw_string(f, Vector2(r.position.x, r.position.y + (28 if cmd else 27)), 
			String(keys[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16 if cmd else 20, 
			UiKit.WHITE if sel else UiKit.SLATE_900)

	var nb: = ClubUi.box(UiKit.SLATE_100, UiKit.SLATE_200, 1, 8)
	draw_style_box(nb, NOTE)
	draw_circle(NOTE.position + Vector2(16, 17), 8, UiKit.SLATE_300)
	draw_string(f, NOTE.position + Vector2(13, 21), "i", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 
		UiKit.SLATE_700)
	_draw_wrapped("Only share these codes with the person you are trading with. The PIN is not stored anywhere.", 
		NOTE.position + Vector2(32, 14), NOTE.size.x - 40, 10, UiKit.SLATE_500)

	if variant != "join_id":
		draw_style_box(ClubUi.box(Color.WHITE, UiKit.SLATE_200, 1, 10), SUMMARY)
		var cols: = ["MODE", "ROLE", "ROOM", "SAVE"]
		var vals: = ["TRADE", "HOST" if variant == "host_pin" else "JOIN", 
			"AFTER END" if variant == "host_pin" else "K7QX2M", "READY"]
		for i in 4:
			var cx: = SUMMARY.position.x + 18 + float(i) * SUMMARY.size.x / 4.0
			draw_string(px, Vector2(cx, SUMMARY.position.y + 22), cols[i], 
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
			draw_string(f, Vector2(cx, SUMMARY.position.y + 42), vals[i], 
				HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.SLATE_900)

	draw_string(px, Vector2(99, 606), "ARROWS MOVE · Z TYPE · X DELETE · START END", 
		HORIZONTAL_ALIGNMENT_LEFT, 560, 11, UiKit.SLATE_500)
	draw_string(f, Vector2(599, 606), "%d / %d" % [value.length(), max_len], 
		HORIZONTAL_ALIGNMENT_RIGHT, 160, 14, UiKit.SLATE_700)

	draw_string(px, SIDE_CARD.position + Vector2(19, 24), "GOOD TO KNOW", HORIZONTAL_ALIGNMENT_LEFT, 
		-1, 11, UiKit.SLATE_500)
	var y: = SIDE_CARD.position.y + 52.0
	for block in _side_lines():
		draw_string(px, Vector2(SIDE_CARD.position.x + 19, y), String(block[0]), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.accent())
		draw_string(f, Vector2(SIDE_CARD.position.x + 19, y + 24), String(block[1]), 
			HORIZONTAL_ALIGNMENT_LEFT, 366, 18, UiKit.SLATE_900)
		_draw_wrapped(String(block[2]), Vector2(SIDE_CARD.position.x + 19, y + 34), 366, 10, 
			UiKit.SLATE_500)
		y += 92.0

	var steps: = ["Choose the PIN and press END.", "Wait for your friend to join.", 
		"Pick one POKéMON and confirm."] if variant == "host_pin" else\
		["Type the room code.", "Type the PIN on the next screen.", "You are connected."]
	var sy: = SIDE_CARD.end.y - 150.0
	for i in steps.size():
		draw_circle(Vector2(SIDE_CARD.position.x + 28, sy + i * 30.0), 10, UiKit.accent_light())
		draw_string(f, Vector2(SIDE_CARD.position.x + 23, sy + i * 30.0 + 5), str(i + 1), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.accent_dark())
		draw_string(UiKit.body_font(), Vector2(SIDE_CARD.position.x + 46, sy + i * 30.0 + 5), 
			steps[i], HORIZONTAL_ALIGNMENT_LEFT, 330, 12, UiKit.SLATE_700)
	draw_string(px, Vector2(SIDE_CARD.position.x + 19, SIDE_CARD.end.y - 22), 
		"ROOMS EXPIRE AFTER 10 MINUTES", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)


func _draw_wrapped(text: String, at: Vector2, width: float, fs: int, col: Color) -> void :
	var f: = UiKit.body_font()
	var words: = text.split(" ")
	var line: = ""
	var y: = at.y + fs
	for w in words:
		var test: = (line + " " + w).strip_edges()
		if f.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width and line != "":
			draw_string(f, Vector2(at.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, width, fs, col)
			y += fs + 3
			line = w
		else:
			line = test
	if line != "":
		draw_string(f, Vector2(at.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, width, fs, col)
