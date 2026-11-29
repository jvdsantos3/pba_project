extends Control

const LEAD_MS: = 30.0
const GROW_MS: = 110.0
const FADE_FROM_MS: = 120.0
const LIFE_MS: = 480.0
const CENTER_H: = Vector2(-0.2, 0.35)
const RADIUS_H: = 0.9
const START_ANGLE: = - PI * 0.9
const WIDTH_H: = 1.0 / 9.0
const MIN_WIDTH: = 4.0
const EDGE: = Color("#5a6a7a")
var anchor: = Vector3.ZERO
var body_h: = 1.0
var dir: = Vector3.ZERO
var _t: = 0.0

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_roundhouse")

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
	var a: = 1.0 - clampf((age - FADE_FROM_MS) / (LIFE_MS - FADE_FROM_MS), 0.0, 1.0)
	var side: = -1.0 if cam.unproject_position(anchor + dir).x < p.x else 1.0
	var end: = lerpf(START_ANGLE, 0.0, clampf((age + LEAD_MS) / GROW_MS, 0.0, 1.0))
	var pts: = PackedVector2Array()
	for i in 49:
		var angle: = lerpf(START_ANGLE, end, float(i) / 48.0)
		pts.append((CENTER_H + Vector2(cos(angle), sin(angle)) * RADIUS_H) * h)
	draw_set_transform(p, 0.0, Vector2(side, 1.0))
	var width: = maxf(MIN_WIDTH, h * WIDTH_H)
	_band(pts, Color(EDGE, a), width + maxf(2.0, width * 0.35))
	_band(pts, Color(1, 1, 1, a), width)
	draw_set_transform(Vector2.ZERO)

func _band(pts: PackedVector2Array, col: Color, width: float) -> void :
	draw_polyline(pts, col, width, true)
	draw_circle(pts[0], width * 0.5, col)
	draw_circle(pts[-1], width * 0.5, col)
