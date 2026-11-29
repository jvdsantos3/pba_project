extends Control






var body: Node3D = null
var chev: Dictionary = {}
var windup: = 0.2
var _t: = 0.0
var _started: = false
var _fade: = -1.0
var _ang: = 0.0
var _tip: = Vector2.ZERO
var _unit: = 1.0
var _hpx: = 1.0
var _ring_at: = Vector3.INF
var _ring_h: = 1.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_chevron")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta
	if not is_instance_valid(body) or body.get("combat") == null:
		queue_free()
		return
	var c = body.combat
	if c.dash_t > 0.0:
		_started = true
	if _fade < 0.0:
		if _started and c.dash_t <= 0.0:
			_fade = 0.0
			_capture_ring_anchor(c)
		elif not _started and _t > windup + 0.06:
			_fade = 0.0
	if _fade >= 0.0:
		_fade += delta
		var life: = 0.117
		var rp: Dictionary = chev.get("rings", {})
		if not rp.is_empty():
			life = maxf(life, float(rp.get("ms", 260.0)) / 1000.0)
		if _fade > life:
			queue_free()
			return
	queue_redraw()



func _debug_face() -> void :
	if not OS.get_cmdline_user_args().has("--chev-debug"):
		return
	var cam: = _cam()
	if cam == null:
		return
	var h: float = body.look_height()
	var feet: Vector3 = body.global_position
	var foot_s: = cam.unproject_position(feet)
	var head_s: = cam.unproject_position(feet + Vector3.UP * h)
	var mid: = (foot_s + head_s) * 0.5
	var spr: = cam.unproject_position(body.sprite.global_position)
	var a: Array = [
		"t=%.3f" % _t, "started=%s" % str(_started), 
		"prep=%.3f/%.3f" % [body.combat.prepare_t, body.combat.prepare_total], 
		"dash=%.3f" % body.combat.dash_t, 
		"tip=(%.1f,%.1f)" % [_tip.x, _tip.y], 
		"face=(%.1f,%.1f)" % [mid.x, mid.y], 
		"d_face=(%.1f,%.1f)" % [_tip.x - mid.x, _tip.y - mid.y], 
		"spr=(%.1f,%.1f)" % [spr.x, spr.y], 
		"d_spr=(%.1f,%.1f)" % [_tip.x - spr.x, _tip.y - spr.y], 
		"sprite_pos=(%.2f,%.2f)" % [body.sprite.position.x, body.sprite.position.y]]
	print("[chev] " + " ".join(a))


func _cam() -> Camera3D:
	return get_viewport().get_camera_3d()



func _plot(local: Vector2, col: Color) -> void :
	var p: = _tip + (local * _unit).rotated(_ang)
	var s: = maxf(1.0, floorf(_unit + 0.5))
	draw_rect(Rect2(p.round(), Vector2(s, s)), col)


func _line(a: Vector2, b: Vector2, col: Color) -> void :
	var n: = int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	if n <= 0:
		_plot(a, col)
		return
	for i in n + 1:
		_plot(a.lerp(b, float(i) / float(n)).round(), col)


func _draw() -> void :
	var cam: = _cam()
	if cam == null or chev.is_empty() or body == null:
		return
	var c = body.combat
	var facing: Vector3 = c.dash_dir if _started else body.aim_dir()
	var flat: = Vector3(facing.x, 0.0, facing.z)
	if flat.length_squared() < 0.0001:
		flat = Vector3(body.facing.x, 0.0, body.facing.z)
	if flat.length_squared() < 0.0001:
		flat = Vector3.RIGHT
	flat = flat.normalized()



	var spr: Sprite3D = body.get("sprite")
	var feet: Vector3 = body.global_position
	var sx: = 1.0
	var sy: = 1.0
	if is_instance_valid(spr):
		feet = spr.global_position
		sx = absf(spr.scale.x)
		sy = absf(spr.scale.y)
	var h: float = body.look_height() * sy
	var ref_h: = float(chev.get("ref_h", 21.0))



	var a: = cam.unproject_position(feet + Vector3.UP * h * 0.5)
	var b: = cam.unproject_position(feet + Vector3.UP * h * 0.5 + flat * maxf(h, 0.5))
	var d: = b - a
	if d.length() < 3.0 and is_instance_valid(c.opponent):
		d = cam.unproject_position(c.opponent.global_position) - a
	if d.length() < 1.0:
		d = Vector2(signf(flat.x) if flat.x != 0.0 else 1.0, 0.0)
	_ang = d.angle()

	_hpx = absf(cam.unproject_position(feet - Vector3.UP * h * 0.5).y
		- cam.unproject_position(feet + Vector3.UP * h * 0.5).y)
	_unit = _hpx / ref_h
	var w_unit: float = float(body.look_height()) / ref_h
	var tip_w: Vector3 = feet + flat * (float(chev.get("fwd", 12.0)) * w_unit * sx)\
	+ Vector3.UP * (float(chev.get("up", 13.0)) * w_unit * sy)
	_tip = cam.unproject_position(tip_w)
	_debug_face()

	var pform: = clampf(_t / maxf(windup, 0.01) * 1.0, 0.0, 1.0)
	pform = clampf((pform - 0.15) / 0.55, 0.0, 1.0)
	var alpha: = 1.0 if _fade < 0.0 else clampf(1.0 - _fade / 0.117, 0.0, 1.0)
	_draw_rings()
	if alpha <= 0.0:
		return
	if pform < 1.0:
		_streaks(pform, alpha)
	var form_a: = clampf((pform - 0.55) / 0.45, 0.0, 1.0)
	if form_a > 0.0:
		_chevron(minf(form_a, alpha), form_a)




