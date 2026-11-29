extends Control













const PmdFx: = preload("res://scripts/vfx_pmd.gd")
const SEED: = preload("res://assets/vfx/pmd/seed_rse.png")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0

var anchor: = Vector3.ZERO
var feet: = Vector3.ZERO
var body_h: = 1.0
var cfg: = {}
var final: = true
var _age: = 0.0
var _life: = 0.0
var _tex: = {}
var _piece_tex: Texture2D = null


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_burst")
	for s in cfg.get("sheets", []):
		var e: Dictionary = PmdFx.entry(String(s.sheet))
		if e.is_empty():
			continue
		_tex[s.sheet] = load("res://assets/vfx/pmd/%s.png" % s.sheet)
		_life = maxf(_life, (float(s.get("delay_ms", 0.0)) + 1000.0 * float(e.frames) / float(e.fps)) / 1000.0)
	var sh: Dictionary = cfg.get("shards", {})
	if not sh.is_empty():
		_life = maxf(_life, float(sh.get("life_ms", 300.0)) / 1000.0)
		if sh.has("piece"):
			_piece_tex = load("res://assets/vfx/pmd/%s.png" % String(sh.piece))
	var rg: Dictionary = cfg.get("ring", {})
	if not rg.is_empty():
		_life = maxf(_life, float(rg.get("ms", 600.0)) / 1000.0)
	var sc: Dictionary = cfg.get("scorch", {})
	if not sc.is_empty():
		_life = maxf(_life, float(sc.get("from_ms", 0.0) + sc.get("fade_ms", 800.0)) / 1000.0)
	for k in ["bubbles", "steam"]:
		var bd: Dictionary = cfg.get(k, {})
		if not bd.is_empty():
			_life = maxf(_life, float(bd.get("life_ms", 1800.0)) / 1000.0)
	for k in ["puddle", "splat"]:
		var pd: Dictionary = cfg.get(k, {})
		if not pd.is_empty():
			_life = maxf(_life, float(pd.get("from_ms", 1300.0) + pd.get("fade_ms", 700.0)) / 1000.0)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_age += d
	if _age > _life + 0.05:
		queue_free()
		return
	queue_redraw()


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(anchor):
		return
	var fp: = cam.unproject_position(feet)
	var hpx: = maxf(absf(cam.unproject_position(feet + Vector3.UP * body_h).y - fp.y) * ART_BOOST, ART_MIN_PX)
	var c: = cam.unproject_position(anchor)
	for s in cfg.get("sheets", []):
		_sheet(s, c, hpx)
	var rg: Dictionary = cfg.get("ring", {})
	if not rg.is_empty():
		_ring(rg, fp, hpx)
	var sc: Dictionary = cfg.get("scorch", {})
	if not sc.is_empty():
		_scorch(sc, fp, hpx)
	var pd: Dictionary = cfg.get("puddle", {})
	if not pd.is_empty():
		_puddle(pd, fp, hpx)
	var sp: Dictionary = cfg.get("splat", {})
	if not sp.is_empty():
		_splat(sp, c, hpx)
	var bb: Dictionary = cfg.get("bubbles", {})
	if not bb.is_empty():
		_bubbles(bb, c, hpx)
	var st: Dictionary = cfg.get("steam", {})
	if not st.is_empty():
		_steam(st, c, hpx)
	var sh: Dictionary = cfg.get("shards", {})
	if not sh.is_empty():
		_shards(sh, c, hpx)


func _sheet(s: Dictionary, c: Vector2, hpx: float) -> void :
	var e: Dictionary = PmdFx.entry(String(s.sheet))
	var tex: Texture2D = _tex.get(s.sheet)
	if e.is_empty() or tex == null:
		return
	var f: = int((_age - float(s.get("delay_ms", 0.0)) / 1000.0) * float(e.fps))
	if f < 0 or f >= int(e.frames):
		return
	var size_h: = float(s.get("final_size", s.size)) if final else float(s.size)
	var fs: = Vector2(float(e.frame[0]), float(e.frame[1]))
	var sz: = hpx * size_h
	var at: = c + Vector2(float(s.get("dx", 0.0)), float(s.get("dy", 0.0))) * hpx
	draw_set_transform(at, float(s.get("rot", 0.0)), Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(Vector2( - sz, - sz) * 0.5, Vector2(sz, sz)), 
		Rect2(Vector2(f * fs.x, 0), fs), Color(1, 1, 1, float(s.get("alpha", 1.0))))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ring(rg: Dictionary, fp: Vector2, hpx: float) -> void :
	var ms: = float(rg.get("ms", 800.0)) / 1000.0
	var q: = _age / ms
	if q >= 1.0:
		return
	var e: = 1.0 - pow(1.0 - q, 3.0)
	var r: = hpx * (0.3 + float(rg.get("size", 2.2)) * e)
	var pts: = PackedVector2Array()
	for i in 41:
		var a: = TAU * i / 40.0
		pts.append(fp + Vector2(0, 2) + Vector2(cos(a) * r, sin(a) * r * 0.32))
	draw_polyline(pts, Color(Color(String(rg.get("col", "#e8c070"))), 1.0 - q), maxf(3.0, hpx * float(rg.get("w", 0.11)) * (1.0 - q)), true)


