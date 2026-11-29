extends Control



const TINT: = Color(1.0, 0.965, 0.784)

var anchor: = Vector3.ZERO
var body_h: = 1.0
var ring_scale: = -1.0
var k: = 1.0
var debris_n: = 10
var spark_col: = TINT
var accent: = TINT
var ring_on: = true
var spark_on: = true
var _t: = 0.0
var _debris: Array = []


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_spark")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var rng: = RandomNumberGenerator.new()
	rng.seed = 3
	for i in debris_n:
		_debris.append({
			"ang": lerpf(0.15, 1.05, rng.randf()) * PI, 
			"sp": rng.randf_range(2.6, 5.2), 
			"side": -1.0 if rng.randf() < 0.5 else 1.0, 
		})



func _point_r(i: int, big_r: float, odd: float) -> float:
	if i % 4 == 0:
		return big_r
	return big_r * 0.55 if i % 2 == 0 else odd


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t > 0.45:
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
	var t: = _t * 1000.0

	if spark_on and t < 160.0:
		var star: = clampf(t / 40.0, 0.0, 1.0) if t < 40.0 else clampf(1.0 - (t - 40.0) / 120.0, 0.0, 1.0)
		var big_r: = (0.27 + 0.35 * clampf(t / 40.0, 0.0, 1.0)) * hpx * k * star
		if big_r > 0.5:


			draw_set_transform(p)
			for i in 16:
				var a0: = TAU * float(i) / 16.0 + 0.3
				var a1: = TAU * float(i + 1) / 16.0 + 0.3
				var odd: = 0.18 * hpx * k * star
				var tri: = PackedVector2Array([
					Vector2.ZERO, 
					Vector2(cos(a0), sin(a0)) * _point_r(i, big_r, odd), 
					Vector2(cos(a1), sin(a1)) * _point_r(i + 1, big_r, odd), 
				])
				draw_colored_polygon(tri, spark_col)
			draw_circle(Vector2.ZERO, 0.11 * hpx * k * star, Color.WHITE)
			draw_set_transform(Vector2.ZERO)

	if ring_on and t < 260.0:
		var q: = t / 260.0
		var e: = 1.0 - pow(1.0 - q, 3.0)
		var rx: = lerpf(0.12, 0.85, e) * hpx * (ring_scale if ring_scale >= 0.0 else k)
		var wid: = maxf(lerpf(6.0, 1.0, q) * (hpx / 96.0), 1.0)
		var col: = Color(accent.r, accent.g, accent.b, 1.0 - q)
		var line: = PackedVector2Array()
		for i in 65:
			var a: = TAU * float(i) / 64.0
			line.append(p + Vector2(cos(a) * rx, sin(a) * rx * 0.8))
		draw_polyline(line, col, wid, true)

	if _t < 0.42:
		var s: = maxf(2.0 * (hpx / 32.0), 1.0)
		var alpha: = 1.0 - _t / 0.42
		for d in _debris:
			var sp: float = float(d.sp) * hpx
			var vx: = cos(float(d.ang)) * sp * float(d.side)
			var vy: = sin(float(d.ang)) * sp
			var pos: = p + Vector2(vx * _t, vy * _t + 0.5 * 9.0 * hpx * _t * _t)
			draw_rect(Rect2(pos, Vector2(s, s)), Color(accent.r, accent.g, accent.b, alpha))
