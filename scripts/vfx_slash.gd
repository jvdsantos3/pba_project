extends Control





const TEX: = preload("res://assets/vfx/pmd/slash.png")
const FRAME: = 48
const FRAMES: = 8
const FPS: = 24.0

var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var rake: Dictionary = {}
var foe: Node3D
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_slash")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta


	var spr: Node3D = foe.get("sprite") if is_instance_valid(foe) else null
	if spr != null:
		var back: = Vector3(dir.x, 0.0, dir.z)
		back = back.normalized() * (0.1 * body_h) if back.length_squared() > 0.0001 else Vector3.ZERO
		anchor = spr.global_position - back + Vector3(0, body_h * 0.5, 0)
	queue_redraw()
	if _t * 1000.0 > float(rake.get("ms", 560.0)) + 60.0:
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

	var side: = 1.0
	if dir.length_squared() > 0.0001 and cam.unproject_position(anchor + dir).x < p.x:
		side = -1.0
	var ang: = float(rake.get("ang", -0.6)) * side
	var fade_from: = 250.0
	var fade_ms: = 300.0
	var a: = 1.0 - clampf((age - fade_from) / fade_ms, 0.0, 1.0)
	_blade(p, hpx, ang, a)
	_glint(p, hpx, ang, age)
	_sheet(p, hpx, ang, age)




func _blade(p: Vector2, hpx: float, ang: float, a: float) -> void :
	if a <= 0.0:
		return
	var length: = float(rake.get("len", 1.5)) * hpx * clampf((_t * 1000.0) / 90.0, 0.0, 1.0)
	if length <= 0.5:
		return
	var w: = maxf(3.0, hpx / 10.0)
	draw_set_transform(p, ang, Vector2.ONE)
	draw_rect(Rect2( - length * 0.5, - w * 0.5 - 1.0, length, w + 2.0), Color(0.078, 0.078, 0.118, 0.55 * a))
	var blade: = PackedVector2Array([
		Vector2( - length * 0.5, 0.0), 
		Vector2( - length * 0.5 + length * 0.5, - w * 0.5), 
		Vector2( - length * 0.5 + length, 0.0), 
		Vector2( - length * 0.5 + length * 0.5, w * 0.5), 
	])
	draw_colored_polygon(blade, Color(1.0, 1.0, 1.0, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



func _glint(p: Vector2, hpx: float, ang: float, age: float) -> void :
	var from: = 40.0
	if age <= from or age >= from + float(rake.get("glint_ms", 260.0)):
		return
	var q: = clampf((age - from) / float(rake.get("glint_ms", 260.0)), 0.0, 1.0)
	var r: = float(rake.get("glint", 0.2)) * hpx * (1.0 - q)
	if r <= 0.5:
		return
	var c: = p + Vector2(cos(ang), sin(ang)) * (0.7 * hpx)
	var col: = Color(1.0, 0.965, 0.784)
	draw_set_transform(c, 0.4, Vector2.ONE)
	for i in 8:
		var a0: = TAU * float(i) / 8.0
		var a1: = TAU * float(i + 1) / 8.0
		var r0: = r if i % 2 == 0 else r * 0.35
		var r1: = r if (i + 1) % 2 == 0 else r * 0.35
		draw_colored_polygon(PackedVector2Array([
			Vector2.ZERO, 
			Vector2(cos(a0), sin(a0)) * r0, 
			Vector2(cos(a1), sin(a1)) * r1, 
		]), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



func _sheet(p: Vector2, hpx: float, ang: float, age: float) -> void :
	var frame: = int(age / 1000.0 * FPS)
	if frame < 0 or frame >= FRAMES:
		return
	var s: = float(rake.get("size", 1.5)) * hpx
	draw_set_transform(p, ang, Vector2.ONE)
	draw_texture_rect_region(TEX, Rect2( - s * 0.5, - s * 0.5, s, s), 
		Rect2(frame * FRAME, 0, FRAME, FRAME), Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
