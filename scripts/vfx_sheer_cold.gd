extends Control





const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const WAVE: = 0.55
const BLOCK_AT: = 0.45
const BLOCK_HOLD: = 0.7
const SHATTER: = 0.45
const ICE: = Color("bfeaff")
const ICE_DARK: = Color("6fb6e8")
const WHITE: = Color("f2fbff")

var user: Node3D
var anchor: = Vector3.ZERO
var body_h: = 1.0
var windup: = 0.8
var cfg: = {}
var _age: = 0.0
var _hit: = -1.0
var _foes: Array = []
var _shook: = false
var _shook2: = false


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_sheer_cold")


func strike(foes: Array) -> void :
	if _hit < 0.0:
		_hit = 0.0
		_foes = foes.duplicate()


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_age += d
	if _hit >= 0.0:
		_hit += d
		if not _shook and _hit >= BLOCK_AT:
			_shook = true
			get_node("/root/Vfx").shake(0.35)
		if not _shook2 and _hit >= BLOCK_AT + BLOCK_HOLD:
			_shook2 = true
			get_node("/root/Vfx").shake(0.5)
	_tint_foes()
	if _hit > BLOCK_AT + BLOCK_HOLD + SHATTER + 0.6 or (_hit < 0.0 and (_age > windup + 1.5 or not is_instance_valid(user))):
		queue_free()
		return
	queue_redraw()



func _tint_foes() -> void :
	var on: = _hit >= BLOCK_AT and _hit < BLOCK_AT + BLOCK_HOLD
	for f in _foes:
		if is_instance_valid(f) and f.get("sprite") != null:
			f.sprite.modulate = Color(0.62, 0.86, 1.0) if on else Color.WHITE


func _exit_tree() -> void :
	for f in _foes:
		if is_instance_valid(f) and f.get("sprite") != null:
			f.sprite.modulate = Color.WHITE


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(anchor):
		return
	var size: = get_viewport_rect().size
	var feet: = cam.unproject_position(anchor)
	var hpx: = maxf(absf(cam.unproject_position(anchor + Vector3.UP * body_h).y - feet.y) * ART_BOOST, ART_MIN_PX)
	var from: = feet
	if is_instance_valid(user):
		from = cam.unproject_position(user.global_position)
	var cry: = from + Vector2(0, - hpx * 0.45)

	if _hit < 0.0:
		var p: = clampf(_age / maxf(windup, 0.01), 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.45, 0.7, 1.0, 0.22 * p))
		for i in 4:
			var q: = fposmod(_age * 1.8 + float(i) / 4.0, 1.0)
			_ring(cry, hpx * (0.3 + 1.3 * q), Color(ICE, (1.0 - q) * (0.4 + 0.5 * p)), maxf(hpx * 0.05, 2.0))
		for i in 30:
			var ph: = fposmod(_rnd(i) + _age * 0.7, 1.0)
			_flake(Vector2(_rnd(i + 3.0) * size.x, ph * size.y), maxf(hpx * 0.035, 2.0), Color(WHITE, 0.4 + 0.5 * p))
		return
	var dir: = 1.0 if feet.x >= from.x else -1.0
	var front: = clampf(_hit / WAVE, 0.0, 1.0)
	var fade: = 1.0 - clampf((_hit - (BLOCK_AT + BLOCK_HOLD)) / (SHATTER + 0.5), 0.0, 1.0)
	var x0: = from.x
	var span: = (size.x - from.x) if dir > 0.0 else from.x
	var edge: = x0 + dir * span * front * 1.15
	var lo: = minf(x0, edge)
	var wid: = absf(edge - x0)

	draw_rect(Rect2(lo, 0, wid, size.y), Color(0.55, 0.8, 1.0, 0.34 * fade))
	var strip: = PackedVector2Array()
	var cols: = PackedColorArray()
	var n: = 14
	strip.append(Vector2(x0, 0))
	cols.append(Color(ICE, 0.0))
	for i in n + 1:
		var y: = size.y * float(i) / float(n)
		var jag: = (_rnd(i * 3.0) - 0.5) * hpx * 0.6 + (hpx * 0.22 if i % 2 == 0 else 0.0)
		strip.append(Vector2(edge + dir * jag, y))
		cols.append(Color(WHITE, 0.85 * fade))
	strip.append(Vector2(x0, size.y))
	cols.append(Color(ICE, 0.0))
	if wid > 4.0:
		draw_polygon(strip, cols)
		var crystals: = PackedVector2Array()
		for i in n + 1:
			crystals.append(strip[i + 1])
		draw_polyline(crystals, Color(WHITE, fade), maxf(hpx * 0.04, 2.0), true)

	var gy: = feet.y + hpx * 0.08
	for i in 40:
		var sx: = lo + wid * (float(i) + _rnd(i)) / 40.0
		var born: = clampf((_hit - absf(sx - x0) / maxf(span, 1.0) * WAVE) / 0.25, 0.0, 1.0)
		if born <= 0.0:
			continue
		var sh: = hpx * (0.25 + 0.7 * _rnd(i + 11.0)) * born
		var sw: = hpx * (0.1 + 0.1 * _rnd(i + 5.0))
		var base_y: = gy + (_rnd(i + 21.0) - 0.5) * hpx * 0.5
		var tip: = Vector2(sx + (_rnd(i + 9.0) - 0.5) * sw, base_y - sh)
		draw_colored_polygon(PackedVector2Array([Vector2(sx - sw, base_y), tip, Vector2(sx, base_y)]), Color(WHITE, 0.95 * fade))
		draw_colored_polygon(PackedVector2Array([Vector2(sx, base_y), tip, Vector2(sx + sw, base_y)]), Color(ICE_DARK, 0.95 * fade))
	for i in 40:
		var ph: = fposmod(_rnd(i) + _hit * 0.9, 1.0)
		var sx: = lo + wid * _rnd(i + 2.0)
		_flake(Vector2(sx, ph * size.y), maxf(hpx * 0.035, 2.0), Color(WHITE, (1.0 - ph * 0.3) * fade))

	var bt: = _hit - BLOCK_AT
	if bt < 0.0:
		return
	var base: = feet + Vector2(0, hpx * 0.12)
	var bh: = hpx * 1.35
	if bt < BLOCK_HOLD:
		var grow: = 1.0 - pow(1.0 - clampf(bt / 0.2, 0.0, 1.0), 3.0)
		_crystal(base, hpx, bh * grow)
		draw_circle(base + Vector2(0, - bh * 0.5), hpx * 0.9 * (1.0 - grow) + 1.0, Color(WHITE, 0.6 * (1.0 - grow)))
	else:
		var st: = clampf((bt - BLOCK_HOLD) / SHATTER, 0.0, 1.0)
		var mid: = base + Vector2(0, - bh * 0.5)
		draw_circle(mid, hpx * (0.5 + 1.1 * st), Color(WHITE, (1.0 - st) * 0.65))
		_ring(mid, hpx * (0.4 + 1.6 * st), Color(ICE, 1.0 - st), maxf(hpx * 0.07, 3.0))
		for i in 26:
			var an: = _rnd(i) * TAU
			var sp: = hpx * (0.4 + 1.2 * _rnd(i + 7.0))
			var at: = mid + Vector2(cos(an), sin(an) * 0.85) * sp * st + Vector2(0, st * st * hpx * 0.7)
			var sz: = hpx * (0.07 + 0.1 * _rnd(i + 3.0))
			var rot: = an + st * 7.0 * (_rnd(i + 2.0) - 0.5)
			var tri: = PackedVector2Array()
			for v in 3:
				var va: = rot + float(v) * TAU / 3.0
				tri.append(at + Vector2(cos(va), sin(va)) * sz)
			draw_colored_polygon(tri, Color(ICE if i % 2 == 0 else WHITE, 1.0 - st * st))



