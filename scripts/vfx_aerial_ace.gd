extends Control






const TEX: = preload("res://assets/vfx/pmd/air_slash_slash.png")
const FRAME: = 48
const FRAMES: = 8
const FPS: = 26.0

var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var cp: Dictionary = {}
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("style_a_aerial_ace")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void :
	_t += delta
	queue_redraw()
	if _t * 1000.0 > float(cp.get("ms", 620.0)) + 60.0:
		queue_free()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or body_h <= 0.0 or cp.is_empty():
		return
	var p: = cam.unproject_position(anchor)
	var hpx: = absf(cam.unproject_position(anchor - Vector3(0, body_h * 0.5, 0)).y
		- cam.unproject_position(anchor + Vector3(0, body_h * 0.5, 0)).y)
	if hpx <= 0.0:
		return
	var age: = _t * 1000.0

	var side: = 1.0
	if dir.length_squared() > 0.0001 and cam.unproject_position(anchor + dir).x < p.x:
		side = -1.0
	var fade_from: = float(cp.get("fade_from_ms", 300.0))
	var a: = 1.0 - clampf((age - fade_from) / maxf(float(cp.get("fade_ms", 320.0)), 1.0), 0.0, 1.0)
	var rot: = float(cp.get("rot", 0.7))
	var tint: = Color(String(cp.get("col", "#ffffff")))
	_crescent(p, int(age / 1000.0 * FPS), float(cp.get("size_a", 2.4)) * hpx, - rot * side, a, tint)
	_crescent(p, int(maxf(age - float(cp.get("delay_b_ms", 50.0)), 0.0) / 1000.0 * FPS), 
		float(cp.get("size_b", 2.2)) * hpx, rot * side, a, tint)

	if age >= float(cp.get("line_from_ms", 300.0)):
		var la: = 1.0 - clampf((age - float(cp.get("line_from_ms", 300.0)))
			/ maxf(float(cp.get("line_ms", 320.0)), 1.0), 0.0, 1.0)
		var wid: = maxf(1.5, hpx / 30.0)
		var col: = Color(tint, la)
		draw_line(p + Vector2(-0.55 * hpx, -0.5 * hpx), p + Vector2(0.7 * hpx, 0.5 * hpx), col, wid, true)
		draw_line(p + Vector2(-0.55 * hpx, 0.5 * hpx), p + Vector2(0.7 * hpx, -0.5 * hpx), col, wid, true)


func _crescent(p: Vector2, frame: int, size: float, rot: float, a: float, tint: = Color.WHITE) -> void :
	if frame < 0 or frame >= FRAMES or a <= 0.0:
		return
	draw_set_transform(p, rot, Vector2.ONE)
	draw_texture_rect_region(TEX, Rect2( - size * 0.5, - size * 0.5, size, size), 
		Rect2(frame * FRAME, 0, FRAME, FRAME), Color(tint, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
