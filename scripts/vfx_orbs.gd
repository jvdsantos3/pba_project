extends Node3D







const COUNT: = 6
const GHOSTS: = 3
const SCATTER: = 8
const SCATTER_S: = 0.52
const FLASH_FROM: = 0.26
const ORBIT_FROM: = 0.483
static var _tex: ImageTexture

var user: Node3D
var windup: = 0.0
var released: = false
var target_pt: = Vector3.ZERO
var flight: = 0.26
var missed: = false

var _age: = 0.0
var _rel_age: = 0.0
var _orbs: Array[Sprite3D] = []
var _ghosts: Array = []
var _scatter: Array[Sprite3D] = []
var _start: Array[Vector3] = []
var _flashed: = false


static func texture() -> ImageTexture:
	if _tex != null:
		return _tex
	var img: = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d: = Vector2(x - 7.5, y - 7.5).length()
			var c: = Color(0, 0, 0, 0)
			if d <= 7.2:
				c = Color("6a1010")
			if d <= 6.0:
				c = Color("d62828")
			if Vector2(x - 6.0, y - 6.0).length() <= 3.6:
				c = Color("ff6b5a")
			if Vector2(x - 4.8, y - 4.6).length() <= 1.7:
				c = Color("fff2e8")
			img.set_pixel(x, y, c)
	_tex = ImageTexture.create_from_image(img)
	return _tex


func _sprite() -> Sprite3D:
	var s: = Sprite3D.new()
	s.texture = texture()
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.top_level = true
	s.visible = false
	add_child(s)
	return s


func _ready() -> void :
	add_to_group("orbs_fx")
	for i in COUNT:
		_orbs.append(_sprite())
		var gs: Array = []
		for g in GHOSTS:
			gs.append(_sprite())
		_ghosts.append(gs)
		_start.append(Vector3.ZERO)
	for i in SCATTER:
		_scatter.append(_sprite())


func release(pt: Vector3, flight_s: float, miss: bool) -> void :
	for i in COUNT:
		_start[i] = _orbit_pos(i)
	target_pt = pt
	flight = maxf(flight_s, 0.05)
	missed = miss
	released = true
	_rel_age = _age
	if windup <= 0.0:
		_flashed = true


func _centre() -> Vector3:
	var h: float = user.look_height()
	return user.sprite.global_position + Vector3.UP * h * 0.5



func _orbit_pos(i: int) -> Vector3:
	var h: float = user.look_height()
	var q: = 1.0
	var spin: = _age - maxf(windup * ORBIT_FROM, 0.0)
	if windup > 0.0:
		q = clampf((_age - windup * ORBIT_FROM) / (windup * (1.0 - ORBIT_FROM)), 0.0, 1.0)
	else:
		spin = 0.6
	var e: = 1.0 - pow(1.0 - minf(1.0, q * 1.5), 3.0)
	var rad: float = h * (0.1 + 0.52 * e)
	var ang: = float(i) * PI / 3.0 + spin * 10.5 * (1.0 + q)
	return _centre() + Vector3(cos(ang), 0.0, sin(ang)) * rad * 1.1


func _orb_size(q: float) -> float:
	var h: float = user.look_height()
	return h * (0.045 + 0.04 * (1.0 - pow(1.0 - minf(1.0, q * 1.4), 3.0)))


func _place(s: Sprite3D, p: Vector3, radius: float, a: float) -> void :
	s.visible = a > 0.01
	s.global_position = p
	s.pixel_size = maxf(radius, 0.005) * 2.0 / 14.0
	s.modulate = Color(1, 1, 1, clampf(a, 0.0, 1.0))


func _process(delta: float) -> void :
	if not is_instance_valid(user) or user.sprite == null:
		_restore()
		queue_free()
		return
	var b: = get_node_or_null("/root/Battle")
	_age += delta * (b.fight_speed() if b != null else 1.0)
	if not released:
		if windup > 0.0 and _age > windup + 0.8:
			_restore()
			queue_free()
			return
		_flash()
		var q: = 1.0 if windup <= 0.0 else clampf((_age - windup * ORBIT_FROM) / (windup * (1.0 - ORBIT_FROM)), 0.0, 1.0)
		for i in COUNT:
			_place(_orbs[i], _orbit_pos(i), _orb_size(q), 1.0 if _age >= windup * ORBIT_FROM else 0.0)
		return
	_flash()
	var t: = _age - _rel_age
	var lf: = t / flight
	var size: float = user.look_height() * 0.085
	if lf < (1.0 if not missed else 1.5):
		for i in COUNT:
			_place(_orbs[i], _flight_pos(i, lf), size, 1.0 if lf < 1.0 or not missed else clampf(1.0 - (lf - 1.0) / 0.5, 0.0, 1.0))
			for g in GHOSTS:
				var gl: = lf - float(g + 1) * 0.07
				_place(_ghosts[i][g], _flight_pos(i, gl), size * (1.0 - 0.2 * float(g + 1)), (0.35 - 0.08 * float(g + 1)) if gl > 0.0 and lf < 1.0 else 0.0)
		return
	for i in COUNT:
		_orbs[i].visible = false
		for g in GHOSTS:
			_ghosts[i][g].visible = false
	if missed:
		queue_free()
		return
	var st: = t - flight
	if st > SCATTER_S:
		queue_free()
		return
	var cam: = get_viewport().get_camera_3d()
	var right: = cam.global_basis.x if cam != null else Vector3.RIGHT
	var up: = cam.global_basis.y if cam != null else Vector3.UP
	var sq: = st / SCATTER_S
	var d: float = user.look_height() * (0.1 + 0.72 * (1.0 - pow(1.0 - sq, 3.0)))
	for i in SCATTER:
		var a: = float(i) / float(SCATTER) * TAU
		_place(_scatter[i], target_pt + (right * cos(a) + up * sin(a) * 0.75) * d, size * (1.0 - sq * 0.55), 1.0 - sq)


func _flight_pos(i: int, lf: float) -> Vector3:
	var l: = maxf(lf, 0.0)
	var e: = pow(l, 1.6)
	var p: Vector3 = _start[i].lerp(target_pt, e)
	return p + Vector3.UP * ( - sin(minf(l, 1.0) * PI) * 0.08 * user.look_height())



func _flash() -> void :
	if windup <= 0.0 or released and _age > windup:
		_restore()
		return
	var f: = clampf((_age - windup * FLASH_FROM) / (windup * (ORBIT_FROM - FLASH_FROM)), 0.0, 1.0)
	if f <= 0.0 or f >= 1.0:
		if _flashed:
			_restore()
		return
	_flashed = true
	var base: Color = user.base_tint() if user.has_method("base_tint") else Color.WHITE
	user.sprite.modulate = base.lerp(Color(1.0, 1.0, 0.67), 0.85 * sin(f * PI))


func _restore() -> void :
	if _flashed and is_instance_valid(user) and user.sprite != null:
		user.sprite.modulate = user.base_tint() if user.has_method("base_tint") else Color.WHITE
	_flashed = false
