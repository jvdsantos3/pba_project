extends Control








const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const V: = 0.11
const R0: = 0.25
const R1: = 0.36

var user: Node3D
var windup: = 0.14
var offset: = Vector3.ZERO
var _t: = 0.0
var _e: = -1.0
var _origin: = Vector3.ZERO


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_teleport")
	_origin = user.sprite.global_position



func launch(step: Vector3) -> void :
	if step == Vector3.INF:
		queue_free()
		return
	offset = step
	_origin = user.sprite.global_position
	_e = 0.0


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


static func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)


func _process(delta: float) -> void :
	if not is_instance_valid(user):
		queue_free()
		return
	var d: float = delta * user.combat.battle_speed()
	_t += d
	if _e >= 0.0:
		_e += d
		if _e > 0.75:
			queue_free()
			return
	elif _t > windup + 0.5:
		queue_free()
		return
	_pose()
	queue_redraw()



func _pose() -> void :
	var sx: = 1.0
	var sy: = 1.0
	if _e < 0.0:
		var p: = _ease(_t / maxf(windup, 0.001))
		sx = 1.0 + 0.04 * p
		sy = 1.0 - 0.04 * p
	elif _e < V:
		var p2: = _ease(_e / V)
		sx = 1.0 + 0.6 * p2
		sy = 1.0 - 0.96 * p2
	elif _e < R0:
		sx = 0.02
		sy = 0.02
	elif _e < R1:
		var p3: = _ease((_e - R0) / (R1 - R0))
		sx = 1.6 - 0.6 * p3
		sy = 0.04 + 0.96 * p3
	user.fx_deform = Vector2(sx, sy)


func _exit_tree() -> void :
	if is_instance_valid(user):
		user.fx_deform = Vector2.ONE


func _sparkle(c: Vector2, r: float, col: Color) -> void :
	if col.a <= 0.01 or r < 1.0:
		return
	var pts: = PackedVector2Array()
	for i in 8:
		var an: = i * PI / 4.0
		var rr: = r * (0.28 if i % 2 == 1 else 1.0)
		pts.append(c + Vector2(cos(an), sin(an)) * rr)
	draw_colored_polygon(pts, col)


func _gring(c: Vector2, r: float, col: Color, w: float) -> void :
	if col.a <= 0.01:
		return
	var pts: = PackedVector2Array()
	for k in 33:
		var an: = TAU * k / 32.0
		pts.append(c + Vector2(cos(an) * r, sin(an) * r * 0.38))
	draw_polyline(pts, col, maxf(1.0, w), true)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or user.sprite == null:
		return
	var feet: Vector3 = _origin if _e >= 0.0 else user.sprite.global_position
	var o: = cam.unproject_position(feet)
	var h: = maxf(absf(cam.unproject_position(feet + Vector3.UP * user.look_height()).y - o.y) * ART_BOOST, ART_MIN_PX)
	var pink: = Color("ffe0ff")
	var blue: = Color("bcd0ff")
	if _e < 0.0:
		var g: = clampf(_t / maxf(windup, 0.001), 0.0, 1.0)
		for i in 6:
			var q: = fposmod(_t * 5.0 + float(i) / 6.0, 1.0)
			_sparkle(o + Vector2(h * 0.1 + cos(i * 1.05) * h * 0.4 * (1.0 - q), - h * 0.55 + sin(i * 1.05) * h * 0.4 * (1.0 - q)), 
				h * 0.05, Color(pink, g * (1.0 - q)))
		return
	var dest: = cam.unproject_position(feet + offset)
	var e: = _e
	if e < R0:
		var a: = 1.0 - clampf((e - V) / 0.2, 0.0, 1.0)
		var ww: = h * 0.34 * (1.0 - clampf(e / R0, 0.0, 1.0) * 0.6)
		var top: = o.y - h * 2.0
		var mid: = o.y - h * 0.8

		draw_polygon(PackedVector2Array([Vector2(o.x - ww / 2, top), Vector2(o.x + ww / 2, top), Vector2(o.x + ww / 2, mid), Vector2(o.x - ww / 2, mid)]), 
			PackedColorArray([Color(1.0, 0.78, 1.0, 0.0), Color(1.0, 0.78, 1.0, 0.0), Color(1.0, 0.745, 0.98, 0.35 * a), Color(1.0, 0.745, 0.98, 0.35 * a)]))
		draw_polygon(PackedVector2Array([Vector2(o.x - ww / 2, mid), Vector2(o.x + ww / 2, mid), Vector2(o.x + ww / 2, o.y), Vector2(o.x - ww / 2, o.y)]), 
			PackedColorArray([Color(1.0, 0.745, 0.98, 0.35 * a), Color(1.0, 0.745, 0.98, 0.35 * a), Color(0.9, 0.92, 1.0, 0.85 * a), Color(0.9, 0.92, 1.0, 0.85 * a)]))
		for i in 12:
			var q: = fposmod(e * 4.0 + float(i) / 12.0, 1.0)
			_sparkle(Vector2(o.x + (_rnd(i) - 0.5) * h * 0.6, o.y - q * h * 1.6), h * 0.06, Color(pink if i % 2 == 1 else blue, (1.0 - q) * a))
		var rg: = clampf(e / 0.25, 0.0, 1.0)
		_gring(o + Vector2(0, 3), h * (0.2 + 0.7 * rg), Color(1.0, 0.69, 0.94, 0.7 * (1.0 - rg)), h / 22.0)
	if e >= R0 - 0.03 and e < R1 + 0.3:
		var q2: = clampf((e - R0 + 0.03) / 0.33, 0.0, 1.0)
		for i in 10:
			var an: = i * 0.63
			_sparkle(dest + Vector2(cos(an) * h * 0.8 * (1.0 - q2), - h * 0.5 + sin(an) * h * 0.5 * (1.0 - q2)), 
				h * 0.06, Color(pink if i % 2 == 1 else blue, (1.0 - q2 * 0.5) if q2 < 1.0 else 0.0))
		_gring(dest + Vector2(0, 3), h * (0.8 - 0.6 * q2), Color(blue, 0.7 * (1.0 - q2)), h / 22.0)
	if e >= V and e < R1:
		draw_dashed_line(o + Vector2(0, - h * 0.3), dest + Vector2(0, - h * 0.3), Color(1.0, 0.69, 0.94, 0.4 * (1.0 - clampf((e - V) / 0.23, 0.0, 1.0))), 1.5, 4.0)
