extends Control






const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const BreederLevel: = preload("res://scripts/stats/breeder_level.gd")
const PotentialIcons: = {
	"common": preload("res://assets/ui/breeder/potential_common.png"), 
	"good": preload("res://assets/ui/breeder/potential_good.png"), 
	"great": preload("res://assets/ui/breeder/potential_great.png"), 
	"excellent": preload("res://assets/ui/breeder/potential_excellent.png"), 
	"perfect": preload("res://assets/ui/breeder/potential_perfect.png"), 
}
const BAND_COLORS: = {
	"common": Color("9ca3af"), "good": Color("4ade80"), "great": Color("60a5fa"), 
	"excellent": Color("c084fc"), "perfect": Color("fbbf24"), 
}

const W: = 300.0
const PAD: = 16.0
const ROW: = 26.0

var target: Node3D


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func open(t: Node3D) -> void :
	if t == null or not is_instance_valid(t):
		return
	if target != t:
		_release()
		target = t
	t.observed = true
	visible = true
	queue_redraw()


func close() -> void :
	_release()
	if not visible:
		return
	visible = false
	target = null


func _release() -> void :
	if is_instance_valid(target):
		target.observed = false


func is_open() -> bool:
	return visible and target != null



func _process(_delta: float) -> void :
	if not visible:
		return
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree()\
	or target.mon == null:
		close()
		return
	queue_redraw()


func _draw() -> void :
	if not is_open():
		return
	var mon = target.mon
	var level: int = Game.state.breeder_level()
	var r: = Rect2(size.x - W - 104.0, 118.0, W, 0.0)
	var f: = UiKit.header_font()
	var lines: = _layout(mon, level)
	r.size.y = lines

	var sb: = UiKit.pill(Color(0.06, 0.09, 0.16, 0.95), Color("334155"), 14)
	sb.set_border_width_all(2)
	draw_style_box(sb, r)
	draw_rect(Rect2(r.position + Vector2(0, 10), Vector2(4, r.size.y - 20)), Color("ef4444"))

	var x: = r.position.x + PAD
	var y: = r.position.y + 30.0
	draw_string(f, Vector2(x, y), "OBSERVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.WHITE)
	y += 10.0
	draw_line(Vector2(r.position.x + 12, y), Vector2(r.end.x - 12, y), Color("1e293b"), 2)


	y += 30.0
	var name: String = str(mon.species).to_upper() if mon.get("species") != null else "?"
	var sex: = _gender(mon, level)
	draw_string(f, Vector2(x, y), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.WHITE)
	var nw: = f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var gx: = x + nw + 6.0
	if sex != "":
		draw_string(f, Vector2(gx, y), sex, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 
			Color("60a5fa") if sex == "♂" else Color("fb7185"))
		gx += 16.0
	draw_string(f, Vector2(gx + 6.0, y), "· Lv. %d" % int(mon.level), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 
		UiKit.SLATE_300)


	y += 26.0
	draw_string(f, Vector2(x, y), "Breeder Lv. %d" % level, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	var band: String = BreederLevel.icon_band(BreederLevel.total_ivs(mon.ivs), level)
	draw_string(f, Vector2(x, y + 26.0), "Potential:", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.SLATE_300)
	if band != "":
		draw_texture_rect(PotentialIcons[band], Rect2(x + 78, y + 12.0, 16, 16), false)
		draw_string(f, Vector2(x + 100, y + 26.0), BreederLevel.BAND_NAMES[band].to_upper(), 
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, BAND_COLORS[band])
	y += 50.0
	y = _rule(r, y)
	y += 18.0


	var known: Array = Game.state.iv_known()
	for s in StatCalc.STATS:
		var stat_band: = ""
		if known.has(s):
			stat_band = BreederLevel.stat_band(int(mon.ivs.get(s, 0)))
		draw_string(f, Vector2(x, y), StatCalc.STAT_NAMES[s], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.SLATE_300)
		if stat_band == "":
			_right(r, y, "?", 13, UiKit.SLATE_500)
		else:
			_right(r, y, BreederLevel.BAND_NAMES[stat_band].to_upper(), 12, BAND_COLORS[stat_band])
		y += ROW

	y = _rule(r, y - 6.0) + 20.0
	var nature: = "?"
	if BreederLevel.nature_visible(level):
		nature = String(mon.nature).capitalize() if mon.get("nature") != null else "?"
	draw_string(f, Vector2(x, y), "Nature:", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.SLATE_300)
	_right(r, y, nature, 12, UiKit.WHITE if nature != "?" else UiKit.SLATE_500)
	y += 24.0
	draw_string(f, Vector2(x, y), "%d / %d stats readable" % [known.size(), StatCalc.STATS.size()], 
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.SLATE_500)
	y += 24.0
	var hold: = "Hold [%s] · Observe" % Controls.key_label("inspect") if not _is_touch() else "Hold INSPECT"
	draw_string(f, Vector2(x, y), hold, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.SLATE_500)



func _right(r: Rect2, y: float, text: String, fs: int, col: Color) -> void :
	var w: = 140.0
	draw_string(UiKit.header_font(), Vector2(r.end.x - PAD - w, y), text, HORIZONTAL_ALIGNMENT_RIGHT, w, fs, col)


func _gender(mon, level: int) -> String:
	if not BreederLevel.sex_visible(level):
		return ""
	match str(mon.gender):
		"male":
			return "♂"
		"female":
			return "♀"
	return ""


func _is_touch() -> bool:
	var t: = get_node_or_null("/root/Touch")
	return t != null and t.visible


func _rule(r: Rect2, y: float) -> float:
	draw_line(Vector2(r.position.x + 12, y), Vector2(r.end.x - 12, y), Color("1e293b"), 2)
	return y



func _layout(_mon, _level: int) -> float:
	return 30.0 + 10.0 + 30.0 + 26.0 + 50.0 + 18.0 + ROW * 6.0 + 20.0 + 24.0 + 24.0 + 12.0
