extends Control




const LiveWire: = preload("res://scripts/vfx_live_wire.gd")
const OUT: = Color("c040ff")
const MID: = Color("e078ff")
const CORE: = Color("fff0ff")
const REROLL: = 0.05
const BURST: = 0.35

var ball: Node3D
var _t: = 0.0
var _at: = Vector3.ZERO
var _pop_age: = -1.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: = delta * (float(b.fight_speed()) if b != null else 1.0)
	_t += d
	if is_instance_valid(ball) and float(ball._pop_t) < 0.0 and is_instance_valid(ball._bubble):
		_at = ball._bubble.global_position
	elif _pop_age < 0.0:
		_pop_age = 0.0
	else:
		_pop_age += d
		if _pop_age > BURST:
			queue_free()
			return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(_at):
		return
	var c: = cam.unproject_position(_at)
	var h: = float(ball.h) if is_instance_valid(ball) else 1.0
	var size: = float((ball.cfg as Dictionary).get("size", 1.7)) if is_instance_valid(ball) else 1.4
	var r: = c.distance_to(cam.unproject_position(_at + cam.global_basis.x * size * h * 0.25))
	var seed: = floorf(_t / REROLL)
	if _pop_age < 0.0:
		for k in 4:
			var an: = (k / 4.0 + LiveWire._rnd(seed + k * 3.0) * 0.2) * TAU
			var a: = c + Vector2(cos(an), sin(an)) * r * 1.05
			var e: = c + Vector2(cos(an + 0.3), sin(an + 0.3)) * r * 2.0
			_stroke(LiveWire._jag(a, e, r, seed * 7.0 + k, 0.35, 4), r, 0.95)
		return
	var q: = _pop_age / BURST
	var reach: = r * (1.0 + 3.0 * (1.0 - pow(1.0 - minf(q * 2.0, 1.0), 3.0)))
	for k in 6:
		var an: = (k / 6.0 + LiveWire._rnd(seed + k * 5.0) * 0.12) * TAU
		_stroke(LiveWire._jag(c + Vector2(cos(an), sin(an)) * r * 0.5, c + Vector2(cos(an), sin(an)) * reach, r, seed * 11.0 + k, 0.3, 5), r, 1.0 - q)


func _stroke(pts: PackedVector2Array, r: float, a: float) -> void :
	if pts.size() < 2 or a <= 0.01:
		return
	draw_polyline(pts, Color(OUT, a * 0.5), maxf(4.0, r * 0.22), true)
	draw_polyline(pts, Color(MID, a), maxf(2.0, r * 0.1), true)
	draw_polyline(pts, Color(CORE, a), maxf(1.0, r * 0.04), true)
