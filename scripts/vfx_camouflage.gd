extends Control




const LIFE: = 1.3

var user: Node3D
var col: = Color.WHITE
var _t: = 0.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("style_a_camouflage")


func _exit_tree() -> void :
	if is_instance_valid(user) and user.get("sprite") != null:
		user.sprite.modulate = Color.WHITE


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > LIFE or not is_instance_valid(user):
		queue_free()
		return
	if user.get("sprite") != null:
		var k: = _pulse()
		user.sprite.modulate = Color.WHITE.lerp(col.lightened(0.15), 0.55 * k)
	queue_redraw()



func _pulse() -> float:
	var fade: = 1.0 - clampf((_t - 0.8) / (LIFE - 0.8), 0.0, 1.0)
	return (0.5 - 0.5 * cos(clampf(_t / 0.9, 0.0, 1.0) * TAU * 1.0)) * fade


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or user.get("sprite") == null:
		return
	var spr: Sprite3D = user.sprite
	if spr.texture == null or cam.is_position_behind(spr.global_position):
		return
	var feet: = cam.unproject_position(spr.global_position)
	var ppm: = absf(cam.unproject_position(spr.global_position + Vector3.UP).y - feet.y)
	var k: = float(spr.pixel_size) * ppm
	var hpx: = maxf(absf(cam.unproject_position(spr.global_position + Vector3.UP * user.look_height()).y - feet.y), 36.0)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var p: = _pulse()

	var grid: = Vector2(spr.hframes, spr.vframes)
	var fs: = Vector2(spr.texture.get_width(), spr.texture.get_height()) / grid
	for off in [Vector2( - u, 0), Vector2(u, 0), Vector2(0, - u), Vector2(0, u)]:
		draw_set_transform(feet + off, 0.0, Vector2((-1.0 if spr.flip_h else 1.0) * spr.scale.x, spr.scale.y))
		draw_texture_rect_region(spr.texture, Rect2(Vector2(( - fs.x * 0.5 + spr.offset.x) * k, - (fs.y * 0.5 + spr.offset.y) * k), fs * k), 
			Rect2(Vector2(spr.frame_coords.x * fs.x, spr.frame_coords.y * fs.y), fs), Color(col, 0.7 * p))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var c: = feet + Vector2(0, - hpx * 0.5)
	for i in 22:
		var born: = float(i) * 0.03
		var q: = clampf((_t - born) / 0.7, 0.0, 1.0)
		if q <= 0.0 or q >= 1.0:
			continue
		var an: = float(i) / 22.0 * TAU + 0.3
		var r: = hpx * (1.0 - q) * 0.9
		var at: = c + Vector2(cos(an), sin(an) * 0.8) * r
		draw_rect(Rect2(at.round() - Vector2(u, u) * 0.5, Vector2(u, u)), Color(col.lightened(0.2 if i % 2 == 0 else 0.0), sin(q * PI)))
