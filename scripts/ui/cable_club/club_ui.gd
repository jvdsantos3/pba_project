class_name ClubUi
extends RefCounted







const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
const Dex: = preload("res://scripts/dex.gd")

const W: = 1280.0
const H: = 720.0
const FRAME: = Rect2(64, 36, 1152, 648)
const HEADER: = Rect2(66, 38, 1148, 56)
const CONTENT: = Rect2(80, 108, 1120, 524)
const FOOTER: = Rect2(66, 646, 1148, 36)
const HINT_BOTTOM: = 10.0


const INFO_CARD: = Rect2(80, 108, 420, 524)
const MENU_CARD: = Rect2(516, 108, 684, 524)
const MODE_ROW: = Rect2(531, 155, 654, 64)
const MODE_PITCH: = 72.0

const ROLE_HEAD: = Rect2(80, 108, 1120, 85)
const HOST_TILE: = Rect2(80, 193, 552, 394)
const JOIN_TILE: = Rect2(648, 193, 552, 394)
const HOST_PREVIEW: = Rect2(104, 469, 504, 61)
const JOIN_PREVIEW: = Rect2(672, 469, 504, 61)
const BACK_ROW: = Rect2(80, 582, 1120, 50)

const ROOM_CARD: = Rect2(80, 108, 560, 524)
const NEXT_CARD: = Rect2(656, 108, 544, 524)
const ROOM_CODE: = Rect2(99, 184, 522, 42)
const FRIEND_CHECK: = Rect2(99, 372, 522, 85)
const ROOM_SUMMARY: = Rect2(99, 473, 522, 39)

const CHOOSE_HEAD: = Rect2(80, 108, 1120, 74)
const PARTY_GRID: = Rect2(80, 182, 1120, 326)
const CARD_W: = 340.0
const CARD_H: = 150.0
const GRID_LEFT: = 112.0
const GRID_TOP: = 188.0
const GRID_GAP: = 18.0
const GRID_PITCH_Y: = 170.0
const SPRITE: = 96.0

const POPOVER: = Rect2(400, 217, 480, 307)

const RAIL: = Rect2(80, 108, 332, 528)
const RAIL_ROW: = Rect2(91, 150, 310, 74)
const RAIL_PITCH: = 80.0
const MY_OFFER: = Rect2(428, 136, 368, 368)
const THEIR_OFFER: = Rect2(836, 136, 368, 368)
const SWAP: = Rect2(789, 298, 53, 44)
const OFFER_W: = 368.0
const OFFER_H: = 368.0
const SHEET: = Rect2(428, 522, 772, 114)
const OFFER_SPRITE: = 112.0

const TABLE_TOP: = 136.0
const MID_W: = 40.0
const FRAME_SECS: = 0.11
const CAPTION_BOTTOM: = 70.0
const CAPTION_W: = 760.0

const RESULT: = Rect2(80, 108, 1120, 524)
const CONTINUE_BTN: = Rect2(567, 534, 145, 44)

const SAVE_DIALOG: = Rect2(410, 225, 460, 290)
const ERROR_DIALOG: = Rect2(400, 240, 480, 259)

const HP_TRACK: = Color("dfe2e8")
const MOVE_BG: = Color("eef0f3")
const SEL_RING: = Color(0.878, 0.251, 0.227, 0.35)
const CURSOR_RING: = Color(0.972, 0.972, 0.941, 0.55)
const DROP: = Color(0, 0, 0, 0.18)

const TYPE_COLORS: = {
	"fire": "e0703a", "normal": "a8a878", "flying": "8ea0e8", "electric": "e8b030", 
	"rock": "b8a038", "ground": "d8b868", "grass": "58b858", "poison": "a040a0", 
	"bug": "a8b820", "water": "5890e8", 
}

static var _gray: ShaderMaterial




static func type_color(t: String) -> Color:
	return Color(String(TYPE_COLORS.get(t.to_lower(), "a8a878")))


static func box(bg: Color, border: = Color.TRANSPARENT, width: = 0, radius: = 10) -> StyleBoxFlat:
	var sb: = StyleBoxFlat.new()
	sb.bg_color = bg
	if width > 0:
		sb.border_color = border
		sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	return sb



static func card_box(fill: = Color.WHITE, border: = UiKit.SLATE_200, radius: = 16) -> StyleBoxFlat:
	var sb: = box(fill, border, 1, radius)
	sb.shadow_color = Color(15.0 / 255.0, 23.0 / 255.0, 42.0 / 255.0, 0.07)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func drop_shadow(sb: StyleBoxFlat) -> StyleBoxFlat:
	sb.shadow_color = DROP
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(0, 8)
	return sb


static func label(text: String, size: int, color: = UiKit.INK, font: Font = null, shadow: = false) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font != null else UiKit.body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35) if shadow else Color.TRANSPARENT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l



static func backdrop(alpha: = 0.62) -> ColorRect:
	var c: = ColorRect.new()
	c.color = Color(40.0 / 255.0, 48.0 / 255.0, 64.0 / 255.0, alpha)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c



static func draw_frame(ci: CanvasItem) -> void :
	ci.draw_rect(Rect2(Vector2.ZERO, Vector2(W, H)), Color("020617"))
	var bg: = Color("f8fafc")
	ci.draw_style_box(box(bg, Color.TRANSPARENT, 0, 18), FRAME)

	ci.draw_style_box(box(Color(UiKit.accent(), 0.06), Color.TRANSPARENT, 0, 18), FRAME)
	var i: = 0
	while i < int(FRAME.size.x + FRAME.size.y):
		var p: = FRAME.position + Vector2(float(i), 0)
		ci.draw_line(p, p + Vector2(0, FRAME.size.y), Color(0, 0, 0, 0.012), 10.0)
		i += 20
	var rim: = box(Color.TRANSPARENT, UiKit.SLATE_700, 2, 18)
	ci.draw_style_box(rim, FRAME)



