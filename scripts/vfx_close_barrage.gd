extends Control

const TEX: = preload("res://assets/vfx/pmd/close_combat.png")
const FRAMES: = 13
const FPS: = 24.0
const SIZE_H: = 1.7
var anchor: = Vector3.ZERO
var body_h: = 1.0
var _t: = 0.0

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_close_barrage")

func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t >= FRAMES / FPS:
		queue_free()

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var p: = cam.unproject_position(anchor)
	var h: = absf(cam.unproject_position(anchor - Vector3.UP * body_h * 0.5).y
		- cam.unproject_position(anchor + Vector3.UP * body_h * 0.5).y)
	var frame: = int(_t * FPS)
	if frame >= FRAMES:
		return
	draw_texture_rect_region(TEX, Rect2(p - Vector2.ONE * h * SIZE_H * 0.5, Vector2.ONE * h * SIZE_H), 
		Rect2(frame * 64, 0, 64, 64))
