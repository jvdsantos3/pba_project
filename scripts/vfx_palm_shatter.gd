extends Control


const TEX: = preload("res://assets/vfx/pmd/hammer_arm_fist.png")
const FRAME: = 32
const FRAMES: = 21
const FPS: = 24.0
const FIRST_FRAME: = 12
const LEAD_MS: = 40.0
const LIFE_MS: = 600.0
const SIZE_H: = 1.6
const CRACKS: = 7
const SHARDS: = 10
var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_palm_shatter")


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t * 1000.0 >= LIFE_MS:
		queue_free()


static func _rand(n: int) -> float:
	var v: = sin(float(n) * 127.1 + 311.7) * 43758.5453
	return v - floorf(v)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0:
		return
	var p: = cam.unproject_position(anchor)
	var h: = absf(cam.unproject_position(anchor - Vector3.UP * body_h * 0.5).y
		- cam.unproject_position(anchor + Vector3.UP * body_h * 0.5).y)
	var age: = _t * 1000.0
	var a: = 1.0 - clampf((age - 120.0) / 480.0, 0.0, 1.0)
	var side: = -1.0 if cam.unproject_position(anchor + dir).x < p.x else 1.0
	draw_set_transform(p, 0, Vector2(side, 1))
	var frame: = mini(FRAMES - 1, FIRST_FRAME + int((age + LEAD_MS) * FPS / 1000.0))
	draw_texture_rect_region(TEX, Rect2(-0.95 * h, -0.8 * h, SIZE_H * h, SIZE_H * h), 
		Rect2(frame * FRAME, 0, FRAME, FRAME), Color(1, 1, 1, a))
	var growth: = 1.0 - pow(1.0 - clampf(age / 180.0, 0.0, 1.0), 3.0)
	for i in CRACKS:
		var angle: = -1.4 + float(i) * 0.45
		var length: = h * (0.3 + 0.6 * _rand(i + 4)) * growth
		draw_line(Vector2.ZERO, Vector2(cos(angle), sin(angle)) * length, 
			Color(1, 1, 1, a), maxf(1.5, h / 30.0), true)
	if age >= 60.0:
		var q: = clampf((age - 60.0) / 500.0, 0.0, 1.0)
		var e: = 1.0 - pow(1.0 - q, 3.0)
		for i in SHARDS:
			var at: = Vector2((_rand(i + 1) - 0.5) * h * 0.9 * e, 
				(_rand(i + 5) - 0.5) * h * 0.9 * e + h * 0.8 * q * q)
			var col: = Color(210.0 / 255, 235.0 / 255, 1, a * 0.9) if i % 2 else Color(1, 1, 1, a * 0.9)
			draw_colored_polygon(PackedVector2Array([at, at + Vector2(0.1, 0.04) * h, 
				at + Vector2(0.03, 0.12) * h]), col)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
