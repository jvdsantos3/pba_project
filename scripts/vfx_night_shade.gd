extends Control





const FADE_OUT: = 0.55
const NIGHT: = Color("07041a")
const RIM: = Color("5a6aff")
const RIM2: = Color("8a3ad0")
const STREAK: = Color("6a4ab0")
const BONE: = Color("f4f0ff")

var user: Node3D
var target: Node3D
var delay: = 0.6
var hold: = 0.5
var _t: = 0.0
var _was_visible: = true


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("style_a_night_shade")
	if is_instance_valid(user) and user.get("sprite") != null:
		_was_visible = user.sprite.visible


func _exit_tree() -> void :
	if is_instance_valid(user) and user.get("sprite") != null:
		user.sprite.visible = _was_visible


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	if _t > delay + hold + FADE_OUT or not is_instance_valid(user) or not is_instance_valid(target):
		queue_free()
		return
	if user.get("sprite") != null:
		user.sprite.visible = _was_visible and _sil() < 0.999
	queue_redraw()



func _sil() -> float:
	var up: = clampf(_t / 0.45, 0.0, 1.0)
	var down: = 1.0 - clampf((_t - delay - hold) / FADE_OUT, 0.0, 1.0)
	return up * down



func _night() -> float:
	var up: = clampf(_t / delay, 0.0, 1.0)
	var down: = 1.0 - clampf((_t - delay - hold) / FADE_OUT, 0.0, 1.0)
	return up * up * down


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(user) or not is_instance_valid(target):
		return
	var size: = get_viewport_rect().size
	var n: = _night()
	draw_rect(Rect2(Vector2.ZERO, size), Color(NIGHT, 0.78 * n))
	_streaks(size, n)

	var since: = _t - delay
	if since >= 0.0 and since < 0.22:
		_sprite_copy(cam, target, Color(BONE, 0.85 * (1.0 - since / 0.22)), Vector2.ZERO)

	var sil: = _sil()
	if sil > 0.0 and user.get("sprite") != null:
		var px: = maxf(2.0, roundf(_texel(cam, user) * 1.4))
		for off in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_sprite_copy(cam, user, Color(RIM, 0.55 * sil), off * px * 1.6)
		for off2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			_sprite_copy(cam, user, Color(RIM2, 0.85 * sil), off2 * px)
		_sprite_copy(cam, user, Color(0.02, 0.01, 0.06, sil), Vector2.ZERO)
		_face(cam, clampf((_t - 0.3) / 0.25, 0.0, 1.0), clampf(1.0 - (_t - delay - hold) / FADE_OUT, 0.0, 1.0), since)



func _texel(cam: Camera3D, body: Node3D) -> float:
	var feet: = cam.unproject_position(body.sprite.global_position)
	var ppm: = absf(cam.unproject_position(body.sprite.global_position + Vector3.UP).y - feet.y)
	return float(body.sprite.pixel_size) * ppm


func _sprite_copy(cam: Camera3D, body: Node3D, col: Color, shift: Vector2) -> void :
	var spr: Sprite3D = body.sprite
	if spr == null or spr.texture == null or cam.is_position_behind(spr.global_position):
		return
	var grid: = Vector2(spr.hframes, spr.vframes)
	var fs: = Vector2(spr.texture.get_width(), spr.texture.get_height()) / grid
	var k: = _texel(cam, body)
	var o: = cam.unproject_position(spr.global_position) + shift
	draw_set_transform(o, 0.0, Vector2((-1.0 if spr.flip_h else 1.0) * spr.scale.x, spr.scale.y))
	draw_texture_rect_region(spr.texture, Rect2(Vector2(( - fs.x * 0.5 + spr.offset.x) * k, - (fs.y * 0.5 + spr.offset.y) * k), fs * k), 
		Rect2(Vector2(spr.frame_coords.x * fs.x, spr.frame_coords.y * fs.y), fs), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



func _streaks(size: Vector2, n: float) -> void :
	if n <= 0.02:
		return
	for i in 46:
		var r: = fposmod(sin(float(i) * 127.1 + 311.7) * 43758.5453, 1.0)
		var r2: = fposmod(sin(float(i) * 269.5 + 183.3) * 43758.5453, 1.0)
		var x: = fposmod(r * (size.x + size.y) + _t * (40.0 + 80.0 * r2), size.x + size.y) - size.y * 0.5
		var len: = size.y * (0.35 + 0.6 * r2)
		var a: = (0.1 + 0.28 * r2) * n
		var w: = 1.0 + 3.0 * r2 * r2
		draw_line(Vector2(x, 0), Vector2(x - len * 0.55, len), Color(STREAK, a), w)
	for i in 24:
		var r3: = fposmod(sin(float(i) * 91.7 + 17.3) * 43758.5453, 1.0)
		var r4: = fposmod(sin(float(i) * 51.9 + 71.1) * 43758.5453, 1.0)
		var p: = Vector2(fposmod(r3 * size.x + _t * 60.0, size.x), fposmod(r4 * size.y + _t * 90.0, size.y))
		draw_rect(Rect2(p.round(), Vector2(3, 3)), Color(RIM2, 0.4 * n))



func _face(cam: Camera3D, appear: float, fade: float, since: float) -> void :

	if appear <= 0.0 or fade <= 0.0:
		return
	var alpha: = appear * fade
	var base: Vector3 = user.sprite.global_position
	var feet: = cam.unproject_position(base)
	var hpx: = maxf(absf(cam.unproject_position(base + Vector3.UP * user.look_height()).y - feet.y), 36.0)
	var flare: = 1.0 + (0.35 * sin(clampf(since / 0.25, 0.0, 1.0) * PI) if since >= 0.0 else 0.0)
	var c: = feet + Vector2(0, - hpx * 0.58)
	var s: = hpx * 0.3 * flare * appear
	for side in [-1.0, 1.0]:
		var ec: = c + Vector2(side * s * 0.62, - s * 0.18)
		var eye: = PackedVector2Array([ec + Vector2( - side * s * 0.34, s * 0.12), ec + Vector2(side * s * 0.34, - s * 0.16), ec + Vector2(side * s * 0.3, s * 0.1), ec + Vector2( - side * s * 0.18, s * 0.2)])
		draw_colored_polygon(eye, Color(BONE, 0.95 * alpha))
		draw_polyline(eye + PackedVector2Array([eye[0]]), Color(RIM, 0.6 * alpha), maxf(s * 0.07, 2.0), true)
	var pts: = PackedVector2Array()
	for i in 17:
		var q: = float(i) / 16.0
		pts.append(c + Vector2((q - 0.5) * s * 2.0, s * 0.42 + sin(q * PI) * s * 0.34))
	draw_polyline(pts, Color(BONE, 0.95 * alpha), maxf(s * 0.09, 2.0), true)
	for i in range(1, 16, 2):
		var p0: Vector2 = pts[i]
		draw_colored_polygon(PackedVector2Array([p0 + Vector2( - s * 0.07, 0), p0 + Vector2(s * 0.07, 0), p0 + Vector2(0, s * 0.14)]), Color(BONE, 0.9 * alpha))
