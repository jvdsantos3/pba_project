extends Control








const GROW: = 0.3
const SLICE: = 0.08
const HOLD: = 0.13
const RETRACT: = 0.22
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0

var user: Node3D
var foe: Node3D = null
var aim: = Vector3.RIGHT
var reach: = 4.0
var cut_side: = -1.0
var _age: = 0.0
var _tg: = Vector3.ZERO
var _frozen: = false


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_vine")
	_tg = _target_now()


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _ease_io(p: float) -> float:
	p = clampf(p, 0.0, 1.0)
	return 2.0 * p * p if p < 0.5 else 1.0 - pow(-2.0 * p + 2.0, 2.0) / 2.0


func _ease_out_hard(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 4.0)


func _bulb() -> Vector3:
	var h: float = user.look_height()
	var fwd: Vector3 = _tg - user.sprite.global_position
	fwd.y = 0.0
	var side: Vector3 = fwd.normalized() * h * 0.04 if fwd.length_squared() > 0.0001 else Vector3.ZERO
	return user.sprite.global_position + Vector3.UP * h * 0.7 + side


func _target_now() -> Vector3:
	if is_instance_valid(foe):
		return foe.global_position + Vector3.UP * foe.look_height() * 0.52
	return user.sprite.global_position + aim.normalized() * reach + Vector3.UP * user.look_height() * 0.52


func _process(delta: float) -> void :
	if not is_instance_valid(user):
		queue_free()
		return
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if not _frozen:
		if _age >= GROW:
			_frozen = true
		else:
			_tg = _target_now()
	if _age > GROW + SLICE + HOLD + RETRACT + 0.05:
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or user.sprite == null:
		return
	var feet: Vector3 = user.sprite.global_position
	var hpx: = maxf(absf(cam.unproject_position(feet + Vector3.UP * user.look_height()).y - cam.unproject_position(feet).y) * ART_BOOST, ART_MIN_PX)
	var bulb: = cam.unproject_position(_bulb())
	var tg: = cam.unproject_position(_tg)
	var dv: = tg - bulb
	var dist: = maxf(dv.length(), 1.0)
	var ax: = dv / dist
	var pv: = Vector2( - ax.y, ax.x)
	var ph: = _age
	var out: = 0.0
	var vig: = 1.0
	var side: = 0.0
	var alpha: = 1.0
	var slashing: = false
	var slice_q: = 0.0
	if ph < GROW:
		out = _ease_io(ph / GROW)
		vig = 1.0 - out * 0.45
	elif ph < GROW + SLICE:
		out = 1.0
		vig = 0.15
		slice_q = _ease_out_hard((ph - GROW) / SLICE)
		slashing = true
		side = cut_side * hpx * 0.8 * slice_q
	elif ph < GROW + SLICE + HOLD:
		out = 1.0
		vig = 0.15
		side = cut_side * hpx * 0.8
		slice_q = 1.0
	else:
		var r: = clampf((ph - GROW - SLICE - HOLD) / RETRACT, 0.0, 1.0)
		out = 1.0 - _ease_io(r)
		vig = 1.0 - r
		side = cut_side * hpx * 0.8 * (1.0 - r)
		alpha = 1.0 - r * r
		slice_q = 1.0
		if alpha <= 0.02:
			return
	var tip: = bulb + ax * dist * out + pv * side
	var m: = 30
	var pts: = PackedVector2Array()
	for i in m + 1:
		var u: = float(i) / m
		var amp: = hpx * 0.16 * vig * sin(PI * u)
		var w: = sin(TAU * (u * 1.15 - (1.0 - out) * 1.4)) * amp
		pts.append(bulb + (tip - bulb) * u + pv * w)
	_vine_line(pts, maxf(2.0, hpx * 0.115), alpha)
	if slice_q > 0.0 and ph < GROW + SLICE + HOLD * 2.0 + 0.001:
		_cut(tg, ax, pv, hpx, slashing, slice_q, ph, alpha)
	var ak: = ph - GROW - SLICE * 0.5
	if ak >= 0.0 and ak < 0.3:
		_debris(tg, pv, hpx, ak)
		if ak < 0.07:
			draw_line(tg - pv * hpx * 0.9, tg + pv * hpx * 0.9, Color(1, 1, 1, 1.0 - ak / 0.07), maxf(2.0, hpx * 0.09))



