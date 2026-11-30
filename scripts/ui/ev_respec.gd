extends PanelContainer




signal closed(applied: bool)

const StatCalc: = preload("res://scripts/stats/stat_calc.gd")
const REPEAT_DELAY: = 0.35
const REPEAT_RATE: = 0.035

var mon: RefCounted
var alloc: = {}
var _row: = 0
var _confirming: = false
var _total: = 0
var _rep: = 0.0
var _title: Label
var _info: Label
var _names: = {}
var _bars: = {}
var _vals: = {}
var _pool_bar: PkStatBar
var _pool_val: Label
var _warn: Label
var _hints: PkHintBar


func _init() -> void :
	custom_minimum_size = Vector2(460, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiKit.pill(Color("f8fafc"), UiKit.accent_border(), 12))
	var m: = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 16)
	add_child(m)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	m.add_child(v)
	_title = _label(16, UiKit.SLATE_900)
	v.add_child(_title)
	_info = _label(12, UiKit.SLATE_700)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(428, 0)
	_info.text = "Move this Pokémon's EV points between its stats. The total never changes, so "\
	+ "take points from one stat and place them on another. You can do this only once for each Pokémon."
	v.add_child(_info)
	v.add_child(HSeparator.new())
	for s in StatCalc.STATS:
		var h: = HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		v.add_child(h)
		var n: = _label(13, UiKit.SLATE_900)
		n.custom_minimum_size = Vector2(86, 0)
		n.text = StatCalc.STAT_NAMES[s].to_upper()
		h.add_child(n)
		_names[s] = n
		var b: = PkStatBar.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		_bars[s] = b
		var val: = _label(14, UiKit.SLATE_900)
		val.custom_minimum_size = Vector2(40, 0)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(val)
		_vals[s] = val
	v.add_child(HSeparator.new())
	var ph: = HBoxContainer.new()
	ph.add_theme_constant_override("separation", 8)
	v.add_child(ph)
	var pn: = _label(13, UiKit.accent_dark())
	pn.custom_minimum_size = Vector2(86, 0)
	pn.text = "TO PLACE"
	ph.add_child(pn)
	_pool_bar = PkStatBar.new()
	_pool_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pool_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(_pool_bar)
	_pool_val = _label(14, UiKit.accent_dark())
	_pool_val.custom_minimum_size = Vector2(40, 0)
	_pool_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ph.add_child(_pool_val)
	_warn = _label(12, UiKit.accent_dark())
	_warn.custom_minimum_size = Vector2(0, 18)
	v.add_child(_warn)
	v.add_child(HSeparator.new())
	_hints = PkHintBar.new()
	_hints.show_background = false
	var strip: = PanelContainer.new()
	var sb: = UiKit.pill(UiKit.SLATE_900, UiKit.SLATE_700, 8)
	sb.set_content_margin_all(6)
	strip.add_theme_stylebox_override("panel", sb)
	strip.add_child(_hints)
	v.add_child(strip)
	visible = false


func _label(size_px: int, col: Color) -> Label:
	var l: = Label.new()
	l.add_theme_font_override("font", UiKit.header_font())
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	return l


func open(m: RefCounted) -> void :
	mon = m
	alloc = {}
	for s in StatCalc.STATS:
		alloc[s] = int(m.evs.get(s, 0))
	_total = m.ev_total()
	_row = 0
	_rep = 0.0
	_confirming = false
	visible = true
	_refresh()


func is_open() -> bool:
	return visible


func pool() -> int:
	var used: = 0
	for s in StatCalc.STATS:
		used += int(alloc[s])
	return _total - used



func adjust(delta: int) -> void :
	var s: String = StatCalc.STATS[_row]
	var v: int = clampi(int(alloc[s]) + delta, 0, StatCalc.EV_MAX_STAT)
	if delta > 0:
		v = mini(v, int(alloc[s]) + pool())
	if v == int(alloc[s]):
		return
	alloc[s] = v
	_confirming = false
	_refresh()


func _process(delta: float) -> void :
	if not visible:
		return
	if Input.is_action_just_pressed("pk_back"):
		_close(false)
	elif Input.is_action_just_pressed("pk_up"):
		_row = posmod(_row - 1, StatCalc.STATS.size())
		_confirming = false
		_refresh()
	elif Input.is_action_just_pressed("pk_down"):
		_row = posmod(_row + 1, StatCalc.STATS.size())
		_confirming = false
		_refresh()
	elif Input.is_action_just_pressed("pk_left"):
		adjust(-1)
		_rep = REPEAT_DELAY
	elif Input.is_action_just_pressed("pk_right"):
		adjust(1)
		_rep = REPEAT_DELAY
	elif Input.is_action_pressed("pk_left") or Input.is_action_pressed("pk_right"):
		_rep -= delta
		if _rep <= 0.0:
			adjust(-1 if Input.is_action_pressed("pk_left") else 1)
			_rep = REPEAT_RATE
	elif Input.is_action_just_pressed("pk_ok"):
		confirm()



func confirm() -> void :
	if pool() != 0:
		UiKit.sfx("cursor")
		return
	if not _confirming:
		_confirming = true
		_refresh()
		return
	var ok: bool = mon.respec_evs(alloc)
	_close(ok)


func _close(applied: bool) -> void :
	set_deferred("visible", false)
	closed.emit(applied)


func _refresh() -> void :
	_title.text = TranslationServer.translate("REDISTRIBUTE EVs  -  %s") % String(mon.display_name).to_upper()
	for i in StatCalc.STATS.size():
		var s: String = StatCalc.STATS[i]
		var on: = i == _row
		_names[s].text = ("> " if on else "  ") + StatCalc.STAT_NAMES[s].to_upper()
		_names[s].add_theme_color_override("font_color", UiKit.accent_dark() if on else UiKit.SLATE_900)
		_bars[s].set_value(float(alloc[s]), float(StatCalc.EV_MAX_STAT))
		_vals[s].text = str(int(alloc[s]))
	_pool_bar.set_value(float(pool()), float(maxi(_total, 1)), UiKit.AMBER)
	_pool_val.text = str(pool())
	if _confirming:
		_warn.text = "This cannot be undone. Press confirm again to apply."
	elif pool() > 0:
		_warn.text = TranslationServer.translate("Place all %d remaining points to continue.") % pool()
	else:
		_warn.text = "All points placed. Press confirm to continue."
	_hints.set_hints([[["pk_up", "pk_down"], "Select stat"], [["pk_left", "pk_right"], "Move 1 EV (hold to repeat)"], 
		["pk_ok", "Confirm" if _confirming else "Done"], ["pk_back", "Cancel"]])
