extends Control






var kind: = "puffs"
var anchor: = Vector3.ZERO
var body_h: = 1.0
var col: = Color.WHITE
var life: = 0.4
var dir: = Vector3.ZERO
var _t: = 0.0
var _flecks: Array = []


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 2
	for i in 6:
		_flecks.append(Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)))


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t >= life:
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var p: = cam.unproject_position(anchor)
	var hpx: = absf(cam.unproject_position(anchor - Vector3(0, body_h * 0.5, 0)).y - cam.unproject_position(anchor + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return
	var q: = clampf(_t / life, 0.0, 1.0)
	match kind:
		"puffs":
			_draw_puffs(cam, p, hpx, q)
		"flecks":
			_draw_flecks(p, hpx, q)
		"ring":
			_draw_ring(p, hpx, q)
		"tell":
			_draw_tell(p, hpx)




func _draw_puffs(cam: Camera3D, p: Vector2, hpx: float, q: float) -> void :
	var back: = Vector2.RIGHT
	if dir.length() > 0.01:
		var away: = cam.unproject_position(anchor - dir.normalized() * body_h * 0.5) - p
		if away.length() > 0.01:
			back = away.normalized()
	var e: = 1.0 - pow(1.0 - q, 3.0)
	for k in 4:
		var pos: = p + back * (0.17 + 0.094 * k * e) * hpx + Vector2(0, (-0.042 - 0.031 * k * q) * hpx)
		draw_circle(pos, lerpf(0.07, 0.18, q) * hpx, Color(col.r, col.g, col.b, 0.85 * (1.0 - q)))



func _draw_flecks(p: Vector2, hpx: float, q: float) -> void :
	var s: = maxf(0.052 * hpx, 2.0)
	for f in _flecks:
		var pos: = p + Vector2(f.x * 0.36 * (0.4 + q), f.y * 0.26 + 0.42 * q * q) * hpx
		draw_rect(Rect2(pos, Vector2(s, s)), Color(col.r, col.g, col.b, 1.0 - q))



func _draw_ring(p: Vector2, hpx: float, q: float) -> void :
	var e: = 1.0 - pow(1.0 - q, 3.0)
	var rx: = lerpf(0.104, 0.375, e) * hpx
	var wid: = maxf(lerpf(3.0, 1.0, q) * hpx / 96.0, 1.0)
	var line: = PackedVector2Array()
	for i in 65:
		var a: = TAU * float(i) / 64.0
		line.append(p + Vector2(cos(a) * rx, sin(a) * rx * 0.8))
	draw_polyline(line, Color(1.0, 1.0, 1.0, 0.9 * (1.0 - q)), wid, true)




func _draw_tell(p: Vector2, hpx: float) -> void :
	var sc: = 1.6 - 0.6 * clampf(_t / 0.08, 0.0, 1.0)
	var a: = 1.0 - clampf((_t - (life - 0.04)) / 0.04, 0.0, 1.0)
	var r: = 0.135 * hpx * sc
	draw_circle(p, r, Color(col.r, col.g, col.b, a))
	draw_arc(p, r, 0.0, TAU, 32, Color(0.165, 0.094, 0.251, a), maxf(0.031 * hpx, 1.5), true)
	var fs: = maxi(int(round(0.19 * hpx * sc)), 6)
	draw_string(ThemeDB.fallback_font, Vector2(p.x, p.y + fs * 0.33), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, fs, Color(1.0, 1.0, 1.0, a))
