extends Control



const LINK: = preload("res://assets/vfx/chain_link.png")
const LINKS: = 11
const FLASH: = 0.6

var user: Node3D
var target: Node3D
var body_h: = 1.0
var _t: = 0.0
var _flash: = -1.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_chain")


func trigger() -> void :
	_flash = 0.0


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_t += d
	if _flash >= 0.0:
		_flash += d
		if _flash > FLASH:
			queue_free()
			return
	elif not is_instance_valid(user) or not is_instance_valid(target) or not user.combat.destiny_bond or not user.alive():
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or not is_instance_valid(target):
		return
	var a: = cam.unproject_position(user.global_position + Vector3.UP * body_h * 0.55)
	var c: = cam.unproject_position(target.global_position + Vector3.UP * target.look_height() * 0.5)
	var hpx: = maxf(absf(cam.unproject_position(user.global_position + Vector3.UP * body_h).y - cam.unproject_position(user.global_position).y), 8.0)
	var sz: = maxf(2.0, roundf(hpx / 16.0)) * 12.0 / 12.0
	var sag: = hpx * 0.28
	var fl: = 0.0 if _flash < 0.0 else 1.0 - _flash / FLASH
	var pulse: = 0.0 if _flash >= 0.0 else 0.5 + 0.5 * sin(_t * 2.2)
	for i in LINKS:
		var u: = (float(i) + 0.5) / float(LINKS)
		var p: = a.lerp(c, u) + Vector2(0, sin(u * PI) * sag)
		var tang: = (a.lerp(c, u + 0.02) + Vector2(0, sin((u + 0.02) * PI) * sag)) - p
		var flat: = absf(tang.angle()) < 0.9 or absf(tang.angle()) > 2.24
		var col: = Color(1, 1, 1, 1).lerp(Color(1.0 + pulse * 0.15, 0.9 + pulse * 0.1, 1.0), 1.0 - fl)
		if i % 2 == 1:
			draw_texture_rect_region(LINK, Rect2(p.round() - Vector2(sz, sz) * 0.5 * 1.0, Vector2(sz, sz) * (1.0 if flat else 1.0)), Rect2(12, 0, 12, 12), col)
		else:
			draw_texture_rect_region(LINK, Rect2(p.round() - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), Rect2(0, 0, 12, 12), col)
		if fl > 0.0:
			draw_rect(Rect2(p.round() - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), Color(1, 1, 1, fl * 0.8))
