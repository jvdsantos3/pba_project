extends Node3D






const W: = 40
const H: = 72
const CELL: = 7.0
static var _tex: ImageTexture
static var _tex_eye: ImageTexture

var user: Node3D

var eye: = false

var _spr: Sprite3D
var _t: = 0.0
var _flash: = 0.0
var _total: = 1.5
var _ended: = false


static func texture() -> ImageTexture:
	if _tex != null:
		return _tex
	var img: = Image.create(W, H, false, Image.FORMAT_RGBA8)
	var rx: = float(W) * 0.5 - 1.0
	var ry: = float(H) * 0.5 - 1.0
	var apothem: = CELL * sqrt(3.0) / 2.0
	for y in H:
		for x in W:
			var nx: = (float(x) + 0.5 - float(W) * 0.5) / rx
			var ny: = (float(y) + 0.5 - float(H) * 0.5) / ry
			var d: = nx * nx + ny * ny
			if d > 1.0:
				continue
			var c: = Color(0.67, 0.9, 1.0, 0.18)

			var px: = float(x) + 0.5
			var py: = float(y) + 0.5
			var q: = (2.0 / 3.0 * px) / CELL
			var r: = (-1.0 / 3.0 * px + sqrt(3.0) / 3.0 * py) / CELL

			var s: = - q - r
			var rq: = roundf(q)
			var rr: = roundf(r)
			var rs: = roundf(s)
			var dq: = absf(rq - q)
			var dr: = absf(rr - r)
			var ds: = absf(rs - s)
			if dq > dr and dq > ds:
				rq = - rr - rs
			elif dr > ds:
				rr = - rq - rs
			var ccx: = CELL * 1.5 * rq
			var ccy: = CELL * sqrt(3.0) * (rr + rq / 2.0)
			var v: = Vector2(px - ccx, py - ccy)
			var m: = 0.0
			for a in [PI / 6.0, PI / 2.0, 5.0 * PI / 6.0]:
				m = maxf(m, absf(v.dot(Vector2(cos(a), sin(a)))))
			if apothem - m < 0.8:
				c = Color(0.88, 0.97, 1.0, 0.7)
			if d > 0.8:
				c = Color(0.93, 0.99, 1.0, 0.95)
			img.set_pixel(x, y, c)
	_tex = ImageTexture.create_from_image(img)
	return _tex



static func texture_eye() -> ImageTexture:
	if _tex_eye != null:
		return _tex_eye
	var img: Image = texture().get_image()
	var cx: = W / 2
	var cy: = H / 2
	for y in range(-6, 7):
		for x in range(-14, 15):
			var nx: = float(x) / 14.0
			var ny: = float(y) / 6.0
			var almond: = absf(ny) <= 1.0 - nx * nx
			if not almond:
				continue
			var edge: = absf(ny) > 0.78 - nx * nx * 0.8
			img.set_pixel(cx + x, cy + y, Color(0.35, 0.6, 0.85, 0.98) if edge else Color(0.97, 1.0, 1.0, 0.98))
	for y in range(-5, 6):
		for x in range(-5, 6):
			var d: = x * x + y * y
			if d <= 25:
				img.set_pixel(cx + x, cy + y, Color(0.1, 0.22, 0.5, 1.0))
			if d <= 9:
				img.set_pixel(cx + x, cy + y, Color(1.0, 0.82, 0.25, 1.0))
			if d <= 2:
				img.set_pixel(cx + x, cy + y, Color(0.05, 0.05, 0.12, 1.0))
	img.set_pixel(cx - 2, cy - 3, Color(1, 1, 1, 1))
	img.set_pixel(cx - 3, cy - 3, Color(1, 1, 1, 1))
	_tex_eye = ImageTexture.create_from_image(img)
	return _tex_eye


func _ready() -> void :
	add_to_group("protect_fx")
	_spr = Sprite3D.new()
	_spr.texture = texture_eye() if eye else texture()
	_spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_spr.shaded = false
	_spr.double_sided = true
	_spr.top_level = true
	_spr.modulate = Color(1, 1, 1, 0)
	add_child(_spr)
	_total = float(user.combat.protect_t)


func flash() -> void :
	_flash = 0.16


func _process(delta: float) -> void :
	if not is_instance_valid(user) or user.sprite == null or not user.alive():
		queue_free()
		return
	var b: = get_node_or_null("/root/Battle")
	var dt: float = delta * (b.fight_speed() if b != null else 1.0)
	_t += dt
	_flash = maxf(_flash - dt, 0.0)
	var left: float = user.combat.protect_t
	if left <= 0.0:
		_end()
		return
	var h: float = user.look_height()
	var fwd: Vector3 = user.facing
	var foe = user.opponent if "opponent" in user else null
	if is_instance_valid(foe):
		fwd = foe.global_position - user.global_position
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	_spr.pixel_size = 1.24 * h / float(H)
	_spr.global_position = user.sprite.global_position + fwd * 0.62 * h + Vector3.UP * 0.46 * h
	var a: = clampf(_t / 0.12, 0.0, 1.0)
	a *= 0.85 + 0.15 * sin(_t * 5.0)
	if left < 0.2:
		a *= 0.55 + 0.45 * float(int(left * 20.0) % 2)
	var k: = _flash / 0.16
	_spr.modulate = Color(1.0 + 0.8 * k, 1.0 + 0.6 * k, 1.0 + 0.4 * k, clampf(a + 0.4 * k, 0.0, 1.0))


func _end() -> void :
	if _ended:
		return
	_ended = true
	if is_instance_valid(user) and user.sprite != null:

		Vfx.evade_fx("flecks", _spr.global_position, user.look_height(), Color(1.0, 1.0, 0.94), 0.26)
	queue_free()
