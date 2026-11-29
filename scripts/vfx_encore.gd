extends Control




const FLY: = 0.35
var user: Node3D
var target: Node3D
var _age: = 0.0
var _flash: = -1.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("encore_fx")


func flash() -> void :
	_flash = 0.0


func _process(delta: float) -> void :
	if not is_instance_valid(target):
		queue_free()
		return
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_age += d
	if _flash >= 0.0:
		_flash += d
		if _flash > 0.4:
			_flash = -1.0
	queue_redraw()


func _px(cam: Camera3D, body: Node3D, up: float) -> Vector2:
	return cam.unproject_position(body.sprite.global_position + Vector3.UP * body.look_height() * up)


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or target.sprite == null or cam.is_position_behind(target.global_position):
		return
	var feet: = _px(cam, target, 0.0)
	var h: = maxf(absf(_px(cam, target, 1.0).y - feet.y), 24.0)

	if is_instance_valid(user) and user.sprite != null:
		var a: = _px(cam, user, 0.6)
		var b: = _px(cam, target, 0.6)
		for i in 5:
			var k: = (_age - i * 0.05) / FLY
			if k < 0.0 or k > 1.0:
				continue
			var e: = 1.0 - pow(1.0 - k, 3.0)
			var p: = a.lerp(b, e) + Vector2(0, - sin(k * PI) * h * 0.6 + (i - 2) * h * 0.06)
			_hand(p, h * 0.17, 1.0 - k * 0.4)
	if _age < FLY * 0.8:
		return

	var on: = _flash >= 0.0
	var blink: = 1.0 if on else 0.6 + 0.4 * absf(sin(_age * 4.0))
	var font: = ThemeDB.fallback_font
	var fs: = int(maxf(14.0, h * 0.26))
	var text: = "♪ ENCORE ♪"
	var w: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var top: = _px(cam, target, 1.0) + Vector2(0, - h * 0.35)
	var box: = Rect2(top.x - w * 0.5 - fs * 0.4, top.y - fs * 1.2, w + fs * 0.8, fs * 1.5)
	if on:
		var g: = 1.0 + 0.25 * sin(_flash / 0.4 * PI)
		box = Rect2(box.get_center() - box.size * g * 0.5, box.size * g)
	draw_rect(box, Color(0.18, 0.54, 0.29, blink) if on else Color(0.11, 0.16, 0.12, 0.85 * blink), true)
	draw_rect(box, Color(1.0, 0.88, 0.48, blink), false, maxf(1.5, fs * 0.12))
	draw_string(font, Vector2(box.get_center().x - w * 0.5, box.end.y - fs * 0.4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 
		Color(1, 1, 1, blink) if on else Color(0.62, 0.94, 0.69, blink))


func _hand(c: Vector2, r: float, a: float) -> void :
	var pts: = PackedVector2Array()
	for i in 16:
		var an: = TAU * float(i) / 16.0
		pts.append(c + Vector2(cos(an) * r * 0.75, sin(an) * r).rotated(0.4))
	draw_colored_polygon(pts, Color(1.0, 0.94, 0.85, a))
	pts.append(pts[0])
	draw_polyline(pts, Color(0.35, 0.23, 0.13, a), maxf(1.0, r * 0.18), true)