static func draw_footer(ci: CanvasItem, brand: = "ONLINE TRADING") -> void :
	ci.draw_rect(FOOTER, UiKit.SLATE_900)
	ci.draw_rect(Rect2(FOOTER.position, Vector2(FOOTER.size.x, 2)), UiKit.SLATE_700)
	var bw: = UiKit.pixel_font().get_string_size(brand, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	ci.draw_string(UiKit.pixel_font(), Vector2(FOOTER.end.x - 20.0 - bw, FOOTER.position.y + 23.0), 
		brand, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)



static func part_label(p: Dictionary, size: int, bold_size: int) -> Label:
	if bool(p.get("b", false)):
		return label(String(p.get("t", "")), bold_size, UiKit.accent(), UiKit.title_font())
	return label(String(p.get("t", "")), size, UiKit.INK)


static func part_line(parts: Array, size: = 18, bold_size: = 22, center: = false) -> HBoxContainer:
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.alignment = BoxContainer.ALIGNMENT_CENTER if center else BoxContainer.ALIGNMENT_BEGIN
	for p in parts:
		var l: = part_label(p, size, bold_size)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
	return row



static func type_pill(t: String) -> Control:
	var pill: = _Pill.new()
	pill.pill_text = t.to_upper()
	pill.pill_bg = type_color(t)
	var w: = UiKit.body_font().get_string_size(pill.pill_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 16.0
	pill.size = Vector2(ceilf(w), 20)
	pill.custom_minimum_size = pill.size
	return pill


class _Pill extends Control:
	var pill_text: = ""
	var pill_bg: = Color.WHITE

	func _draw() -> void :
		draw_style_box(ClubUi.box(pill_bg, Color.TRANSPARENT, 0, int(size.y * 0.5)), Rect2(Vector2.ZERO, size))
		var f: = UiKit.body_font()
		var b: = (size.y - f.get_height(11)) * 0.5 + f.get_ascent(11)
		draw_string(f, Vector2(0, b), pill_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color.WHITE)



class AnimSprite extends TextureRect:
	var animate: = true
	var _atlas: AtlasTexture
	var _frames: = 1
	var _frame: = 0
	var _t: = 0.0

	func _init() -> void :
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_species(sp: String, shiny: = false) -> void :
		var fr: Dictionary = ClubUi.PokemonSprites.front_frames(sp, shiny)
		var tex: Texture2D = fr.get("texture")
		_frames = maxi(1, int(fr.get("frames", 1)))
		if tex == null:
			return
		_atlas = AtlasTexture.new()
		_atlas.atlas = tex
		_atlas.region = Rect2(0, 0, tex.get_width() / float(_frames), tex.get_height())
		texture = _atlas

	func _process(delta: float) -> void :
		if not animate or _atlas == null or _frames < 2:
			return
		_t += delta
		if _t < ClubUi.FRAME_SECS:
			return
		_t = 0.0
		_frame = (_frame + 1) % _frames
		_atlas.region = Rect2(_frame * _atlas.region.size.x, 0, _atlas.region.size.x, _atlas.region.size.y)


static func hp_bar(ratio: float) -> Control:
	var bar: = _Hp.new()
	bar.hp_ratio = ratio
	bar.custom_minimum_size = Vector2(0, 10)
	return bar


class _Hp extends Control:
	var hp_ratio: = 1.0

	func _draw() -> void :
		draw_style_box(ClubUi.box(ClubUi.HP_TRACK, Color.TRANSPARENT, 0, 6), Rect2(Vector2.ZERO, size))
		var w: = size.x * clampf(hp_ratio, 0.0, 1.0)
		if w <= 0.0:
			return
		draw_style_box(ClubUi.box(UiKit.hp_color(hp_ratio), Color.TRANSPARENT, 0, 6), Rect2(0, 0, w, size.y))


static func badge(n: int) -> Control:
	var b: = _Badge.new()
	b.badge_n = n
	b.size = Vector2(44, 44)
	b.custom_minimum_size = b.size
	return b


class _Badge extends Control:
	var badge_n: = 1

	func _draw() -> void :
		draw_style_box(ClubUi.box(UiKit.accent(), UiKit.INK, 3, 22), Rect2(Vector2.ZERO, size))
		var f: = UiKit.title_font()
		var b: = (size.y - f.get_height(26)) * 0.5 + f.get_ascent(26)
		draw_string(f, Vector2(0, b), str(badge_n), HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color.WHITE)


static func gray_material() -> ShaderMaterial:
	if _gray == null:
		SpikeLog.mark("shader_new:club_ui")
		var sh: = Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tfloat g = dot(c.rgb, vec3(0.299, 0.587, 0.114));\n\tCOLOR = vec4(mix(c.rgb, vec3(g), 0.8), c.a);\n}\n"
		_gray = ShaderMaterial.new()
		_gray.shader = sh
	return _gray


static func tapped(c: Control, cb: Callable) -> void :
	c.gui_input.connect( func(e: InputEvent) -> void :
		if e is InputEventScreenTouch:
			if e.pressed:
				cb.call()
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			if e.device == InputEvent.DEVICE_ID_EMULATION:
				return
			cb.call())


static func glyph_width(glyph: String) -> float:
	if glyph == "":
		return 0.0
	return ceilf(UiKit.body_font().get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 14.0


static func grid_pos(i: int) -> Vector2:
	return Vector2(GRID_LEFT + float(i % 3) * (CARD_W + GRID_GAP), 
		GRID_TOP + float(i / 3) * GRID_PITCH_Y)


static func _ot_name(m) -> String:
	var o: = String(m.owner)
	return o if o != "" else "RED"


static func name_of(d: Dictionary) -> String:
	var n: = String(d.get("nickname", ""))
	return n if n != "" else String(d.get("species", ""))






class Layer extends Control:
	var cb: Callable

	func _init(c: = Callable()) -> void :
		cb = c
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void :
		if cb.is_valid():
			cb.call(self)





class Rows extends RefCounted:
	signal chosen(id: String)
	signal cancelled
	signal disabled_chosen(id: String)

	var items: Array = []
	var index: = 0
	var active: = true
	var cancellable: = true

	func set_items(list: Array) -> void :
		items = list.duplicate(true)
		index = 0
		if not items.is_empty() and bool(items[0].get("disabled", false)):
			move(1)

	func selected_id() -> String:
		return "" if items.is_empty() else String(items[index].get("id", ""))

	func move(d: int) -> void :
		if items.is_empty():
			return
		var i: = index
		for _n in items.size():
			i = wrapi(i + d, 0, items.size())
			if not bool(items[i].get("disabled", false)):
				break
		if i != index and not bool(items[i].get("disabled", false)):
			index = i
			UiKit.sfx("cursor")

	func confirm() -> void :
		if items.is_empty():
			return
		if bool(items[index].get("disabled", false)):
			UiKit.sfx("error")
			disabled_chosen.emit(selected_id())
			return
		UiKit.sfx("confirm")
		chosen.emit(selected_id())

	func back() -> void :
		if cancellable:
			UiKit.sfx("cancel")
			cancelled.emit()







class Notice extends Control:
	signal _answered(yes: bool)
	signal _dismissed

	var _label: Label
	var _body: = ""
	var _code: = "!"
	var _title: = ""
	var _rect: = ClubUi.ERROR_DIALOG
	var _yes: = false
	var _asking: = false
	var _t: = 0.0
	var _hint: = ""


	func _init() -> void :
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_label = Label.new()
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label.add_theme_font_override("font", UiKit.header_font())
		_label.add_theme_font_size_override("font_size", 16)
		_label.add_theme_color_override("font_color", UiKit.SLATE_900)
		_label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		add_child(_label)
		visible = false


	func _auto() -> bool:
		var d: = get_node_or_null("/root/Debug")
		return d != null and bool(d.get("auto_dialog"))


	func ask_yes_no(_speaker: String, question: String) -> bool:
		_rect = ClubUi.SAVE_DIALOG
		_title = "BEFORE YOU CONNECT"
		_code = "S"
		_body = question
		_asking = true
		_yes = false
		_hint = "SAVING NOW KEEPS YOUR PARTY AND PROGRESS SAFE."
		_open()
		if _auto():
			await get_tree().create_timer(0.2).timeout
			close()
			return true
		var yes: bool = await _answered
		close()
		return yes


	func say(_speaker: String, lines: Array) -> void :
		_rect = Rect2(400, 240, 480, 190)
		_title = "TRADE"
		_code = "!"
		_body = "\n".join(PackedStringArray(lines))
		_asking = false
		_hint = ""
		_open()
		if _auto():
			await get_tree().create_timer(0.2).timeout
			close()
			return
		await _dismissed
		close()


	func say_error(reason: String, text: String) -> void :
		_rect = ClubUi.ERROR_DIALOG
		_title = "CONNECTION ENDED"
		_code = reason_code(reason)
		_body = text
		_asking = false
		_hint = "NOTHING CHANGED. YOUR PARTY AND SAVE ARE UNTOUCHED."
		_open()
		if _auto():
			await get_tree().create_timer(0.2).timeout
			close()
			return
		await _dismissed
		close()


	static func reason_code(reason: String) -> String:
		match reason:
			"left": return "LEFT"
			"http": return "HTTP"
			"expired": return "EXPIRED"
			"bad_pin": return "BAD_PIN"
			"full": return "FULL"
			"timeout": return "TIMEOUT"
			"ice_timeout": return "ICE"
			"not_found": return "NOT_FOUND"
			"version": return "VERSION"
			"kind": return "KIND"
		return "!"


	func _open() -> void :
		visible = true
		_t = 0.0
		_label.text = _body
		_label.visible = _body != ""
		_label.position = _body_pos()
		_label.size = _body_size()
		_label.autowrap_mode = TextServer.AUTOWRAP_OFF if not _asking and _hint == ""\
		else TextServer.AUTOWRAP_WORD_SMART
		UiKit.sfx("menu_open")
		queue_redraw()


	func close() -> void :
		visible = false


	func _body_pos() -> Vector2:
		return Vector2(_rect.position.x + 18, _rect.position.y + 76) if _asking\
		else Vector2(_rect.position.x + 18, _rect.position.y + 61)




	func _body_size() -> Vector2:
		if _asking:
			return Vector2(_rect.size.x - 36, 34)
		return Vector2(_rect.size.x - 36, 66 if _hint != "" else 20)


	func _buttons() -> Array:
		if _asking:
			return [{"id": "cancel", "label": "CANCEL", "rect": Rect2(518, 455, 129, 44), "primary": false}, 
				{"id": "yes", "label": "SAVE & CONTINUE", "rect": Rect2(655, 455, 197, 44), "primary": true}]
		if _hint != "":
			return [{"id": "ok", "label": "BACK TO GAME", "rect": Rect2(685, 440, 177, 44), "primary": true}]
		return [{"id": "ok", "label": "OK", "rect": Rect2(685, 400, 120, 44), "primary": true}]


	func _gui_input(e: InputEvent) -> void :
		var at: = Vector2.INF
		if e is InputEventScreenTouch and e.pressed:
			at = e.position
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed\
		and e.device != InputEvent.DEVICE_ID_EMULATION:
			at = e.position
		if at == Vector2.INF:
			return
		for b in _buttons():
			if (b["rect"] as Rect2).has_point(at):
				_press(String(b["id"]))
				return


	func _unhandled_input(e: InputEvent) -> void :
		if not visible:
			return
		if e.is_action_pressed("pk_ok"):
			_press("yes" if _asking else "ok")
		elif e.is_action_pressed("pk_back"):
			_press("cancel")
		else:
			return
		get_viewport().set_input_as_handled()


	func _press(id: String) -> void :
		UiKit.sfx("confirm" if id != "cancel" else "cancel")
		if _asking:
			_yes = id == "yes"
			_answered.emit(_yes)
		else:
			_dismissed.emit()


	func _process(delta: float) -> void :
		if visible:
			_t += delta
			queue_redraw()


	func _draw() -> void :
		if not visible:
			return
		draw_style_box(ClubUi.box(Color(15 / 255.0, 23 / 255.0, 42 / 255.0, 0.55), 
			Color.TRANSPARENT, 0, 0), Rect2(Vector2.ZERO, Vector2(ClubUi.W, ClubUi.H)))
		draw_style_box(ClubUi.card_box(), _rect)
		draw_style_box(ClubUi.box(UiKit.accent(), Color.TRANSPARENT, 0, 6), 
			Rect2(_rect.position, Vector2(_rect.size.x, 6)))
		var f: = UiKit.header_font()
		var px: = UiKit.pixel_font()
		var x: = _rect.position.x + 18.0
		var y: = _rect.position.y + 22.0
		var er: = Rect2(x, y, 34, 34)
		draw_style_box(ClubUi.box(UiKit.accent() if _code != "!" else UiKit.RED, UiKit.INK, 2, 9), er)
		draw_string(f, Vector2(er.position.x, er.position.y + 24), _code if _code != "!" else "!", 
			HORIZONTAL_ALIGNMENT_CENTER, er.size.x, 18, Color.WHITE)
		draw_string(px, Vector2(x + 46, y + 12), "ONLINE", HORIZONTAL_ALIGNMENT_LEFT, 
			-1, 11, UiKit.SLATE_500)
		draw_string(f, Vector2(x + 46, y + 32), _title, HORIZONTAL_ALIGNMENT_LEFT, 200, 15, 
			UiKit.SLATE_900)
		if _code != "S" and _code != "!":
			var cw: = px.get_string_size(_code, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 10
			draw_style_box(ClubUi.box(UiKit.RED_SOFT, Color("fecaca"), 1, 3), 
				Rect2(_rect.end.x - 18 - cw, y + 4, cw, 18))
			draw_string(px, Vector2(_rect.end.x - 18 - cw, y + 17), _code, 
				HORIZONTAL_ALIGNMENT_CENTER, cw, 10, Color("b91c1c"))
		if _hint != "":
			var nr: = Rect2(x, _rect.position.y + 133, _rect.size.x - 36, 34)
			draw_style_box(ClubUi.box(Color("f8fafc"), UiKit.SLATE_200, 1, 8), nr)
			draw_circle(nr.position + Vector2(15, 17), 8, UiKit.GREEN)
			draw_string(px, nr.position + Vector2(12, 20), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 
				Color.WHITE)
			draw_string(f, nr.position + Vector2(30, 21), _hint, HORIZONTAL_ALIGNMENT_LEFT, 
				nr.size.x - 38, 11, UiKit.SLATE_700)
		for b in _buttons():
			var r: Rect2 = b["rect"]
			var primary: = bool(b["primary"])
			draw_style_box(ClubUi.box(UiKit.accent() if primary else Color.WHITE, 
				UiKit.accent_border() if primary else UiKit.SLATE_300, 2, 10), r)
			draw_string(f, Vector2(r.position.x, r.position.y + 27), String(b["label"]), 
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color.WHITE if primary else UiKit.SLATE_900)





class MonCard extends Control:
	signal tapped(index: int)

	var mon
	var index: = 0
	var base_pos: = Vector2.ZERO
	var cursor: = false
	var selected: = false
	var dimmed: = false
	var off: = false
	var badge: = 0
	var spr: AnimSprite


	func setup(m, i: int) -> void :
		mon = m
		index = i
		size = Vector2(ClubUi.CARD_W, ClubUi.CARD_H)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ClubUi.tapped(self, press)
		spr = AnimSprite.new()
		spr.position = Vector2(12, 26)
		spr.size = Vector2(ClubUi.SPRITE, ClubUi.SPRITE)
		spr.set_species(String(mon.species), bool(mon.shiny))
		add_child(spr)
		var tx: = 120.0
		for t in Array(mon.types):
			var pill: = ClubUi.type_pill(String(t))
			pill.position = Vector2(tx, 70)
			add_child(pill)
			tx += pill.size.x + 5.0
		apply()


	func set_badge(n: int) -> void :
		badge = n
		queue_redraw()


	func set_cursor(on: bool) -> void :
		cursor = on
		apply()


	func set_selected(on: bool) -> void :
		selected = on
		apply()


	func set_dimmed(on: bool) -> void :
		dimmed = on
		apply()


	func set_off(on: bool) -> void :
		off = on
		apply()


	func selectable() -> bool:
		return not off


	func press() -> void :
		if off:
			Audio.ui("sfx/ui/cancel")
			return
		Audio.ui("sfx/ui/cursor")
		tapped.emit(index)


	func apply() -> void :
		position = base_pos + Vector2(0, -3.0 if (cursor or selected) else 0.0)
		modulate.a = 0.35 if dimmed else (0.45 if off else 1.0)
		if spr != null:
			spr.material = ClubUi.gray_material() if off else null
		queue_redraw()


	func _draw() -> void :
		var r: = Rect2(Vector2.ZERO, size)
		if cursor or selected:
			draw_style_box(ClubUi.box(ClubUi.SEL_RING if selected else ClubUi.CURSOR_RING, 
				Color.TRANSPARENT, 0, 14), r.grow(4.0))
		var bg: = UiKit.card_highlight() if selected else Color.WHITE
		var border: = UiKit.accent_border() if selected else UiKit.SLATE_200
		var sb: = ClubUi.card_box(bg, border, 10)
		sb.set_border_width_all(3 if selected else 1)
		draw_style_box(sb, r)
		var f: = UiKit.header_font()
		var x: = 120.0
		var w: = size.x - x - 12.0
		draw_string(f, Vector2(x, 36), String(mon.display_name), HORIZONTAL_ALIGNMENT_LEFT, w, 22, 
			UiKit.SLATE_900)
		draw_string(UiKit.body_font(), Vector2(x, 60), TranslationServer.translate("Lv %d") % int(mon.level), 
			HORIZONTAL_ALIGNMENT_LEFT, w, 13, UiKit.SLATE_500)
		var ratio: = float(mon.hp) / maxf(float(mon.max_hp), 1.0)
		draw_style_box(ClubUi.box(ClubUi.HP_TRACK, Color.TRANSPARENT, 0, 6), Rect2(x, 102, w, 8))
		draw_style_box(ClubUi.box(UiKit.hp_color(ratio), Color.TRANSPARENT, 0, 6), 
			Rect2(x, 102, w * clampf(ratio, 0.0, 1.0), 8))
		draw_string(UiKit.body_font(), Vector2(x, 128), "%d / %d" % [int(mon.hp), int(mon.max_hp)], 
			HORIZONTAL_ALIGNMENT_RIGHT, w, 11, UiKit.SLATE_500)
		if int(mon.hp) <= 0:
			draw_style_box(ClubUi.box(UiKit.SLATE_500, Color.TRANSPARENT, 0, 999), 
				Rect2(size.x - 82, 10, 72, 18))
			draw_string(UiKit.pixel_font(), Vector2(size.x - 82, 24), "FAINTED", 
				HORIZONTAL_ALIGNMENT_CENTER, 72, 10, Color.WHITE)
		if badge > 0:
			draw_style_box(ClubUi.box(UiKit.accent(), UiKit.INK, 3, 22), Rect2(-14, -14, 44, 44))
			draw_string(UiKit.title_font(), Vector2(-14, 18), str(badge), 
				HORIZONTAL_ALIGNMENT_CENTER, 44, 26, Color.WHITE)





class PartyRail extends Control:
	signal tapped(index: int)

	var selected: = -1
	var offered: = -1
	var mons: Array = []
	var _rows: Array[Rect2] = []


	func _init() -> void :
		size = ClubUi.RAIL.size
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ClubUi.tapped(self, _tap)


	func set_party(list: Array) -> void :
		mons = list
		queue_redraw()


	func row_rect(i: int) -> Rect2:
		return Rect2(ClubUi.RAIL_ROW.position.x, ClubUi.RAIL_ROW.position.y + float(i) * ClubUi.RAIL_PITCH, 
			ClubUi.RAIL_ROW.size.x, ClubUi.RAIL_ROW.size.y)


	func _tap() -> void :
		var at: = get_global_mouse_position()
		for i in mons.size():
			if row_rect(i).has_point(at):
				tapped.emit(i)
				return


	func _gui_input(e: InputEvent) -> void :
		var at: = Vector2.INF
		if e is InputEventScreenTouch and e.pressed:
			at = e.position + position
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed\
		and e.device != InputEvent.DEVICE_ID_EMULATION:
			at = e.position + position
		if at == Vector2.INF:
			return
		for i in mons.size():
			if row_rect(i).has_point(at):
				Audio.ui("sfx/ui/cursor")
				tapped.emit(i)
				return


	func _draw() -> void :
		draw_style_box(ClubUi.card_box(), Rect2(Vector2.ZERO, size))
		draw_string(UiKit.pixel_font(), Vector2(11, 22), "YOUR PARTY", HORIZONTAL_ALIGNMENT_LEFT, -1, 
			8, UiKit.SLATE_500)
		draw_style_box(ClubUi.box(UiKit.SLATE_100, UiKit.SLATE_200, 1, 999), 
			Rect2(size.x - 80, 9, 69, 19))
		draw_string(UiKit.header_font(), Vector2(size.x - 80, 23), "%d / 6" % mons.size(), 
			HORIZONTAL_ALIGNMENT_CENTER, 69, 11, UiKit.SLATE_700)
		for i in mons.size():
			var m = mons[i]
			var rr: = row_rect(i)
			var r: = Rect2(rr.position - ClubUi.RAIL.position, rr.size)
			var on: = i == selected
			var sb: = ClubUi.card_box(UiKit.card_highlight() if on else Color.WHITE, 
				UiKit.accent_border() if on else UiKit.SLATE_200, 12)
			sb.set_border_width_all(2 if on else 1)
			draw_style_box(sb, r)
			var icon: = ClubUi.PokemonSprites.icon_fitted(String(m.species), 44, 0.92, m.shiny)
			if icon != null:
				var ir: = Rect2(r.position + Vector2(10, 15), Vector2(44, 44))
				draw_texture_rect(icon, ir, false)
			var f: = UiKit.header_font()
			var x: = r.position.x + 64.0
			draw_string(f, Vector2(x, r.position.y + 24), String(m.display_name), 
				HORIZONTAL_ALIGNMENT_LEFT, 150, 16, UiKit.SLATE_900)
			draw_string(UiKit.body_font(), Vector2(x, r.position.y + 42), TranslationServer.translate("Lv %d") % int(m.level), 
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
			var ratio: = float(m.hp) / maxf(float(m.max_hp), 1.0)
			draw_style_box(ClubUi.box(ClubUi.HP_TRACK, Color.TRANSPARENT, 0, 4), 
				Rect2(x, r.position.y + 48, 140, 6))
			draw_style_box(ClubUi.box(UiKit.hp_color(ratio), Color.TRANSPARENT, 0, 4), 
				Rect2(x, r.position.y + 48, 140 * clampf(ratio, 0.0, 1.0), 6))
			draw_string(UiKit.body_font(), Vector2(x, r.position.y + 68), 
				"%d/%d" % [int(m.hp), int(m.max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.SLATE_500)
			if i == offered:
				draw_style_box(ClubUi.box(UiKit.accent(), Color.TRANSPARENT, 0, 999), 
					Rect2(r.end.x - 86, r.position.y + 10, 76, 18))
				draw_string(UiKit.pixel_font(), Vector2(r.end.x - 86, r.position.y + 23), "OFFERED", 
					HORIZONTAL_ALIGNMENT_CENTER, 76, 10, Color.WHITE)
			if int(m.hp) <= 0:
				draw_style_box(ClubUi.box(Color(255, 255, 255, 0.55), Color.TRANSPARENT, 0, 12), r)
				draw_string(UiKit.pixel_font(), Vector2(r.end.x - 80, r.position.y + 58), "FAINTED", 
					HORIZONTAL_ALIGNMENT_CENTER, 70, 10, UiKit.SLATE_500)





class OfferCard extends Control:
	var who: = "YOUR OFFER"
	var confirmed: = false
	var empty: = false
	var mon
	var peers: = ""
	var foot: = ""


	func _init() -> void :
		size = Vector2(ClubUi.OFFER_W, ClubUi.OFFER_H)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


	func set_offer(m, who_text: String, is_confirmed: = false) -> void :
		mon = m
		who = who_text
		confirmed = is_confirmed
		empty = false
		_build()


	func set_empty(peer_name: String) -> void :
		peers = peer_name
		empty = true
		_build()


	func reveal() -> void :
		pivot_offset = size * 0.5
		scale = Vector2(0.0, 0.9)
		modulate.a = 0.0
		var tw: = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2.ONE, 0.5)
		tw.tween_property(self, "modulate:a", 1.0, 0.5)


	func _build() -> void :
		for c in get_children():
			remove_child(c)
			c.queue_free()
		if empty:
			var sp: = BallSpin.new(64.0)
			sp.position = Vector2((size.x - 64.0) * 0.5, size.y * 0.5 - 80.0)
			add_child(sp)
			return
		var spr: = AnimSprite.new()
		spr.position = Vector2(24, 40)
		spr.size = Vector2(104, 104)
		spr.set_species(String(mon.species), bool(mon.shiny))
		add_child(spr)
		var tx: = 20.0 + ClubUi.OFFER_SPRITE + 12.0
		for t in Array(mon.types):
			var pill: = ClubUi.type_pill(String(t))
			pill.position = Vector2(tx, 88)
			add_child(pill)
			tx += pill.size.x + 5.0


	func _draw() -> void :
		var r: = Rect2(Vector2.ZERO, size)
		if empty:
			var sb: = ClubUi.box(Color(UiKit.PAPER, 0.06), Color(UiKit.PAPER, 0.35), 3, 10)
			sb.border_color = UiKit.SLATE_300
			sb.draw_center = true
			draw_style_box(sb, r)
			var y: = size.y * 0.5 - 80.0
			draw_string(UiKit.header_font(), Vector2(0, y + 100), "Waiting for %s…" % peers, 
				HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, UiKit.SLATE_900)
			draw_string(UiKit.body_font(), Vector2(0, y + 126), "%s is choosing a POKéMON." % peers, 
				HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, UiKit.SLATE_500)
			return
		var sb: = ClubUi.card_box(Color.WHITE, UiKit.GREEN if confirmed else UiKit.INK, 10)
		sb.set_border_width_all(3)
		if confirmed:
			sb.shadow_color = Color(UiKit.GREEN, 0.35)
			sb.shadow_size = 4
		draw_style_box(sb, r)
		var f: = UiKit.header_font()
		draw_string(UiKit.pixel_font(), Vector2(20, 24), who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 
			-1, 11, UiKit.SLATE_500)

		draw_style_box(ClubUi.box(Color("f8fafc"), UiKit.SLATE_200, 1, 8), 
			Rect2(20, 40, ClubUi.OFFER_SPRITE, ClubUi.OFFER_SPRITE - 4.0))
		var x: = 20.0 + ClubUi.OFFER_SPRITE + 12.0
		var w: = size.x - x - 18.0
		draw_string(f, Vector2(x, 52), String(mon.display_name), HORIZONTAL_ALIGNMENT_LEFT, w, 24, 
			UiKit.SLATE_900)
		draw_string(UiKit.body_font(), Vector2(x, 76), TranslationServer.translate("Lv %d") % int(mon.level), 
			HORIZONTAL_ALIGNMENT_LEFT, w, 13, UiKit.SLATE_500)
		var ry: = 158.0
		draw_string(UiKit.body_font(), Vector2(20, ry), "HP", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 
			UiKit.SLATE_500)
		var ratio: = float(mon.hp) / maxf(float(mon.max_hp), 1.0)
		draw_style_box(ClubUi.box(ClubUi.HP_TRACK, Color.TRANSPARENT, 0, 4), Rect2(74, ry - 7, 250, 7))
		draw_style_box(ClubUi.box(UiKit.hp_color(ratio), Color.TRANSPARENT, 0, 4), 
			Rect2(74, ry - 7, 250 * clampf(ratio, 0.0, 1.0), 7))
		draw_string(UiKit.body_font(), Vector2(20, ry + 24), "OT", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 
			UiKit.SLATE_500)
		draw_string(f, Vector2(74, ry + 24), "%s · %s nature" % [ClubUi._ot_name(mon), 
			String(mon.nature).capitalize()], HORIZONTAL_ALIGNMENT_LEFT, 250, 12, UiKit.SLATE_900)
		var my: = 224.0
		var col: = 0
		for id in Array(mon.moves).slice(0, 4):
			var cx: = 20.0 + float(col % 2) * (size.x - 40.0) * 0.5
			var cy: = my + float(col / 2) * 34.0
			draw_style_box(ClubUi.box(ClubUi.MOVE_BG, Color.TRANSPARENT, 0, 8), 
				Rect2(cx, cy, (size.x - 46.0) * 0.5, 28))
			draw_string(UiKit.body_font(), Vector2(cx + 9, cy + 18), 
				String(ClubUi.Dex.move(String(id)).get("name", id)), HORIZONTAL_ALIGNMENT_LEFT, 
				(size.x - 46.0) * 0.5 - 18, 11, UiKit.SLATE_900)
			col += 1

		draw_style_box(ClubUi.box(Color("f8fafc"), UiKit.SLATE_200, 1, 8), 
			Rect2(14, size.y - 46, size.x - 28, 32))
		if confirmed:
			draw_string(UiKit.pixel_font(), Vector2(0, size.y - 24), "✓ CONFIRMED", 
				HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, UiKit.GREEN)
		else:
			var foot_text: = foot if foot != "" else\
			("WAITING FOR %s'S CONFIRM" % peers.to_upper() if peers != "" else "WAITING FOR YOUR CONFIRM")
			draw_string(UiKit.body_font(), Vector2(0, size.y - 25), foot_text, 
				HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, UiKit.SLATE_500)





class BallSpin extends Control:
	var _t: = 0.0

	func _init(px: = 64.0) -> void :
		size = Vector2(px, px)
		custom_minimum_size = size
		pivot_offset = size * 0.5
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void :
		_t += delta
		rotation = fposmod(_t, 1.1) / 1.1 * TAU

	func _draw() -> void :
		var r: = size.x * 0.5
		var c: = Vector2(r, r)
		var border: = maxf(3.0, r * 0.125)
		draw_circle(c, r, UiKit.PAPER)
		draw_colored_polygon(_half(c, r - border, true), UiKit.accent())
		draw_colored_polygon(_half(c, r - border, false), UiKit.PAPER)
		var band: = maxf(3.0, r * 0.16)
		draw_rect(Rect2(c.x - r, c.y - band * 0.5, size.x, band), UiKit.PAPER)
		var btn: = maxf(7.0, r * 0.3)
		draw_circle(c, btn + border * 0.75, UiKit.INK)
		draw_circle(c, btn, UiKit.PAPER)

	func _half(c: Vector2, r: float, top: bool) -> PackedVector2Array:
		var pts: = PackedVector2Array()
		var n: = 24
		for i in n + 1:
			var a: = (PI + PI * float(i) / float(n)) if top else (PI * float(i) / float(n))
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		return pts





class ClubButton extends Control:
	signal pressed

	var text: = ""
	var primary: = false
	var glyph: = ""
	var disabled: = false
	var btn_id: = ""


	func setup(t: String, action: = "", is_primary: = false) -> void :
		text = t
		glyph = Controls.key_label(action) if action != "" else ""
		primary = is_primary
		if size == Vector2.ZERO:
			var f: = UiKit.title_font()
			var w: = 52.0 + f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			if glyph != "":
				w += ClubUi.glyph_width(glyph) + 10.0
			size = Vector2(ceilf(w), 44)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_STOP
		ClubUi.tapped(self, press)


	func press() -> void :
		if disabled:
			Audio.ui("sfx/ui/error")
			return
		Audio.ui("sfx/ui/confirm")
		pressed.emit()



	func _chip_width() -> float:
		if glyph == "":
			return 0.0
		return ceilf(UiKit.body_font().get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, 
			-1, 10).x) + 10.0



	func chip_rect() -> Rect2:
		var gw: = _chip_width()
		if gw == 0.0:
			return Rect2()
		return Rect2(global_position + Vector2(size.x - 10.0 - gw, (size.y - 18.0) * 0.5), 
			Vector2(gw, 18.0))


	func _draw() -> void :
		var bg: = UiKit.accent() if primary else Color.WHITE
		var fg: = Color.WHITE if primary else UiKit.SLATE_900
		draw_style_box(ClubUi.box(bg, UiKit.accent_border() if primary else UiKit.SLATE_300, 2, 10), 
			Rect2(Vector2.ZERO, size))
		if disabled:
			draw_style_box(ClubUi.box(Color(UiKit.SLATE_200, 0.6), Color.TRANSPARENT, 0, 10), 
				Rect2(Vector2.ZERO, size))
			fg = UiKit.SLATE_500
		var f: = UiKit.title_font()
		var x: = 16.0
		var base: = (size.y - f.get_height(14)) * 0.5 + f.get_ascent(14)
		draw_string(f, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, fg)
		if glyph != "":
			var gw: = _chip_width()
			var gx: = size.x - 10.0 - gw
			draw_style_box(ClubUi.box(Color(1, 1, 1, 0.25) if primary else UiKit.SLATE_100, 
				Color.TRANSPARENT, 0, 4), Rect2(gx, (size.y - 18.0) * 0.5, gw, 18.0))
			draw_string(UiKit.body_font(), Vector2(gx, (size.y - 12) * 0.5 + UiKit.body_font().get_ascent(12)), 
				glyph, HORIZONTAL_ALIGNMENT_CENTER, gw, 10, UiKit.accent_dark() if not primary else fg)






class Sheet extends Control:
	signal pressed(id: String)

	var q_box: HBoxContainer
	var btn_box: Control
	var shown: = false


	func _init() -> void :
		position = ClubUi.SHEET.position
		size = ClubUi.SHEET.size
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		q_box = HBoxContainer.new()
		q_box.add_theme_constant_override("separation", 0)
		q_box.position = Vector2(20, 32)
		q_box.size = Vector2(size.x - 40, 44)
		add_child(q_box)
		btn_box = Control.new()
		btn_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(btn_box)


	func set_content(parts: Array, buttons: Array, spinner: = false) -> void :
		q_box.add_child(ClubUi.part_line(parts, 18, 22))
		if spinner:
			var sp: = BallSpin.new(34.0)
			sp.position = Vector2(size.x - 60, 40)
			add_child(sp)
		var place: = {"change": Rect2(620, 35, 132, 44), "cancel": Rect2(490, 35, 129, 44), 
			"trade": Rect2(631, 35, 121, 44), "leave_no": Rect2(490, 35, 129, 44), 
			"leave_yes": Rect2(631, 35, 121, 44), "confirm": Rect2(631, 35, 121, 44)}
		var i: = 0
		for b in buttons:
			var btn: = ClubButton.new()
			var id: = String(b.get("id", ""))
			btn.setup(String(b.get("label", "")), String(b.get("action", "")), 
				bool(b.get("primary", false)))
			btn.btn_id = id
			btn.disabled = bool(b.get("disabled", false))
			btn.size = (place.get(id, Rect2(0, 35, 130, 44)) as Rect2).size
			btn.custom_minimum_size = btn.size
			btn.position = (place.get(id, Rect2(0, 35, 130, 44)) as Rect2).position
			if not place.has(id):
				btn.position.x = size.x - 20 - (i + 1) * 140
			btn.pressed.connect( func() -> void : pressed.emit(id))
			btn_box.add_child(btn)
			i += 1
		shown = true
		queue_redraw()


	func button(id: String) -> ClubButton:
		for c in btn_box.get_children():
			if c is ClubButton and String(c.btn_id) == id:
				return c
		return null


	func slide(on: bool, _instant: = false) -> void :
		shown = on
		visible = on


	func _draw() -> void :
		var sb: = ClubUi.card_box(Color.WHITE, UiKit.SLATE_300, 14)
		sb.set_border_width_all(2)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))





class ConfirmPopover extends Control:
	signal pressed(id: String)

	var q_box: HBoxContainer
	var btn_box: Control
	var mon
	var peer: = "your friend"


	func _init() -> void :
		position = ClubUi.POPOVER.position
		size = ClubUi.POPOVER.size
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		q_box = HBoxContainer.new()
		q_box.add_theme_constant_override("separation", 0)
		q_box.position = Vector2(72, 22)
		q_box.size = Vector2(300, 32)
		add_child(q_box)
		btn_box = Control.new()
		btn_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(btn_box)


	func setup(m, peer_name: String) -> void :
		mon = m
		peer = peer_name
		var spr: = AnimSprite.new()
		spr.position = Vector2(18, 16)
		spr.size = Vector2(48, 48)
		spr.set_species(String(m.species), bool(m.shiny))
		add_child(spr)
		q_box.add_child(ClubUi.part_line([{"t": "OFFER "}, 
			{"t": String(m.display_name).to_upper(), "b": true}, {"t": "?"}], 20, 24))
		for b in [{"id": "cancel", "label": "CANCEL", "rect": Rect2(139, 247, 129, 44), "primary": false}, 
				{"id": "confirm", "label": "CONFIRM OFFER", "rect": Rect2(276, 247, 186, 44), "primary": true}]:
			var btn: = ClubButton.new()
			btn.setup(String(b["label"]), "pk_ok" if bool(b["primary"]) else "pk_back", 
				bool(b["primary"]))
			btn.btn_id = String(b["id"])
			btn.position = (b["rect"] as Rect2).position
			btn.size = (b["rect"] as Rect2).size
			btn.custom_minimum_size = btn.size
			btn.pressed.connect( func() -> void : pressed.emit(String(b["id"])))
			btn_box.add_child(btn)
		queue_redraw()


	func button(id: String) -> ClubButton:
		for c in btn_box.get_children():
			if c is ClubButton and String(c.btn_id) == id:
				return c
		return null


	func _draw() -> void :
		draw_style_box(ClubUi.box(Color(15 / 255.0, 23 / 255.0, 42 / 255.0, 0.45), Color.TRANSPARENT, 0, 0), 
			Rect2(Vector2( - ClubUi.POPOVER.position.x, - ClubUi.POPOVER.position.y), Vector2(ClubUi.W, ClubUi.H)))
		var sb: = ClubUi.card_box()
		sb.set_border_width_all(3)
		sb.border_color = UiKit.INK
		var path: = PackedVector2Array([
			Vector2(14, 0), Vector2(size.x - 14, 0), Vector2(size.x, 14), 
			Vector2(size.x, size.y - 14), Vector2(size.x - 14, size.y), 
			Vector2(14, size.y), Vector2(0, size.y - 14), Vector2(0, 14), Vector2(14, 0)])
		draw_colored_polygon(path, Color.WHITE)
		draw_polyline(path, UiKit.INK, 3.0, true)
		var f: = UiKit.header_font()
		draw_string(UiKit.body_font(), Vector2(72, 60), "%s WILL SEE IT ONLY AFTER YOU CONFIRM" % peer.to_upper(), 
			HORIZONTAL_ALIGNMENT_LEFT, 380, 10, UiKit.SLATE_500)
		var y: = 86.0
		var facts: = [["YOU GIVE", "%s · Lv %d · %s" % [String(mon.display_name).to_upper(), 
			int(mon.level), "/".join(PackedStringArray(Array(mon.types).map( func(t): return String(t).to_upper())))]], 
			["YOU GET", "%s's offer — not seen yet" % peer], 
			["HP", "%d / %d" % [int(mon.hp), int(mon.max_hp)]], 
			["OT", "%s · %s NATURE" % [ClubUi._ot_name(mon), String(mon.nature).to_upper()]]]
		for row in facts:
			draw_string(UiKit.body_font(), Vector2(18, y), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, 
				90, 10, UiKit.SLATE_500)
			draw_string(f, Vector2(110, y), String(row[1]), HORIZONTAL_ALIGNMENT_LEFT, 
				size.x - 128, 12, UiKit.SLATE_900)
			y += 27.0
		draw_style_box(ClubUi.box(Color("fffbeb"), Color("fde68a"), 1, 8), Rect2(18, 200, size.x - 36, 36))
		draw_circle(Vector2(31, 218), 8, Color("f59e0b"))
		draw_string(f, Vector2(31, 222), "!", HORIZONTAL_ALIGNMENT_CENTER, 0, 10, Color.WHITE)
		draw_string(UiKit.body_font(), Vector2(44, 215), 
			"Changing your offer later resets both sides' confirmations.", HORIZONTAL_ALIGNMENT_LEFT, 
			size.x - 66, 9, Color("92400e"))
		draw_string(UiKit.body_font(), Vector2(44, 228), 
			"The swap is final once both of you confirm.", HORIZONTAL_ALIGNMENT_LEFT, 
			size.x - 66, 9, Color("92400e"))




class Caption extends Control:
	var _lines: Array = []

	func _init() -> void :
		size = Vector2(ClubUi.CAPTION_W, 70)
		modulate.a = 0.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE


	func set_lines(lines: Array) -> void :
		_lines = lines
		size.y = 70.0 + maxf(0.0, float(lines.size() - 1)) * 26.0
		position = Vector2((ClubUi.W - ClubUi.CAPTION_W) * 0.5, ClubUi.H - ClubUi.CAPTION_BOTTOM - size.y)
		queue_redraw()

	func _draw() -> void :
		draw_style_box(ClubUi.card_box(Color.WHITE, UiKit.INK, 14), Rect2(Vector2.ZERO, size))
		var y: = 30.0
		for line in _lines:
			var x: = 26.0
			for p in line:
				var bold: = bool(p.get("b", false))
				var txt: = String(p.get("t", ""))
				var f: = UiKit.title_font() if bold else UiKit.body_font()
				var fs: = 24 if bold else 20
				draw_string(f, Vector2(x, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 
					UiKit.accent() if bold else UiKit.SLATE_900)
				x += f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			y += 26.0


static func hint_bar(hints: Array) -> PkHintBar:
	var bar: = PkHintBar.new()
	bar.show_background = false
	bar.set_hints(hints)
	bar.custom_minimum_size = bar.get_combined_minimum_size()
	bar.size = bar.custom_minimum_size
	bar.position = Vector2(CONTENT.position.x, FOOTER.position.y + 4)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


class Spark extends Control:
	var ang: = 0.0

	func _init() -> void :
		size = Vector2(10, 10)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void :
		queue_redraw()

	func _draw() -> void :
		var pts: = PackedVector2Array()
		for k in 4:
			pts.append(Vector2(5, 5) + Vector2(cos(ang + float(k) * PI * 0.5), 
				sin(ang + float(k) * PI * 0.5)) * 7.0)
		draw_colored_polygon(pts, Color("fff7c0"))







class TopBar extends Panel:
	var where: Label
	var sub: Label
	var peer: Label
	var dot: Dot

	func _init() -> void :
		add_theme_stylebox_override("panel", UiKit.glass(0.55, 14))
		position = Vector2(40, 22)
		size = Vector2(ClubUi.W - 80.0, 64)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row: = HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 22
		row.offset_right = -22
		row.add_theme_constant_override("separation", 16)
		add_child(row)
		where = ClubUi.label("ONLINE", 30, UiKit.PAPER, UiKit.title_font())
		where.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(where)
		sub = ClubUi.label("", 16, Color(UiKit.PAPER, 0.75))
		sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(sub)
		var grow: = Control.new()
		grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(grow)
		var chip: = PanelContainer.new()
		var psb: = ClubUi.box(Color(UiKit.PAPER, 0.1), Color.TRANSPARENT, 0, 999)
		psb.content_margin_left = 16
		psb.content_margin_right = 16
		psb.content_margin_top = 8
		psb.content_margin_bottom = 8
		chip.add_theme_stylebox_override("panel", psb)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(chip)
		var inner: = HBoxContainer.new()
		inner.add_theme_constant_override("separation", 10)
		chip.add_child(inner)
		dot = Dot.new()
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inner.add_child(dot)
		peer = ClubUi.label("", 18, UiKit.PAPER)
		peer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		inner.add_child(peer)

	func set_peer(text: String, ok: bool) -> void :
		peer.text = text
		dot.ok = ok


class Dot extends Control:
	var ok: = false
	var _t: = 0.0

	func _init() -> void :
		custom_minimum_size = Vector2(10, 10)
		size = Vector2(10, 10)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void :
		_t += delta
		queue_redraw()

	func _draw() -> void :
		var c: = Vector2(5, 5)
		if ok:
			draw_circle(c, 5.0, UiKit.GREEN)
			return
		draw_circle(c, 5.0, UiKit.AMBER)
		var p: = fposmod(_t, 1.4) / 1.4
		draw_arc(c, 5.0 + 10.0 * p, 0.0, TAU, 24, Color(UiKit.AMBER, 0.7 * (1.0 - p)), 2.0, true)


class Ask extends Control:
	var title: Label
	var sub: Label

	func _init() -> void :
		position = Vector2(0, 104)
		size = Vector2(ClubUi.W, 80)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		title = ClubUi.label("", 34, UiKit.PAPER, UiKit.title_font(), true)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.size = Vector2(ClubUi.W, 44)
		add_child(title)
		sub = ClubUi.label("", 18, Color(UiKit.PAPER, 0.8))
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.position = Vector2(0, 44)
		sub.size = Vector2(ClubUi.W, 24)
		add_child(sub)

	func set_text(t: String, s: = "") -> void :
		title.text = t
		sub.text = s
		sub.visible = s != ""