func _vine_line(pts: PackedVector2Array, w: float, a: float) -> void :
	var n: = pts.size()
	for i in range(1, n):
		var q: = float(i) / n
		var ww: = w * (1.0 - q * 0.6)
		draw_line(pts[i - 1], pts[i], Color(Color("123d18"), a), ww + 2.0, true)
		draw_line(pts[i - 1], pts[i], Color(Color("3fae3f") if i % 4 < 2 else Color("2f9a38"), a), ww, true)
		draw_line(pts[i - 1] + Vector2(0, - ww * 0.15), pts[i] + Vector2(0, - ww * 0.15), Color(Color("8de06a"), a), maxf(1.0, ww * 0.3), true)
	for i in range(5, n - 2, 6):
		var an: = (pts[i + 1] - pts[i]).angle()
		for sg in [-1.0, 1.0]:
			var c: Vector2 = pts[i] + Vector2.from_angle(an + sg * 0.9) * w * 0.7
			_leaf(c, an + sg * 0.9, w * 0.8, w * 0.36, Color(Color("123d18"), a))
			_leaf(c, an + sg * 0.9, w * 0.65, w * 0.26, Color(Color("5fd05a"), a))


func _leaf(c: Vector2, rot: float, rx: float, ry: float, col: Color) -> void :
	var poly: = PackedVector2Array()
	for i in 10:
		var t: = TAU * i / 10.0
		poly.append(c + Vector2(cos(t) * rx, sin(t) * ry).rotated(rot))
	draw_colored_polygon(poly, col)



func _cut(tg: Vector2, ax: Vector2, pv: Vector2, h: float, slashing: bool, slice_q: float, ph: float, alpha: float) -> void :
	var g: = 1.0 if slashing else 1.0 - clampf((ph - GROW - SLICE - HOLD) / HOLD, 0.0, 1.0)
	var from: = 0.0 if ph < GROW + SLICE else maxf(0.0, slice_q - 0.55)
	var n: = 14
	for i in n:
		var u0: = from + (slice_q - from) * i / n
		var u1: = from + (slice_q - from) * (i + 1) / n
		var s0: = (-1.0 + 2.0 * u0) * h * 0.8 * cut_side
		var s1: = (-1.0 + 2.0 * u1) * h * 0.8 * cut_side
		var b0: = - ax * h * 0.16 * sin(PI * u0)
		var b1: = - ax * h * 0.16 * sin(PI * u1)
		var taper: = sin(PI * (0.12 + 0.8 * u0))
		for pass_ in [["0d2f12", 0.22], ["4fcf3f", 0.15], ["c9ff9e", 0.08], ["ffffff", 0.028]]:
			draw_line(tg + pv * s0 + b0, tg + pv * s1 + b1, Color(Color(pass_[0]), alpha * g), 
				maxf(1.0, h * float(pass_[1]) * taper), true)



func _debris(tg: Vector2, pv: Vector2, h: float, ak: float) -> void :
	var q: = ak / 0.3
	for i in 7:
		var d: = cut_side * (1.0 if i % 2 else -1.0)
		var v: = (1.6 + _rnd(i + 3.0) * 2.2) * h
		var p: = tg + pv * d * v * ak - pv * h * 0.1 + Vector2(0, 5.0 * h * ak * ak)
		var sz: = maxf(1.0, h * 0.035)
		draw_rect(Rect2(p, Vector2(sz, sz)), Color(Color("8de06a") if i % 2 else Color.WHITE, (1.0 - q) * 0.95))
