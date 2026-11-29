extends Control






const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const SLASH: = 0.24
const TAIL: = 0.38

var user: Node3D
var windup: = 0.3
var _age: = 0.0
var _end: = -1.0
var _slashes: Array = []


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_thrash")



func slash(foe: Node3D, k: int) -> void :
	_slashes.append({"foe": foe, "k": k, "t": _age})



func finish() -> void :
	if _end < 0.0:
		_end = _age


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void :
	if not is_instance_valid(user):
		queue_free()
		return
	_age += delta * user.combat.battle_speed()
	if _end >= 0.0 and _age - _end > TAIL + 0.3:
		queue_free()
		return
	if _end < 0.0 and user.combat.prepare_t <= 0.0 and _age < windup * 0.8:
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or user.sprite == null:
		return
	var feet: Vector3 = user.sprite.global_position
	var h: = maxf(absf(cam.unproject_position(feet + Vector3.UP * user.look_height()).y - cam.unproject_position(feet).y) * ART_BOOST, ART_MIN_PX)
	if _age >= windup * 0.3:
		var a: = minf(1.0, (_age - windup * 0.3) / 0.15)
		if _end >= 0.0:
			a *= 1.0 - clampf((_age - _end - TAIL) / 0.3, 0.0, 1.0)
		var pul: = 1.0 + 0.18 * sin(_age * 30.0)
		var at: = cam.unproject_position(feet + Vector3.UP * user.look_height() * 1.0)
		_anger(at, h * 0.2 * pul, a)
	for s in _slashes:
		var e: float = _age - float(s.t)
		if e < 0.0 or e > SLASH or not is_instance_valid(s.foe):
			continue
		var q: = e / SLASH
		var c: = cam.unproject_position(s.foe.global_position + Vector3.UP * s.foe.look_height() * 0.5)
		var ang: = (_rnd(int(s.k) + 3.0) - 0.5) * 2.2 + (0.6 if int(s.k) % 2 == 1 else -0.6)
		var r: = h * (0.45 + 0.2 * q)
		draw_arc(c, r, ang - 1.0, ang + 1.0, 14, Color(0.847, 0.271, 0.165, 1.0 - q), h * 0.13 * (1.0 - q * 0.5), true)
		draw_arc(c, r, ang - 1.0, ang + 1.0, 14, Color(1, 1, 1, 1.0 - q), h * 0.07 * (1.0 - q * 0.5), true)


func _anger(p: Vector2, r: float, a: float) -> void :
	for q in 4:
		var an: = q * PI * 0.5 + PI * 0.25
		draw_arc(p + Vector2(cos(an), sin(an)) * r * 0.55, r * 0.5, an + PI * 0.6, an + PI * 1.4, 10, 
			Color(0.91, 0.188, 0.125, a), maxf(2.0, r * 0.3), true)
