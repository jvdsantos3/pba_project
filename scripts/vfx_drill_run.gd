extends Control















var combat: RefCounted = null
var body: Node3D = null
var dir: = Vector3.ZERO
var body_h: = 1.0
var ad: Dictionary = {}
var _t: = 0.0
var _post: = -1.0
var _hit: = false
var _at: = Vector3.INF
var _foe_h: = 1.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_drill_run")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	if not is_instance_valid(combat) or not is_instance_valid(body):
		queue_free()
		return
	_t += delta
	if _post < 0.0:
		if float(combat.dash_t) <= 0.0:
			_post = 0.0
		elif _t > 3.0:
			queue_free()
			return
	else:
		_post += delta

	if not _hit and bool(combat._dash_hit) and is_instance_valid(combat.opponent):
		_hit = true
		_foe_h = combat.opponent.look_height()
		_at = combat.opponent.global_position
	var col: = _col_cfg()
	if _hit and _post >= maxf(float(col.get("ms", 500.0)) / 1000.0, float(_dirt_cfg().get("ms", 650.0)) / 1000.0):
		queue_free()
		return
	if not _hit and _post > 0.4:
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0 or ad.is_empty():
		return


	if _post < 0.0:
		_cone(cam)
	if _hit:
		_column(cam)
		_dirt(cam, _at, _foe_h)


func _col_cfg() -> Dictionary:
	var c = ad.get("column", {})
	return c if c is Dictionary else {}


func _dirt_cfg() -> Dictionary:
	var d = ad.get("dirt", {})
	return d if d is Dictionary else {}


func _hpx(cam: Camera3D, at: Vector3, h: float) -> float:
	return absf(cam.unproject_position(at - Vector3(0, h * 0.5, 0)).y
		- cam.unproject_position(at + Vector3(0, h * 0.5, 0)).y)




func _cone(cam: Camera3D) -> void :
	var s = body.get("sprite")
	var origin: Vector3 = s.global_position if s is Node3D else body.global_position
	var feet: = cam.unproject_position(origin)
	var hpx: = _hpx(cam, origin, body_h)
	if hpx <= 0.0:
		return
	var cfg: Dictionary = ad.get("cone", {})


	var side: = 1.0
	if dir.length_squared() > 0.0001 and cam.unproject_position(origin + dir).x < feet.x:
		side = -1.0
	var head: = feet + Vector2(side * float(cfg.get("fwd", 0.4)) * hpx, - float(cfg.get("up", 0.4)) * hpx)
	var col: = Color(String(cfg.get("col", "#a8844c")))
	var hi: = Color(String(cfg.get("hi", "#c9a566")))
	var wid: = maxf(2.0, hpx / float(cfg.get("w", 16.0)))
	var n: = int(cfg.get("rings", 4))
	for i in n:
		var g: = 1.0 + float(i) * float(cfg.get("grow", 0.8))
		var c: = head + Vector2(side * (float(cfg.get("d0", 0.15)) + float(cfg.get("dd", 0.22)) * float(i)) * hpx, 0.0)
		var rx: = float(cfg.get("r0", 0.1)) * hpx * g
		var ry: = float(cfg.get("ry0", 0.2)) * hpx * g
		var pts: = PackedVector2Array()
		for k in 33:
			var a: float = TAU * float(k) / 32.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))

		draw_polyline(pts, col, wid, true)


		var a0: float = float(cfg.get("spin", 9.0)) * _t + float(i) * 1.7
		var arc: = PackedVector2Array()
		for k in 13:
			var a: float = a0 + 1.2 * float(k) / 12.0
			arc.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_polyline(arc, hi, wid, true)
	var fcol: = Color(String(cfg.get("fleck_col", "#6a4e28")))
	var fsz: = maxf(2.0, hpx / float(cfg.get("fleck_size", 16.0)))
	for i in int(cfg.get("flecks", 6)):
		var a: float = float(cfg.get("fleck_spin", 12.0)) * _t + float(i)
		var g: = float(i % 3 + 1) * 0.7
		var p: = head + Vector2(side * float(cfg.get("fleck_fwd", 0.2)) * hpx + cos(a) * float(cfg.get("fleck_rx", 0.2)) * hpx * g, 
			sin(a) * float(cfg.get("fleck_ry", 0.14)) * hpx * g)
		draw_rect(Rect2(p, Vector2(fsz, fsz)), fcol)





func _column(cam: Camera3D) -> void :
	if not is_instance_valid(combat.opponent):
		return
	var s = combat.opponent.get("sprite")
	var origin: Vector3 = s.global_position if s is Node3D else combat.opponent.global_position


	origin.y = combat.opponent.global_position.y
	var feet: = cam.unproject_position(origin)
	var hpx: = _hpx(cam, origin, _foe_h)
	if hpx <= 0.0:
		return
	var cfg: = _col_cfg()
	var ms: = maxf(float(cfg.get("ms", 500.0)), 1.0)
	var r: = clampf(_post * 1000.0 / ms, 0.0, 1.0)
	var hh: = float(cfg.get("h", 0.9)) * hpx * sin(PI * r)
	if hh <= 0.5:
		return
	var w: = float(cfg.get("w", 0.5)) * hpx
	var x0: = feet.x + float(cfg.get("fwd", -0.4)) * hpx
	var col: = Color(String(cfg.get("col", "#8a6a3a")))
	col.a = float(cfg.get("alpha", 0.8)) * (1.0 - r)
	draw_rect(Rect2(Vector2(x0, feet.y - hh), Vector2(w, hh)), col)
	var stripe: = Color(String(cfg.get("stripe", "#c9a566")))
	stripe.a = col.a
	draw_rect(Rect2(Vector2(x0, feet.y - hh), Vector2(float(cfg.get("stripe_w", 0.12)) * hpx, hh)), stripe)



func _dirt(cam: Camera3D, at: Vector3, h: float) -> void :
	if at == Vector3.INF:
		return
	var cfg: = _dirt_cfg()
	var ms: = maxf(float(cfg.get("ms", 650.0)), 1.0)
	var age: = _post * 1000.0
	if age > ms:
		return
	var p0: = cam.unproject_position(at)
	var hpx: = _hpx(cam, at, h)
	if hpx <= 0.0:
		return
	var t: = age / 1000.0
	var col: = Color(String(cfg.get("col", "#8a6a3a")))
	var col2: = Color(String(cfg.get("col2", "#c9a566")))
	col.a = 1.0 - clampf(age / ms, 0.0, 1.0)
	col2.a = col.a
	var sz: = maxf(2.0, hpx / float(cfg.get("size", 14.0)))
	var up: = float(cfg.get("up", 1.5))
	for i in int(cfg.get("n", 14)):

		var ka: = sin(float(i + 9) * 127.1 + 311.7) * 43758.5453
		var kv: = sin(float(i + 31) * 127.1 + 311.7) * 43758.5453
		var a: float = - PI * 0.5 + (ka - floor(ka) - 0.5) * 2.2
		var v: float = (1.6 + (kv - floor(kv)) * 2.6) * hpx * up
		var p: = p0 + Vector2(cos(a) * v * t, sin(a) * v * t + 5.0 * hpx * t * t)
		draw_rect(Rect2(p, Vector2(sz, sz)), col2 if i % 3 == 0 else col)
