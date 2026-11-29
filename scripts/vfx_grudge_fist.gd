extends Control

const TEX: = preload("res://assets/vfx/pmd/close_combat.png")
const FRAME: = 64
const FRAMES: = 5
const FPS: = 24.0
const SIZE_H: = 1.9
const LEAD_MS: = 50.0
const LIFE_MS: = 500.0
var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var _t: = 0.0

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_grudge_fist")

func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t * 1000.0 >= LIFE_MS:
		queue_free()

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var p: = cam.unproject_position(anchor)
	var h: = absf(cam.unproject_position(anchor - Vector3.UP * body_h * 0.5).y
		- cam.unproject_position(anchor + Vector3.UP * body_h * 0.5).y)
	var age: = _t * 1000.0
	var a: = 1.0 - clampf((age - 200.0) / 300.0, 0.0, 1.0)
	var side: = -1.0 if cam.unproject_position(anchor + dir).x < p.x else 1.0
	var frame: = mini(FRAMES - 1, int((age + LEAD_MS) * FPS / 1000.0))
	draw_set_transform(p, 0, Vector2(side, 1))
	draw_texture_rect_region(TEX, Rect2(-0.95 * h, -0.95 * h, SIZE_H * h, SIZE_H * h), 
		Rect2(frame * FRAME, 0, FRAME, FRAME), Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var col: = Color("#ff4a3a")
	col.a = a
	draw_string(ThemeDB.fallback_font, p + Vector2(side * 0.25 * h, -0.5 * h), 
		"!", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, int(round(h * 0.4))), col)
