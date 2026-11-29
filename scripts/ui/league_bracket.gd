extends CanvasLayer






signal closed

const ART: = "res://assets/ui/league_bracket.png"
const ART_SIZE: = Vector2(1536, 1024)
const League: = preload("res://scripts/league/league.gd")
const R16_Y: = [230, 316, 405, 492, 578, 662, 746, 830]
const R16_NAME_Y: = [237, 323, 412, 498, 584, 668, 751, 836]

const WIN_BOXES: = {
	1: [Rect2(316, 283, 82, 40), Rect2(316, 455, 82, 40), Rect2(316, 628, 82, 40), Rect2(316, 796, 82, 40), 
		Rect2(1137, 283, 83, 40), Rect2(1138, 455, 81, 40), Rect2(1138, 628, 82, 40), Rect2(1138, 796, 82, 40)], 
	2: [Rect2(443, 365, 74, 39), Rect2(443, 708, 75, 39), Rect2(1020, 365, 75, 39), Rect2(1020, 708, 76, 40)], 
	3: [Rect2(497, 527, 101, 55), Rect2(938, 527, 102, 55)], 
	4: [Rect2(654, 506, 229, 89)], 
}

var _board: Control
var _scale: = 1.0
var _origin: = Vector2.ZERO


func _ready() -> void :
	layer = 60
	add_to_group("touch_menu")
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var vp: = get_viewport().get_visible_rect().size
	_scale = min(vp.x * 0.96 / ART_SIZE.x, vp.y * 0.96 / ART_SIZE.y)
	_origin = (vp - ART_SIZE * _scale) * 0.5
	_board = Control.new()
	add_child(_board)
	var art: = TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.texture = load(ART)
	art.position = _origin
	art.size = ART_SIZE * _scale
	_board.add_child(art)
	_fill()


func _fill() -> void :
	var line: = League.lineup(0)
	for i in line.size():
		var right: = i >= 8
		var row: = i % 8
		var port: = Rect2(1409 if right else 74, R16_Y[row], 53, 53)
		var plate: = Rect2(1270 if right else 136, R16_NAME_Y[row], 130, 41)
		_portrait(String(line[i]), port)
		_name(String(line[i]), plate, 22)
	var results: Array = League.run().get("results", [])
	for r in range(results.size()):
		var winners: Array = results[r]
		var boxes: Array = WIN_BOXES.get(r + 1, [])
		for k in min(winners.size(), boxes.size()):
			_name(String(winners[k]), boxes[k], 18 if r < 3 else 30)


func _rect(r: Rect2) -> Rect2:
	return Rect2(_origin + r.position * _scale, r.size * _scale)


func _portrait(id: String, box: Rect2) -> void :
	var tex: = TextureRect.new()
	var at: = AtlasTexture.new()
	if id == "player":
		var src: Texture2D = load("res://assets/ui/portraits/%s.png" % ("green" if String(Game.state.player_gender) in ["girl", "green"] else "red"))
		var hw: = src.get_width() * 0.62
		at.atlas = src
		at.region = Rect2((src.get_width() - hw) * 0.5, src.get_height() * 0.02, hw, hw)
	elif String(League.entrant(id).get("bracket_portrait", League.entrant(id).get("portrait", ""))) != "":
		var src2: Texture2D = load(String(League.entrant(id).get("bracket_portrait", League.entrant(id).get("portrait", ""))))
		at.atlas = src2
		var fw: = src2.get_width() * 0.62
		at.region = Rect2((src2.get_width() - fw) * 0.5, src2.get_height() * 0.02, fw, fw) if src2.get_width() > 200\
		else Rect2(0, 0, src2.get_width(), min(src2.get_width(), src2.get_height()))
	else:
		var sprite: = String(League.entrant(id).get("sprite", ""))
		if sprite == "":
			return
		at.atlas = load("res://assets/sprites/" + sprite)
		at.region = Rect2(32, 0, 32, 32)
	tex.texture = at
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if at.atlas.get_width() > 200 else CanvasItem.TEXTURE_FILTER_NEAREST
	var r: = _rect(box.grow(-4))
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.position = r.position
	tex.size = r.size
	_board.add_child(tex)


func _name(id: String, box: Rect2, size: int) -> void :
	var l: = Label.new()
	l.text = String(League.entrant(id).get("name", id)).to_upper()
	var r: = _rect(box)
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.add_theme_font_size_override("font_size", int(size * _scale * 1.3))
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6) if id == "player" else Color(0.95, 0.95, 1.0))
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.2))
	l.add_theme_constant_override("outline_size", 4)
	_board.add_child(l)


func _unhandled_input(e: InputEvent) -> void :
	if e.is_action_pressed("pk_ok") or e.is_action_pressed("pk_back") or e.is_action_pressed("interact") or e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_cancel")\
	or e.is_action_pressed("confirm"):
		get_viewport().set_input_as_handled()
		closed.emit()
		queue_free()