func _scorch(sc: Dictionary, fp: Vector2, hpx: float) -> void :
	var a: = float(sc.get("alpha", 0.6)) * (1.0 - clampf((_age * 1000.0 - float(sc.get("from_ms", 700.0))) / float(sc.get("fade_ms", 1300.0)), 0.0, 1.0))
	if a <= 0.01:
		return
	var pts: = PackedVector2Array()
	for i in 33:
		var an: = TAU * i / 32.0
		pts.append(fp + Vector2(0, 2) + Vector2(cos(an) * float(sc.get("rx", 0.7)), sin(an) * float(sc.get("ry", 0.18))) * hpx)
	draw_colored_polygon(pts, Color(Color(String(sc.get("col", "#1a1208"))), a))


func _fade_of(d: Dictionary) -> float:
	return 1.0 - clampf((_age * 1000.0 - float(d.get("from_ms", 1300.0))) / float(d.get("fade_ms", 700.0)), 0.0, 1.0)


func _ellipse_fill(c: Vector2, rx: float, ry: float, col: Color) -> void :
	if rx < 0.5 or ry < 0.5:
		return
	var pts: = PackedVector2Array()
	for i in 25:
		var a: = TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)



func _puddle(pd: Dictionary, fp: Vector2, hpx: float) -> void :
	var a: = _fade_of(pd)
	if a <= 0.01:
		return
	var k: = 1.0 - pow(1.0 - clampf(_age * 1000.0 / float(pd.get("grow_ms", 200.0)), 0.0, 1.0), 3.0)
	var rx: = hpx * float(pd.get("rx", 0.62)) * k
	var ry: = hpx * float(pd.get("ry", 0.18)) * k
	var pc: Array = pd.get("cols", ["#4a3216", "#7a5a36"])
	_ellipse_fill(fp + Vector2(0, 3), rx, ry, Color(String(pc[0]), a * float(pd.get("alpha", 1.0))))
	_ellipse_fill(fp + Vector2( - hpx * 0.05, 2), rx * 0.68, ry * 0.66, Color(String(pc[1]), a * float(pd.get("alpha", 1.0))))



func _splat(sp: Dictionary, c: Vector2, hpx: float) -> void :
	var a: = _fade_of(sp)
	if a <= 0.01:
		return
	var r: = hpx * float(sp.get("r", 0.42))
	var o: = c + Vector2(0, - hpx * float(sp.get("up", 0.05)))
	var drip: = clampf(_age * 1000.0 / float(sp.get("drip_ms", 1100.0)), 0.0, 1.0)
	var seed: = float(sp.get("seed", 5.0))
	var cols: Array = sp.get("cols", ["#4a3216", "#8a6034", "#b88852", "#6a4824"])
	for i in 9:
		var an: = i / 9.0 * TAU + _rnd(seed + i) * 0.5
		var rr: = r * (0.45 + 0.55 * _rnd(seed + i + 9.0))
		_ellipse_fill(o + Vector2(cos(an) * rr * 0.7, sin(an) * rr * 0.6), r * (0.28 + 0.18 * _rnd(seed + i + 3.0)), 
			r * (0.2 + 0.12 * _rnd(seed + i + 4.0)), Color(String(cols[0]), a))
	_ellipse_fill(o + Vector2( - r * 0.1, - r * 0.1), r * 0.55, r * 0.42, Color(String(cols[1]), a))
	_ellipse_fill(o + Vector2( - r * 0.25, - r * 0.25), r * 0.22, r * 0.15, Color(String(cols[2]), a))
	for i in 4:
		var dx: = (i - 1.5) * r * 0.45
		var l: = r * (0.3 + drip * (0.5 + 0.8 * _rnd(seed + i)))
		draw_rect(Rect2(o + Vector2(dx - r * 0.06, r * 0.1), Vector2(r * 0.12, l)), Color(String(cols[3] if cols.size() > 3 else cols[1]), a))
		draw_circle(o + Vector2(dx, r * 0.1 + l), maxf(1.0, r * 0.09), Color(String(cols[3] if cols.size() > 3 else cols[1]), a))