func _capture_ring_anchor(c) -> void :
	var rp: Dictionary = chev.get("rings", {})
	if rp.is_empty() or not is_instance_valid(c.opponent):
		return
	var ih: float = c.opponent.look_height()
	var flat: Vector3 = c.opponent.global_position - body.global_position
	flat.y = 0.0
	if flat.length_squared() < 0.0001:
		flat = Vector3.RIGHT
	flat = flat.normalized()
	var fwd: = float(rp.get("fwd", 0.12)) * ih
	_ring_at = c.opponent.global_position - flat * (0.5 * ih) + Vector3.UP * (0.5 * ih) + flat * fwd
	_ring_h = ih




func _draw_rings() -> void :
	var rp: Dictionary = chev.get("rings", {})
	if rp.is_empty() or _fade < 0.0 or _ring_at == Vector3.INF:
		return
	var cam: = _cam()
	if cam == null or _ring_h <= 0.0:
		return
	var ms: = maxf(float(rp.get("ms", 260.0)), 1.0)
	var r: = clampf(_fade * 1000.0 / ms, 0.0, 1.0)
	var p: = cam.unproject_position(_ring_at)
	var hpx: = absf(cam.unproject_position(_ring_at - Vector3.UP * (_ring_h * 0.5)).y
		- cam.unproject_position(_ring_at + Vector3.UP * (_ring_h * 0.5)).y)
	var col: = Color(String(rp.get("col", "#ffffff")))
	col.a = 1.0 - r
	var wid: = maxf(hpx / float(rp.get("width", 24.0)), 1.5)
	var flat: = float(rp.get("flat", 0.5))
	for i in int(rp.get("n", 3)):
		var rx: = hpx * (float(rp.get("r0", 0.1)) + float(rp.get("dr", 0.1)) * float(i)
			+ float(rp.get("grow", 0.35)) * r)
		var pts: = PackedVector2Array()
		for k in 33:
			var a: = TAU * float(k) / 32.0
			pts.append(p + Vector2(cos(a) * rx, sin(a) * rx * flat))
		draw_polyline(pts, col, wid, true)



func _streaks(p: float, alpha: float) -> void :
	var n: = int(chev.get("streaks", 5))
	var c1: = Color(String(chev.get("c1", "#ffffff")))
	var c2: = Color(String(chev.get("c2", "#8fd3ff")))
	var r: = float(chev.get("r", 18.0))
	var a: = clampf(p * 3.0, 0.0, 1.0) * alpha
	for i in n:
		var an: = (float(i) - float(n - 1) * 0.5) * 0.42
		var rr: = (1.0 - p) * r + 1.0
		var sx: = cos(an) * rr + (1.0 - p) * 4.0
		var sy: = sin(an) * rr
		var e: = rr - minf(7.0, rr)
		_line(Vector2(sx, sy).round(), 
			Vector2(cos(an) * e, sin(an) * e).round(), (c1 if i % 2 == 0 else c2) * Color(1, 1, 1, a))



func _chevron(alpha: float, grow: float) -> void :
	var out: = Color(String(chev.get("out", "#14263a")))
	var body_c: = Color(String(chev.get("body", "#d9efff")))
	var core: = Color(String(chev.get("core", "#ffffff")))
	var tipc: = Color(String(chev.get("tip", "#8fd3ff")))
	var n: = float(chev.get("n", 9.0))
	var th: = float(chev.get("th", 2.0))
	var slope: = float(chev.get("slope", 0.62))
	var curve: = float(chev.get("curve", 0.0))
	var gap: = float(chev.get("gap", 5.0))
	var nest: = int(chev.get("nest", 1))
	var lo: = - floorf(th * 0.5)
	var hi: = ceilf(th * 0.5) - 1.0
	for pass_i in 3:
		for k in nest:
			var ox: = - float(k) * gap
			var nn: = maxf(2.0, floorf((n - float(k) * 2.0) * grow + 0.5))
			for i in int(nn) + 1:
				var dy: = floorf(float(i) * slope + curve * pow(float(i) / nn, 2.0) + 0.5)
				var x: = ox - float(i)
				for sg: float in [-1.0, 1.0]:
					var y: = sg * dy
					if pass_i == 0:
						var yy: = lo - 1.0
						while yy <= hi + 1.0:
							_plot(Vector2(x, y + yy), Color(out.r, out.g, out.b, alpha))
							if i == 0:
								_plot(Vector2(x + 1.0, y + yy), Color(out.r, out.g, out.b, alpha))
							yy += 1.0
						_plot(Vector2(x - 1.0, y + lo - 1.0), Color(out.r, out.g, out.b, alpha))
						_plot(Vector2(x - 1.0, y + hi + 1.0), Color(out.r, out.g, out.b, alpha))
					elif pass_i == 1:
						var col: = tipc if i < 3 else body_c
						var yy2: = lo
						while yy2 <= hi:
							_plot(Vector2(x, y + yy2), Color(col.r, col.g, col.b, alpha))
							yy2 += 1.0
					elif i > 1 and i < int(nn) - 1:
						_plot(Vector2(x, y), Color(core.r, core.g, core.b, alpha * 0.9))
