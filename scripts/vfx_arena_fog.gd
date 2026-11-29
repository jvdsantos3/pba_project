extends Control








const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0

var user: Node3D
var mode: = "smog"
var _age: = 0.0
var _life: = 2.7
var _rgb: = Color8(70, 30, 105)
var _hi: = Color8(155, 95, 195)
var _low: = false


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_arena_fog")
	if mode == "gas":
		_rgb = Color8(110, 80, 170)
		_hi = Color8(190, 160, 235)
		_low = true
		_life = 2.8


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _age > _life + 0.9 or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


func _puff(p: Vector2, r: float, a: float) -> void :
	if a <= 0.01 or r < 1.0:
		return

	for k in 5:
		draw_circle(p, r * (1.0 - k * 0.17), Color(_rgb, a * 0.2))
	draw_circle(p + Vector2( - r * 0.25, - r * 0.3), r * 0.4, Color(_hi, a * 0.3))


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or user.sprite == null:
		return
	var size: = get_viewport_rect().size
	var feet: Vector3 = user.sprite.global_position
	var uh: float = user.look_height()
	var hpx: = maxf(absf(cam.unproject_position(feet + Vector3.UP * uh).y - cam.unproject_position(feet).y) * ART_BOOST, ART_MIN_PX)
	var fwd: Vector3 = user.aim_dir()
	var mouth: = cam.unproject_position(feet + fwd * uh * 0.5 + Vector3.UP * uh * 0.5)
	var foe_c: = mouth + Vector2(hpx * 3.0, 0.0)
	if is_instance_valid(user.opponent):
		foe_c = cam.unproject_position(user.opponent.global_position + Vector3.UP * user.opponent.look_height() * 0.5)
	var base: = (foe_c - mouth).angle()
	var gust_t: = 0.45

	var n_gust: = 64 if mode == "smog" else 70
	if _age < gust_t + 0.9:
		for i in n_gust:
			if _age < i * 0.005:
				continue
			var q: = clampf((_age - i * 0.005) / (gust_t + 0.25), 0.0, 1.0)
			var th: = base + (_rnd(i + 3.0) - 0.5) * (2.2 if mode == "smog" else 1.7)
			var u: = q * (3.9 + _rnd(i + 9.0) * 4.5) * hpx * (1.0 if mode == "smog" else 1.05)
			var p: = mouth + Vector2(cos(th), sin(th) * (0.8 if mode == "smog" else 0.45)) * u
			if mode == "gas":
				p.y += q * hpx * 0.4
			p.y = clampf(p.y, size.y * (0.12 if mode == "smog" else 0.42), size.y * 0.97)
			var a: = (0.55 if mode == "smog" else 0.34) * (1.0 - q * (0.35 if mode == "smog" else 0.0)) * (1.0 - clampf((_age - gust_t - 0.3) / 0.6, 0.0, 1.0))
			var r: = hpx * ((0.1 + 0.32 * q) if mode == "smog" else (0.07 + 0.18 * q)) * 1.3
			_puff(p, r, a)

	var ag: = _age - 0.12
	if ag >= 0.0 and ag <= _life:
		var g: = _ease(ag / 0.7) * (1.0 - clampf((ag - _life * 0.6) / (_life * 0.4), 0.0, 1.0))
		var sp: = _ease(ag / 0.9)
		draw_rect(Rect2(Vector2.ZERO, size), Color(_rgb, 0.14 * g))
		var ring: = PackedVector2Array()
		var rr: = hpx * (0.4 + 7.0 * sp)
		for i in 49:
			var an: = TAU * i / 48.0
			ring.append(mouth + Vector2(0, hpx * 0.5) + Vector2(cos(an) * rr, sin(an) * rr * 0.32))
		draw_polyline(ring, Color(0.863, 0.745, 1.0, 0.6 * (1.0 - sp) * g), maxf(2.0, hpx / 12.0), true)
		var n: = 44 if mode == "smog" else 40
		for i in n:
			var tx: = _rnd(i * 3.0 + 1.0) * (size.x + 60.0) - 30.0
			var ty: = size.y * ((0.58 + 0.4 * _rnd(i * 3.0 + 2.0)) if _low else (0.31 + 0.63 * _rnd(i * 3.0 + 2.0)))
			var x: = mouth.x + (tx - mouth.x) * sp + sin(ag * 2.0 + i) * hpx * 0.12
			var y: = mouth.y + (ty - mouth.y) * sp + cos(ag * 1.7 + i * 1.3) * hpx * 0.06
			var r: = hpx * ((0.3 if _low else 0.45) + 0.4 * _rnd(i + 9.0)) * 1.3
			_puff(Vector2(x, y), r, (0.3 if _low else 0.34) * g)

		for body in get_tree().get_nodes_in_group("combatant"):
			if not is_instance_valid(body) or not body.alive() or body.sprite == null:
				continue
			var bf: Vector3 = body.sprite.global_position
			var bp: = cam.unproject_position(bf)
			var bh: = maxf(absf(cam.unproject_position(bf + Vector3.UP * body.look_height()).y - bp.y) * ART_BOOST, ART_MIN_PX)
			_bubbles(bp, bh, ag, g)
			if mode == "gas":
				_tendrils(bp, bh, ag, g)


func _bubbles(base_p: Vector2, h: float, ag: float, g: float) -> void :
	for i in 6:
		var ph: = fposmod(ag * 1.6 + _rnd(i + 4.0), 1.0)
		var p: = base_p + Vector2((_rnd(i + 8.0) - 0.5) * h * 0.9 + sin(ag * 10.0 + i) * h * 0.04, - ph * h * 0.9 - h * 0.1)
		var r: = h * (0.04 + 0.04 * _rnd(i + 6.0))
		var a: = (1.0 - ph) * g
		draw_circle(p, r, Color(0.706, 0.353, 0.9, 0.35 * a))
		draw_arc(p, r, 0.0, TAU, 14, Color("e8b8ff", a), maxf(1.0, r * 0.25), true)


func _tendrils(base_p: Vector2, h: float, ag: float, g: float) -> void :
	var rise: = _ease(ag / 0.8)
	for i in 6:
		var pts: = PackedVector2Array()
		for j in 11:
			var yy: = base_p.y - h * 0.05 - j * h * 0.085 * rise
			var xx: = base_p.x + (i - 2.5) * h * 0.15 + sin(j * 0.9 + i + ag * 5.0) * h * 0.05
			pts.append(Vector2(xx, yy))
		draw_polyline(pts, Color(0.722, 0.565, 0.933, 0.65 * g), maxf(1.5, h / 30.0), true)
