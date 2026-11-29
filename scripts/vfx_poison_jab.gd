extends Control










const TEX: = preload("res://assets/vfx/pmd/poison_jab.png")
const FRAME: = 72
const FRAMES: = 26
const FPS: = 24.0
const SIZE_H: = 1.7

var anchor: = Vector3.ZERO
var body_h: = 1.0
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("style_a_poison_jab")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t >= float(FRAMES) / FPS:
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var f: = int(_t * FPS)
	if f < 0 or f >= FRAMES:
		return
	var hpx: = absf(cam.unproject_position(anchor - Vector3(0, body_h * 0.5, 0)).y
		- cam.unproject_position(anchor + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return
	var p: = cam.unproject_position(anchor)
	var s: = size_px(hpx)
	draw_texture_rect_region(TEX, Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), 
		Rect2(f * FRAME, 0, FRAME, FRAME), Color(1, 1, 1, 1))




static func size_px(hpx: float) -> float:
	return SIZE_H * hpx