func _bubbles(bb: Dictionary, c: Vector2, hpx: float) -> void :
	var life: = float(bb.get("life_ms", 1800.0)) / 1000.0
	if _age >= life:
		return
	var seed: = float(bb.get("seed", 5.0))
	for i in int(bb.get("n", 6)):
		var ph: = fposmod(_age * 1.6 + _rnd(seed + i), 1.0)
		var bx: = c.x + (_rnd(seed + i + 4.0) - 0.5) * hpx * float(bb.get("spread", 0.9)) + sin(_age * 10.0 + i) * hpx * 0.04
		var by: = c.y + hpx * float(bb.get("dy", 0.2)) - ph * hpx * float(bb.get("rise", 0.9))
		var r: = hpx * (0.04 + 0.04 * _rnd(seed + i + 2.0))
		var a: = (1.0 - ph) * (1.0 - _age / life)
		draw_circle(Vector2(bx, by), r, Color(0.706, 0.353, 0.9, 0.35 * a))
		draw_arc(Vector2(bx, by), r, 0.0, TAU, 14, Color("e8b8ff", a), maxf(1.0, r * 0.25), true)
		draw_rect(Rect2(Vector2(bx - r * 0.45, by - r * 0.5), Vector2(maxf(1.0, r * 0.35), maxf(1.0, r * 0.3))), Color(1, 1, 1, a))



func _steam(st: Dictionary, c: Vector2, hpx: float) -> void :
	var life: = float(st.get("life_ms", 1800.0)) / 1000.0
	if _age >= life:
		return
	var n: = int(st.get("n", 3))
	for i in n:
		var q: = fposmod(_age * 1.2 + float(i) / n, 1.0)
		var p: = c + Vector2((i - 1) * hpx * 0.2, - q * hpx * 0.7)
		var r: = hpx * (0.12 + 0.1 * q)
		var a: = 0.3 * (1.0 - q) * (1.0 - _age / life)
		draw_circle(p, r, Color(0.863, 0.784, 0.941, a * 0.6))
		draw_circle(p + Vector2( - r * 0.25, - r * 0.3), r * 0.55, Color(0.98, 0.96, 1.0, a))


func _shards(sh: Dictionary, c: Vector2, hpx: float) -> void :
	var life: = float(sh.get("life_ms", 300.0)) / 1000.0
	if _age >= life:
		return
	var n: = int(sh.get("final_n", sh.get("n", 6))) if final else int(sh.get("n", 6))
	var cols: Array = sh.get("cols", ["#ffffff"])
	var fan: = float(sh.get("fan", 2.6))
	var centre: = float(sh.get("centre", - PI * 0.5))
	var a_out: = 1.0 - _age / life
	for i in n:
		var an: float = centre + (_rnd(i + 5.0) - 0.5) * fan
		if fan >= TAU - 0.01:
			an = _rnd(i + 5.0) * TAU
		var v: = (float(sh.get("v0", 1.8)) + _rnd(i + 9.0) * (float(sh.get("v1", 3.0)) - float(sh.get("v0", 1.8)))) * hpx
		var p: = c + Vector2(cos(an) * v * _age, sin(an) * v * _age + float(sh.get("g", 4.0)) * hpx * _age * _age)
		if _piece_tex != null:
			var psz: = hpx * float(sh.get("size", 0.24))
			draw_set_transform(p, _age * float(sh.get("spin", 8.0)), Vector2.ONE)
			draw_texture_rect_region(_piece_tex, Rect2(Vector2( - psz, - psz) * 0.5, Vector2(psz, psz)), 
				Rect2(Vector2(((i * 2) % 15) * 16, 0), Vector2(16, 16)), Color(1, 1, 1, a_out))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif bool(sh.get("seed", false)):
			var sz: = hpx * float(sh.get("size", 0.13))
			draw_set_transform(p, _age * float(sh.get("spin", 14.0)), Vector2.ONE)
			draw_texture_rect(SEED, Rect2(Vector2( - sz, - sz) * 0.5, Vector2(sz, sz)), false, Color(1, 1, 1, a_out))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			var w: = maxf(2.0, hpx * float(sh.get("size", 0.08)))
			var hh: = maxf(2.0, hpx * float(sh.get("size_h", sh.get("size", 0.07))))
			draw_rect(Rect2(p, Vector2(w, hh)), Color(Color(String(cols[i % cols.size()])), a_out))
