extends Control









const TEX: = preload("res://assets/vfx/pmd/cross_chop.png")
const FRAME: = 48
const FRAMES: = 6
const FPS: = 24.0
const LIFE_MS: = 420.0
const SIZE_H: = 2.1
const FADE_FROM_MS: = 240.0
const FADE_MS: = 180.0

var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_cross_chop")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t * 1000.0 > LIFE_MS:
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var p: = cam.unproject_position(anchor)
	var hpx: = absf(cam.unproject_position(anchor - Vector3(0, body_h * 0.5, 0)).y
		- cam.unproject_position(anchor + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return
	var age: = _t * 1000.0
	_sheet(p, hpx, age)
	_glint(p, hpx, age)



func _sheet(p: Vector2, hpx: float, age: float) -> void :
	var a: = 1.0 - clampf((age - FADE_FROM_MS) / FADE_MS, 0.0, 1.0)
	if a <= 0.001:
		return
	var frame: = int((age + 10.0) / 1000.0 * FPS)
	if frame < 0 or frame >= FRAMES:
		return
	var s: = SIZE_H * hpx
	draw_texture_rect_region(TEX, Rect2(p.x - s * 0.5, p.y - s * 0.5, s, s), 
		Rect2(frame * FRAME, 0, FRAME, FRAME), Color(1, 1, 1, a))



func _glint(p: Vector2, hpx: float, age: float) -> void :
	if age <= 60.0 or age >= 300.0:
		return
	var r: = 0.22 * hpx * (1.0 - clampf((age - 60.0) / 240.0, 0.0, 1.0))
	if r <= 0.5:
		return
	var cam: = get_viewport().get_camera_3d()
	var side: = 1.0
	if dir.length_squared() > 0.0001 and cam.unproject_position(anchor + dir).x < p.x:
		side = -1.0
	var c: = p + Vector2(side * 0.05 * hpx, -0.05 * hpx)
	var col: = Color(1.0, 0.965, 0.784)
	draw_set_transform(c, 0.3, Vector2.ONE)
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
