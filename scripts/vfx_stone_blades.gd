extends Control







const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const N: = 8
const STAGGER: = 0.035
const FLIGHT: = 0.26

var user: Node3D
var anchor: = Vector3.ZERO
var body_h: = 1.0
var windup: = 0.3
var cfg: = {}
var _age: = 0.0
var _hit: = -1.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_stone_blades")


func strike(_foes: Array) -> void :
	if _hit < 0.0:
		_hit = 0.0


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_age += d
	if _hit >= 0.0:
		_hit += d
		if _hit > N * STAGGER + FLIGHT + 0.6:
			queue_free()
			return
	elif _age > windup + 1.5 or not is_instance_valid(user):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or user.sprite == null:
		return
	var feet: Vector3 = user.sprite.global_position
	var uh: float = user.look_height()
	var hpx: = maxf(absf(cam.unproject_position(feet + Vector3.UP * uh).y - cam.unproject_position(feet).y) * ART_BOOST, ART_MIN_PX)
	var aim: = anchor - user.global_position
	aim.y = 0.0
	aim = aim.normalized() if aim.length_squared() > 0.0001 else Vector3.RIGHT
	var centre: = cam.unproject_position(feet + aim * uh * 0.12 + Vector3.UP * uh * 0.62)
	var foe_c: = cam.unproject_position(anchor + Vector3.UP * body_h * 0.5)
	var fhpx: = maxf(absf(cam.unproject_position(anchor + Vector3.UP * body_h).y - cam.unproject_position(anchor).y) * ART_BOOST, ART_MIN_PX)


	hpx = minf(hpx, fhpx * 1.8)
	var g: = clampf(_age / maxf(windup, 0.001), 0.0, 1.0)
	for i in N:
		var fi: = i * STAGGER
		var th: = float(i) / N * TAU + minf(_age, windup + fi) * 8.0 * (1.0 + 2.0 * g)
		var rr: = hpx * (0.35 + 0.35 * _ease(g))
		var op: = centre + Vector2(cos(th) * rr, sin(th) * rr * 0.45)
		var released: = _hit >= 0.0 and _hit >= fi
		if not released:
			var al: = _ease(_age / (windup * 0.5))
			_blade(op, hpx * 0.52 * al, hpx * 0.15 * al, th, al, (g - 0.7) * 3.0 if g > 0.7 else 0.0)
			continue
		var e: = _hit - fi
		var p: = clampf(e / FLIGHT, 0.0, 1.0)
		var tx: = foe_c + Vector2((_rnd(i) - 0.5) * fhpx * 0.25, (_rnd(i + 5.0) - 0.5) * fhpx * 0.5)
		var an: = (tx - op).angle()
		if p < 1.0:
			for j in range(3, 0, -1):
				var pp: = maxf(0.0, p - j * 0.06)
				_blade(op.lerp(tx, pp * pp), hpx * 0.52 * (1.0 - j * 0.18), hpx * 0.15, an, 0.35 - j * 0.08, 0.0)
			_blade(op.lerp(tx, p * p), hpx * 0.52, hpx * 0.15, an, 1.0, 0.4)
		else:
			var lodged_age: = _hit - (N - 1) * STAGGER - FLIGHT
			var fade: = 1.0 - clampf((lodged_age - 0.38) / 0.14, 0.0, 1.0)
			if fade > 0.0:
				_blade(tx - Vector2(cos(an), sin(an)) * fhpx * 0.12, hpx * 0.52, hpx * 0.15, an, fade, 0.0)



func _blade(p: Vector2, l: float, w: float, ang: float, a: float, glow: float) -> void :
	if a <= 0.01 or l < 1.0:
		return
	var b: = w * 0.5
	var rot: = func(x: float, y: float) -> Vector2: return p + Vector2(x, y).rotated(ang)
	if glow > 0.0:
		draw_colored_polygon(PackedVector2Array([rot.call( - b, 0), rot.call(l * 0.3, - b * 1.7), rot.call(l * 1.1, 0), rot.call(l * 0.3, b * 1.7)]), 
			Color(1.0, 0.941, 0.667, glow * 0.4))
	draw_colored_polygon(PackedVector2Array([rot.call( - b * 0.2, - b * 1.05), rot.call(l * 0.45, - b * 1.1), rot.call(l, 0), 
		rot.call(l * 0.45, b * 1.1), rot.call( - b * 0.2, b * 1.05), rot.call( - b * 0.8, 0)]), Color("2a2218", a))
	draw_colored_polygon(PackedVector2Array([rot.call( - b * 0.1, - b * 0.9), rot.call(l * 0.45, - b * 0.95), rot.call(l * 0.97, 0), 
		rot.call(l * 0.45, b * 0.95), rot.call( - b * 0.1, b * 0.9), rot.call( - b * 0.65, 0)]), Color("8f8678", a))
	draw_colored_polygon(PackedVector2Array([rot.call( - b * 0.1, - b * 0.9), rot.call(l * 0.45, - b * 0.95), rot.call(l * 0.97, 0), rot.call(l * 0.1, 0)]), 
		Color("d4cab6", a))
	draw_line(rot.call(l * 0.05, - b * 0.7), rot.call(l * 0.92, - b * 0.02), Color(1, 1, 1, a), maxf(1.0, w * 0.07), true)
