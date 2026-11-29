extends Control







const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const TRAVEL: = 0.6

var anchor: = Vector3.ZERO
var body_h: = 1.0
var reach: = 4.0
var _age: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_quake")


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _age > TRAVEL + 1.0:
		queue_free()
		return
	queue_redraw()


func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(anchor):
		return
	var c: = cam.unproject_position(anchor)
	var hpx: = maxf(absf(cam.unproject_position(anchor + Vector3.UP * body_h).y - c.y) * ART_BOOST, ART_MIN_PX)

	for k in 26:
		var a: = float(k) / 26.0 * TAU + _rnd(k + 1.0) * 0.4
		var born: = _rnd(k + 5.0) * TRAVEL
		var q: = (_age - born) / 0.9
		if q < 0.0 or q > 1.0:
			continue
		var rr: = reach * _ease(born / TRAVEL) + q * 0.5
		var p: = cam.unproject_position(anchor + Vector3(cos(a), 0.0, sin(a)) * rr)
		draw_circle(p + Vector2(0.0, - q * hpx * 0.3), hpx * (0.07 + 0.12 * q), Color(0.745, 0.675, 0.549, 0.5 * (1.0 - q)))
