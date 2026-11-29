extends Control




const TEX: = "res://assets/vfx/pmd/feather.png"
const FRAME: = 32.0

var body: Node3D = null
var fp: Dictionary = {}
var windup: = 0.2
var _t: = 0.0
var _started: = false
var _spawn_t: = 0.0
var _spawned: = 0
var _tex: Texture2D
var _trail: Array = []
var _burst_age: = -1.0
var _burst_at: = Vector3.ZERO
var _burst_h: = 1.0
var _burst_side: = 1.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("style_a_feathers")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tex = load(TEX)



static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)



func burst(at: Vector3) -> void :
	if _burst_age >= 0.0:
		return
	_burst_age = 0.0
	_burst_at = at
	_burst_h = body.look_height()
	_burst_side = body._cam_side(body.combat.dash_dir)


func _process(delta: float) -> void :
	_t += delta
	if not is_instance_valid(body) or body.get("combat") == null:
		queue_free()
		return
	var c = body.combat
	if float(c.dash_t) > 0.0:
		_started = true
		_spawn_t -= delta
		if _spawn_t <= 0.0 and _spawned < int(fp.get("n", 10)):
			_spawn_t = float(fp.get("every", 0.026))
			_shed()
	for f in _trail:
		f.age += delta
	_trail = _trail.filter( func(f): return f.age < float(fp.get("life", 0.7)))
	if _burst_age >= 0.0:
		_burst_age += delta
	var interrupted: bool = not _started and _t > windup + 0.06
	var dash_over: bool = _started and float(c.dash_t) <= 0.0
	var burst_done: bool = _burst_age < 0.0 or _burst_age > float(fp.get("burst_life", 0.52))
	if (interrupted or dash_over) and _trail.is_empty() and burst_done or _t > 4.0:
		queue_free()
		return
	queue_redraw()



func _shed() -> void :
	var i: = _spawned
	_spawned += 1
	var h: float = body.look_height()
	var dir: Vector3 = body.combat.dash_dir
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.RIGHT
	var r1: = _rnd(i + 1.0)
	var spr: Vector3 = body.sprite.global_position if body.get("sprite") != null else body.global_position
	_trail.append({"i": i, "age": 0.0, "h": h, "back": - dir, "r1": r1, "r2": _rnd(i + 9.0), "r3": _rnd(i + 21.0), 
		"origin": spr - dir * h * 0.05 + Vector3.UP * h * (0.38 + 0.2 * r1)})


func _feather(p: Vector2, frame: int, side: float, rot: float, alpha: float, flip: bool) -> void :
	if alpha <= 0.0 or _tex == null:
		return
	draw_set_transform(p, rot, Vector2(-1.0 if flip else 1.0, 1.0))
	draw_texture_rect_region(_tex, Rect2( - side * 0.5, - side * 0.5, side, side), 
		Rect2(float(frame % 6) * FRAME, 0.0, FRAME, FRAME), Color(String(fp.get("tint", "#ffffff"))) * Color(1, 1, 1, alpha))


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body == null or not is_instance_valid(body):
		return
	var right: = cam.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var life: = float(fp.get("life", 0.7))
	for f in _trail:
		var q: float = f.age
		var h: float = f.h
		var pos: Vector3 = f.origin + f.back * (h * (0.35 + 0.5 * f.r2) * q * 1.4)\
		+ right * (sin(q * 9.0 + f.i) * h * 0.06)\
		+ Vector3.UP * ( - h * 1.21 * q * q + h * 0.1 * sin(q * 3.1) * (1.0 - q))
		if cam.is_position_behind(pos):
			continue
		var hpx: = absf(cam.unproject_position(pos).y - cam.unproject_position(pos + Vector3.UP * h).y)
		var rot: float = (q * 6.0 + f.i) * (1.0 if f.r3 > 0.5 else -1.0) * 0.9
		_feather(cam.unproject_position(pos), int(f.age * 1000.0 / 70.0), hpx * float(fp.get("size", 0.37)), 
			rot, 1.0 - pow(f.age / life, 2.2), f.r2 > 0.5)
	if _burst_age >= 0.0:
		var bl: = float(fp.get("burst_life", 0.52))
		var n: = int(fp.get("burst_n", 7))
		var q: = _burst_age
		var origin: = cam.unproject_position(_burst_at)
		var hpx: = absf(cam.unproject_position(_burst_at).y - cam.unproject_position(_burst_at + Vector3.UP * _burst_h).y)
		var d: = 1.0 - exp( - q * 5.0)
		for i in n:
			var an: = - PI * 0.85 + float(i) / maxf(n - 1.0, 1.0) * PI * 1.1 + _rnd(i + 40.0) * 0.3
			var sp: = _burst_h * (0.9 + 0.8 * _rnd(i + 50.0))
			var off: = Vector2(cos(an) * _burst_side, sin(an)) * (sp * d * 0.55) / maxf(_burst_h, 0.001) * hpx
			off.y += 0.5 * q * q * hpx
			_feather(origin + off, int(_burst_age * 1000.0 / 60.0), hpx * float(fp.get("size", 0.37)), 
				(q * 9.0 + i) * (1.0 if i % 2 == 1 else -1.0), 1.0 - pow(_burst_age / bl, 2.0), i % 2 == 0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
