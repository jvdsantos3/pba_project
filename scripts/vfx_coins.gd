extends Node3D






const LIFE: = 6.0
const FADE: = 1.0
const FLIGHT: = 0.55
const COINS: = 7

static var _tex: ImageTexture

var h: = 1.0
var _age: = 0.0
var _coins: Array = []


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


static func texture() -> ImageTexture:
	if _tex != null:
		return _tex
	var rim: = Color("8a5a10")
	var gold: = Color("ffd23a")
	var lit: = Color("fff3a0")
	var img: = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for y in 8:
		for x in 8:
			var dx: = float(x) - 3.5
			var dy: = float(y) - 3.5
			var r: = sqrt(dx * dx + dy * dy)
			if r <= 3.6:
				img.set_pixel(x, y, rim if r > 2.7 else gold)
	for p in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3)]:
		img.set_pixel(p.x, p.y, lit)
	_tex = ImageTexture.create_from_image(img)
	return _tex


func setup(at: Vector3, height: float) -> void :
	h = maxf(height, 0.1)
	global_position = Vector3(at.x, 0.0, at.z)
	var y0: = at.y
	for i in COINS:
		var ang: = (float(i) + _rnd(i)) * TAU / COINS
		var dist: = h * (0.45 + 0.7 * _rnd(i + 11.0))
		var sp: = Sprite3D.new()
		sp.texture = texture()
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = false
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.pixel_size = 0.14 * h / 8.0
		add_child(sp)
		sp.position = Vector3(0, y0 + h * 0.5, 0)
		_coins.append({"sp": sp, "from": Vector3(0, y0 + h * 0.5, 0), 
			"to": Vector3(cos(ang) * dist, y0 + 0.03, sin(ang) * dist * 0.8), 
			"delay": 0.04 * i, "apex": h * (0.5 + 0.5 * _rnd(i + 31.0)), "glint": _rnd(i + 51.0) * 6.0})


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if _age > LIFE + FADE:
		queue_free()
		return
	var fade: = 1.0 - clampf((_age - LIFE) / FADE, 0.0, 1.0)
	for c in _coins:
		var sp: Sprite3D = c.sp
		var q: = clampf((_age - float(c.delay)) / FLIGHT, 0.0, 1.0)
		if _age < float(c.delay):
			sp.visible = false
			continue
		sp.visible = true
		var pos: Vector3 = (c.from as Vector3).lerp(c.to, q)
		pos.y += sin(PI * q) * float(c.apex)
		sp.position = pos
		sp.modulate.a = fade
		if q < 1.0:
			sp.scale = Vector3(maxf(absf(cos(_age * 22.0 + float(c.glint))), 0.2), 1.0, 1.0)
		else:
			if sp.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
				sp.billboard = BaseMaterial3D.BILLBOARD_DISABLED
				sp.axis = Vector3.AXIS_Y
				sp.double_sided = true
			var gl: = 0.8 + 0.2 * sin(_age * 5.0 + float(c.glint))
			sp.scale = Vector3.ONE
			sp.modulate = Color(gl, gl, gl, fade)
