extends Control





const TEX: = preload("res://assets/vfx/pmd/slash_blue_rse.png")
const FRAME: = 32
const FRAMES: = 4
const FPS: = 26.0
const FILL: = Color(0.471, 0.51, 1.0, 0.55)
const EDGE: = Color(0.745, 0.784, 1.0, 0.95)

var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var talon: Dictionary = {}
var foe: Node3D
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_dragon_claw")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta
	var spr: Node3D = foe.get("sprite") if is_instance_valid(foe) else null
	if spr != null:
		var back: = Vector3(dir.x, 0.0, dir.z)
		back = back.normalized() * (0.1 * body_h) if back.length_squared() > 0.0001 else Vector3.ZERO
		anchor = spr.global_position - back + Vector3(0, body_h * 0.5, 0)
	queue_redraw()
	if _t * 1000.0 > float(talon.get("ms", 520.0)) + 60.0:
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var p: = cam.unproject_position(anchor)
	var a_lo: = cam.unproject_position(anchor - Vector3(0, body_h * 0.5, 0))
	var a_hi: = cam.unproject_position(anchor + Vector3(0, body_h * 0.5, 0))
	var hpx: = absf(a_lo.y - a_hi.y)
	if hpx <= 0.0:
		return
	var age: = _t * 1000.0
	if age >= float(talon.get("ms", 520.0)):
		return

	var side: = 1.0
	if dir.length_squared() > 0.0001 and cam.unproject_position(anchor + dir).x < p.x:
		side = -1.0
	var ang: = float(talon.get("ang", -0.55)) * side
	var pr: = clampf((age + float(talon.get("lead_ms", 30.0))) / maxf(float(talon.get("grow_ms", 130.0)), 1.0), 0.0, 1.0)
	var a: = 1.0 - clampf((age - float(talon.get("fade_at", 160.0))) / maxf(float(talon.get("fade_ms", 360.0)), 1.0), 0.0, 1.0)
	_talons(p, hpx, ang, pr, a)
	_sheet(p, hpx, ang, age, a)





func _talons(p: Vector2, hpx: float, ang: float, pr: float, a: float) -> void :
	if a <= 0.0 or pr <= 0.0:
		return
	var length: = float(talon.get("len", 1.5)) * hpx * pr
	var gap: = float(talon.get("gap", 0.3)) * hpx
	var fill: = Color(FILL, FILL.a * a)
	var edge: = Color(EDGE, EDGE.a * a)
	var wid: = maxf(1.0, hpx / 30.0)
	draw_set_transform(p, ang, Vector2.ONE)
	for i in 3:
		var off: = (float(i) - 1.0) * gap
		var tip: = -0.75 * hpx + length


		var cx: = minf(-0.1 * hpx, tip - 2.0)
		var p0: = Vector2(-0.75 * hpx, off)
		var p1: = Vector2(tip, off)
		var c_up: = Vector2(cx, off - 0.2 * hpx)
		var c_lo: = Vector2(cx, off + 0.07 * hpx)
		var prev_up: = p0
		var prev_lo: = p0
		var up: = PackedVector2Array([p0])
		var lo: = PackedVector2Array([p0])
		for k in 12:
			var q: = (float(k) + 1.0) / 12.0
			var up1: = _quad(p0, c_up, p1, q)
			var lo1: = _quad(p0, c_lo, p1, q)
			draw_colored_polygon(PackedVector2Array([prev_up, up1, lo1, prev_lo]), fill)
			up.append(up1)
			lo.append(lo1)
			prev_up = up1
			prev_lo = lo1
		draw_polyline(up, edge, wid, true)
		draw_polyline(lo, edge, wid, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _quad(p0: Vector2, c: Vector2, p1: Vector2, t: float) -> Vector2:
	var u: = 1.0 - t
	return u * u * p0 + 2.0 * u * t * c + t * t * p1



func _sheet(p: Vector2, hpx: float, ang: float, age: float, a: float) -> void :
	var frame: = int(age / 1000.0 * FPS)
	if frame < 0 or frame >= FRAMES:
		return
	var s: = float(talon.get("size", 1.4)) * hpx
	draw_set_transform(p, ang, Vector2.ONE)
	draw_texture_rect_region(TEX, Rect2( - s * 0.5, - s * 0.5, s, s), 
		Rect2(frame * FRAME, 0, FRAME, FRAME), Color(1.0, 1.0, 1.0, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
