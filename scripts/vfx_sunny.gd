extends Node3D





const RAYS: = 4
const W: = 28
const H: = 112
const HEIGHT_M: = 7.0
const HOLD_UNTIL: = 3.0
const FADE_S: = 1.2
static var _tex: ImageTexture
static var _moon_tex: ImageTexture

var user: Node3D
var moonlight: = false

var solo: = false
var local: = false

var _rays: Array[Sprite3D] = []
var _flash: ColorRect
var _t: = 0.0


static func texture(moon: = false) -> ImageTexture:
	var cached: = _moon_tex if moon else _tex
	if cached != null:
		return cached
	var img: = Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		var q: = float(y) / float(H - 1)
		var half: = lerpf(3.0, 11.0, q)
		var cx: = lerpf(8.0, 17.0, q)
		for x in W:
			var d: = absf(float(x) + 0.5 - cx)
			if d > half:
				continue
			var edge: = clampf((half - d) / 2.5, 0.0, 1.0)
			var a: = lerpf(0.85, 0.28, q) * edge
			img.set_pixel(x, y, Color(0.78, 0.88, 1.0, a) if moon else Color(1.0, 0.92, 0.66, a))
	var result: = ImageTexture.create_from_image(img)
	if moon:
		_moon_tex = result
	else:
		_tex = result
	return result


func _ready() -> void :
	local = moonlight or solo
	add_to_group("moonlight_fx" if moonlight else "solo_sun_fx" if solo else "sunny_fx")
	var centre: = user.global_position
	var rect: Rect2 = Battle.arena_rect
	if not local and rect.size.x > 0.0:
		centre = Vector3(rect.get_center().x, user.global_position.y, rect.get_center().y)
	var cam: = get_viewport().get_camera_3d()
	var right: = cam.global_basis.x if cam != null else Vector3.RIGHT
	right.y = 0.0
	right = right.normalized()
	var spread: = maxf(rect.size.x, 8.0) * 0.3 if rect.size.x > 0.0 else 3.0
	for i in (1 if local else RAYS):
		var s: = Sprite3D.new()
		s.texture = texture(moonlight)
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		s.shaded = false
		s.double_sided = true
		s.top_level = true
		s.pixel_size = HEIGHT_M / float(H)
		s.modulate = Color(1, 1, 1, 0)
		add_child(s)
		var off: = 0.0 if local else (float(i) - 1.5) / 1.5
		s.global_position = centre + right * off * spread + Vector3.UP * HEIGHT_M * 0.5
		_rays.append(s)
	var layer: = CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.96, 0.8, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_flash)


func _process(delta: float) -> void :
	if not is_instance_valid(user) or (local and not user.alive()):
		queue_free()
		return
	var b: = get_node_or_null("/root/Battle")
	_t += delta * (b.fight_speed() if b != null else 1.0)
	var fl: = maxf(0.0, 1.0 - absf(_t - 0.16) / 0.18)
	_flash.color.a = 0.0 if local else 0.6 * fl
	for i in (1 if local else RAYS):
		var q: = clampf((_t - 0.1 - float(i) * 0.15) / 0.6, 0.0, 1.0)
		var fade: = 1.0 - clampf((_t - (1.0 if local else HOLD_UNTIL)) / (0.5 if local else FADE_S), 0.0, 1.0)
		if local:
			_rays[i].global_position = user.global_position + Vector3.UP * HEIGHT_M * 0.5
		var sway: = 0.9 + 0.1 * sin(_t * 2.0 + float(i))
		_rays[i].modulate = Color(1, 1, 1, 0.55 * q * fade * sway)
	if _t > (1.5 if local else HOLD_UNTIL + FADE_S):
		queue_free()