func _crystal(base: Vector2, hpx: float, h: float) -> void :
	var w: = hpx * 0.55
	var shards: = [[0.0, 1.0, 0.42], [-0.62, 0.62, 0.3], [0.64, 0.7, 0.3], [-0.3, 0.8, 0.26], [0.34, 0.85, 0.26]]
	for sh in shards:
		var cx: float = base.x + float(sh[0]) * w
		var top: = Vector2(cx + float(sh[0]) * w * 0.1, base.y - h * float(sh[1]))
		var half: float = w * float(sh[2])
		var shoulder: float = base.y - h * float(sh[1]) * 0.7
		var l: = Vector2(cx - half, shoulder)
		var r: = Vector2(cx + half, shoulder)
		var bl: = Vector2(cx - half * 0.9, base.y)
		var br: = Vector2(cx + half * 0.9, base.y)
		var mid_top: = Vector2(cx, shoulder)
		draw_colored_polygon(PackedVector2Array([bl, l, top, mid_top, Vector2(cx, base.y)]), Color(0.78, 0.93, 1.0, 0.62))
		draw_colored_polygon(PackedVector2Array([Vector2(cx, base.y), mid_top, top, r, br]), Color(0.38, 0.66, 0.92, 0.66))
		draw_polyline(PackedVector2Array([bl, l, top, r, br]), Color(WHITE, 0.95), maxf(hpx * 0.03, 2.0), true)
		draw_line(top, Vector2(cx, base.y), Color(WHITE, 0.55), maxf(hpx * 0.02, 1.5), true)
		draw_line(Vector2(cx - half * 0.55, shoulder + (base.y - shoulder) * 0.15), Vector2(cx - half * 0.2, shoulder + (base.y - shoulder) * 0.6), Color(WHITE, 0.85), maxf(hpx * 0.025, 2.0), true)


func _ring(c: Vector2, r: float, col: Color, w: float) -> void :
	draw_arc(c, r, 0.0, TAU, 28, col, w, true)


func _flake(at: Vector2, s: float, col: Color) -> void :
	draw_rect(Rect2(at.x - s, at.y - s * 0.3, s * 2.0, s * 0.6), col)
	draw_rect(Rect2(at.x - s * 0.3, at.y - s, s * 0.6, s * 2.0), col)
