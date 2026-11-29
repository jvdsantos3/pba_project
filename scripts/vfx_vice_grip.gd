extends Control










const COL: = Color(1.0, 122.0 / 255.0, 46.0 / 255.0)
const EDGE: = Color(90.0 / 255.0, 28.0 / 255.0, 6.0 / 255.0)
const HI: = Color(1.0, 212.0 / 255.0, 154.0 / 255.0)
const CREAM: = Color(1.0, 0.965, 0.784)
const A1: = PI * 0.5 - 0.6
const A3: = - PI * 0.5 + 0.6
const LIFE_MS: = 800.0

var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var cfg: Dictionary = {}
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_vice_grip")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta

	queue_redraw()
	if _t * 1000.0 > LIFE_MS + 40.0:
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var p: = cam.unproject_position(anchor)
	var a_lo: = cam.unproject_position(anchor - Vector3(0, body_h * 0.5, 0))
	var a_hi: = cam.unproject_position(anchor + Vector3(0, body_h * 0.5, 0))
	var hpx: = absf(a_lo.y - a_hi.y)
	if hpx <= 0.0:
		return
	var age: = _t * 1000.0
	var close_ms: = maxf(float(cfg.get("close_ms", 110.0)), 1.0)
	var fade_from: = float(cfg.get("fade_from_ms", 520.0))
	var fade_ms: = maxf(float(cfg.get("fade_ms", 240.0)), 1.0)
	var k: = clampf((age + 40.0) / close_ms, 0.0, 1.0)
	var op: = (1.0 - k) * float(cfg.get("open", 0.6))
	var a: = 1.0 - clampf((age - fade_from) / fade_ms, 0.0, 1.0)
	var slide: = (1.0 - (1.0 - pow(1.0 - k, 3.0))) * float(cfg.get("slide", 0.5)) * hpx
	var s: = float(cfg.get("size", 0.5)) * hpx
	var r0: = s * 0.62 + slide
	var d1: = Vector2(cos(A1), sin(A1))
	var d3: = Vector2(cos(A3), sin(A3))

	var side: = 1.0
	if dir.length_squared() > 0.0001 and cam.unproject_position(anchor + dir).x < p.x:
		side = -1.0
	var ang1: = A1 if side > 0.0 else PI - A1
	var ang3: = A3 if side > 0.0 else PI - A3
	_claw(Vector2(p.x - side * d1.x * r0, p.y - d1.y * r0), ang1, op, s, a)
	_claw(Vector2(p.x - side * d3.x * r0, p.y - d3.y * r0), ang3, op, s, a)
	_squeeze_marks(p, hpx, age, a)




func _claw(c: Vector2, ang: float, open: float, s: float, a: float) -> void :
	if a <= 0.0:
		return
	draw_set_transform(c, ang, Vector2.ONE)
	draw_rect(Rect2(-0.95 * s, -0.34 * s, 0.95 * s, 0.68 * s), Color(EDGE, a))
	draw_rect(Rect2(-0.92 * s, -0.3 * s, 0.9 * s, 0.6 * s), Color(COL, a))
	draw_rect(Rect2(-0.92 * s, -0.28 * s, 0.9 * s, 0.1 * s), Color(HI, a))
	for i in 2:
		draw_rect(Rect2( - s * (0.7 - float(i) * 0.4), -0.3 * s, 0.05 * s, 0.6 * s), Color(EDGE, a))
	_blade(s, -1.0, open, ang, c, a)
	_blade(s, 1.0, open, ang, c, a)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)




func _blade(s: float, sg: float, open: float, ang: float, c: Vector2, a: float) -> void :
	var pts: = PackedVector2Array()
	var top: = [
		Vector2(-0.05, 0.06), Vector2(0.2, 0.12), Vector2(0.3, 0.12), Vector2(0.38, 0.03), 
		Vector2(0.46, 0.12), Vector2(0.58, 0.12), Vector2(0.66, 0.03), Vector2(0.74, 0.1), 
		Vector2(1.02, 0.03), 
	]
	for v in top:
		pts.append(v * s * Vector2(1.0, sg))

	var p8: Vector2 = Vector2(1.02, 0.03) * s * Vector2(1.0, sg)
	var ctrl: = Vector2(0.62, 0.58) * s * Vector2(1.0, sg)
	var end: = Vector2(-0.05, 0.4) * s * Vector2(1.0, sg)
	for i in range(1, 13):
		var t: = float(i) / 12.0
		pts.append(p8.lerp(ctrl, t).lerp(ctrl.lerp(end, t), t))
	draw_set_transform(c, ang + sg * open, Vector2.ONE)
	draw_colored_polygon(pts, Color(COL, a))
	var closed: = pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color(EDGE, a), maxf(2.0, s / 9.0), true)

	var hl: = PackedVector2Array([Vector2(0.05, 0.3) * s * Vector2(1.0, sg)])
	var h0: Vector2 = Vector2(0.05, 0.3) * s * Vector2(1.0, sg)
	var hc: = Vector2(0.5, 0.44) * s * Vector2(1.0, sg)
	var h1: Vector2 = Vector2(0.85, 0.12) * s * Vector2(1.0, sg)
	for i in range(1, 9):
		var t: = float(i) / 8.0
		hl.append(h0.lerp(hc, t).lerp(hc.lerp(h1, t), t))
	draw_polyline(hl, Color(HI, a), maxf(1.5, s / 14.0), true)
	for tx in [0.3, 0.46, 0.66]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(tx, 0.115) * s * Vector2(1.0, sg), 
			Vector2(tx + 0.08, 0.115) * s * Vector2(1.0, sg), 
			Vector2(tx + 0.04, 0.02) * s * Vector2(1.0, sg), 
		]), Color(1.0, 1.0, 1.0, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



func _squeeze_marks(p: Vector2, hpx: float, age: float, a: float) -> void :
	var arcs_ms: = float(cfg.get("arcs_ms", 520.0))
	if age >= 0.0 and age < arcs_ms:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var wob: = sin(age * 0.06) * 2.0
		for i in 3:
			var r: = hpx * (0.12 + 0.06 * float(i))
			var w: = maxf(1.5, hpx / 28.0)
			draw_arc(Vector2(p.x - hpx * 0.42 + wob, p.y), r, -0.9, 0.9, 20, 
				Color(1, 1, 1, a), w, true)
			draw_arc(Vector2(p.x + hpx * 0.42 - wob, p.y), r, PI - 0.9, PI + 0.9, 20, 
				Color(1, 1, 1, a), w, true)
	var star_ms: = float(cfg.get("star_ms", 200.0))
	if age >= 0.0 and age < star_ms:
		var r: = hpx * 0.18 * (1.0 - clampf(age / star_ms, 0.0, 1.0))
		if r <= 0.5:
			return
		draw_set_transform(p, age * 0.01, Vector2.ONE)
		for i in 12:
			var a0: = TAU * float(i) / 12.0
			var a1: = TAU * float(i + 1) / 12.0
			var r0: = r if i % 2 == 0 else r * 0.35
			var r1: = r if (i + 1) % 2 == 0 else r * 0.35
			draw_colored_polygon(PackedVector2Array([
				Vector2.ZERO, 
				Vector2(cos(a0), sin(a0)) * r0, 
				Vector2(cos(a1), sin(a1)) * r1, 
			]), Color(CREAM, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
