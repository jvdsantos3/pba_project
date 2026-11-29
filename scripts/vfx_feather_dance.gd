extends Control




const TEX: = "res://assets/vfx/pmd/feather.png"
const FRAME: = 32.0
const SPAWN: = 0.3
const FLY: = 0.6
const LINGER: = 0.7

var user: Node3D
var foes: Array = []
var count: = 30
var _t: = 0.0
var _tex: Texture2D


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tex = load(TEX)


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (float(b.fight_speed()) if b != null else 1.0)
	if _t > SPAWN + FLY + 0.2 + LINGER or foes.is_empty():
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user):
		return
	var uh: float = user.look_height()
	var from0: Vector3 = user.global_position + Vector3(0, uh * 0.7, 0)
	for i in count:
		var foe = foes[i % foes.size()]
		if not is_instance_valid(foe):
			continue
		var r1: = _rnd(i)
		var r2: = _rnd(i + 40.0)
		var r3: = _rnd(i + 80.0)
		var fh: float = foe.look_height()
		var start: = SPAWN * float(i) / count
		var dur: = FLY + r3 * 0.2
		var q: = (_t - start) / dur
		if q < 0.0:
			continue
		var from: = from0 + cam.global_basis.x * (r1 - 0.5) * uh * 0.5
		var to: Vector3 = foe.global_position + Vector3(0, fh * (0.3 + r2 * 0.5), 0) + cam.global_basis.x * (r1 - 0.5) * fh * 0.9
		var top: = Vector3((from.x + to.x) * 0.5, maxf(from.y, to.y) + uh * (0.8 + r2 * 0.5), (from.z + to.z) * 0.5)
		var at: Vector3
		var a: = 1.0
		if q < 1.0:
			var e: = 1.0 - pow(1.0 - q, 3.0)
			at = from * (1.0 - e) * (1.0 - e) + top * 2.0 * (1.0 - e) * e + to * e * e
			at += cam.global_basis.x * sin(_t * 5.0 + i) * fh * 0.08 * e
		else:
			at = to - Vector3(0, fh * 0.25 * (q - 1.0), 0) + cam.global_basis.x * sin(_t * 4.0 + i) * fh * 0.1
			a = clampf(1.0 - (q - 1.0) * dur / LINGER, 0.0, 1.0)
		if a <= 0.0 or cam.is_position_behind(at):
			continue
		var p: = cam.unproject_position(at)
		var px: = p.distance_to(cam.unproject_position(at + cam.global_basis.x * fh * 0.5))
		var frame: = int(_t * 14.0 + i) % 6
		draw_set_transform(p, sin(_t * 4.0 + i) * 0.8, Vector2.ONE)
		draw_texture_rect_region(_tex, Rect2( - px * 0.5, - px * 0.5, px, px), Rect2(frame * FRAME, 0, FRAME, FRAME), Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
