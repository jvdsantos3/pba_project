extends Control






const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const FADE: = 0.25

var user: Node3D
var windup: = 1.0
var _age: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_sun_gather")


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void :
	if not is_instance_valid(user) or not user.alive():
		queue_free()
		return
	var c = user.combat
	_age += delta * c.battle_speed()
	if c.prepare_t <= 0.0 and _age < windup * 0.8:
		queue_free()
		return
	if _age > windup + FADE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or user.sprite == null:
		return
	var feet3: Vector3 = user.sprite.global_position
	var fp: = cam.unproject_position(feet3)
	var hpx: = maxf(absf(cam.unproject_position(feet3 + Vector3.UP * user.look_height()).y - fp.y) * ART_BOOST, ART_MIN_PX)
	var sa: = 1.0 if _age < windup else 1.0 - clampf((_age - windup) / FADE, 0.0, 1.0)
	var g: = clampf(_age / windup, 0.0, 1.0)

	var top: = 0.0
	var hw_top: = hpx * 0.55
	var hw_bot: = hpx * 0.95
	draw_polygon(PackedVector2Array([Vector2(fp.x - hw_top, top), Vector2(fp.x + hw_top, top), 
		Vector2(fp.x + hw_bot, fp.y), Vector2(fp.x - hw_bot, fp.y)]), 
		PackedColorArray([Color(1.0, 0.957, 0.667, 0.55 * sa), Color(1.0, 0.957, 0.667, 0.55 * sa), 
			Color(1.0, 0.941, 0.588, 0.06 * sa), Color(1.0, 0.941, 0.588, 0.06 * sa)]))
	_ellipse(fp + Vector2(0, 2), hpx * 0.9, hpx * 0.21, Color(1.0, 0.933, 0.588, 0.28 * sa))
	for i in 18:
		var q: = fposmod(_age * 0.7 + float(i) / 18.0, 1.0)
		var x: = fp.x + (_rnd(i) - 0.5) * hpx * 1.3
		var y: = fp.y - q * hpx * 2.0
		var s: = maxf(2.0, hpx * 0.045)
		draw_circle(Vector2(x, y), s, Color(Color("fff6c0") if i % 3 else Color("ffe27a"), 0.85 * sa * (1.0 - q)))


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void :
	var pts: = PackedVector2Array()
	for i in 33:
		var a: = TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
