extends Control







const DIG_TEX: = preload("res://assets/vfx/pmd/dig.png")
const ROCK_TEX: = preload("res://assets/vfx/pmd/rock_pieces.png")
const WILD_TEX: = preload("res://assets/vfx/pmd/wilddig.png")
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const SINK: = 0.4
const USER_SINK: = 0.3
const PIT_LIFE: = 1.6
const CLOSE: = 0.3
const FALL: = 0.6
const DARK: = Color("120c06")
const EARTH: = Color("3a2a18")
const RIM: = Color("7a5a36")
const LIGHT: = Color("a67a44")

var user: Node3D
var anchor: = Vector3.ZERO
var body_h: = 1.0
var windup: = 0.4
var cfg: = {}
var _age: = 0.0
var _hit: = -1.0
var _foes: Array = []
var _pit: Node3D = null
var _pit_sprites: Array = []
static var _pit_tex: ImageTexture


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("style_a_chasm")


func _exit_tree() -> void :
	if is_instance_valid(_pit):
		_pit.queue_free()
	if is_instance_valid(user) and "sink" in user:
		user.sink = 0.0
	for f in _foes:
		if is_instance_valid(f) and "sink" in f:
			f.sink = 0.0


func strike(foes: Array) -> void :
	if _hit < 0.0:
		_hit = 0.0
		_foes = foes.duplicate()
		_make_pit()


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


static func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), 3.0)



static func pit_open(hit: float) -> float:
	if hit < 0.0:
		return 0.0
	return _ease(hit / 0.18) * (1.0 - _ease((hit - PIT_LIFE) / CLOSE))


func _process(delta: float) -> void :
	var b: = get_node_or_null("/root/Battle")
	var d: float = delta * (b.fight_speed() if b != null else 1.0)
	_age += d
	if _hit >= 0.0:
		_hit += d
	if is_instance_valid(user) and "sink" in user:
		var down: = _ease(_age / maxf(windup * SINK, 0.01))
		var up: = _ease((_hit - 0.15) / 0.25) if _hit >= 0.0 else 0.0
		user.sink = USER_SINK * down * (1.0 - up)
	for f in _foes:

		if is_instance_valid(f) and "sink" in f and not f.alive():
			f.sink = 1.3 * _ease((_hit - 0.09) / FALL) if _hit < PIT_LIFE else 0.0
	_sync_pit()
	if _hit > PIT_LIFE + CLOSE + 0.6 or (_hit < 0.0 and (_age > windup + 1.5 or not is_instance_valid(user))):
		queue_free()
		return
	queue_redraw()


func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(anchor):
		return
	var feet: = cam.unproject_position(anchor)
	var hpx: = maxf(absf(cam.unproject_position(anchor + Vector3.UP * body_h).y - feet.y) * ART_BOOST, ART_MIN_PX)
	var u: = maxf(2.0, roundf(hpx / 32.0))
	var from: = feet
	if is_instance_valid(user):
		from = cam.unproject_position(user.global_position)

	var q: = _age
	if q < 0.5:
		_sheet(DIG_TEX, 56.0, mini(8, int(q * 20.0)), from + Vector2(0, 6), hpx * 0.9, 0.9)
	_rocks(from, hpx, q, 6, 1.0, 0.55, 3)
	_puffs(from, hpx, u, q, 0.6, 7)

	var race: = 1.0 if _hit >= 0.0 else clampf((_age - windup * SINK) / maxf(windup * (1.0 - SINK), 0.01), 0.0, 1.0)
	var fade: = 1.0 - clampf((_hit - PIT_LIFE) / (CLOSE + 0.5), 0.0, 1.0) if _hit >= 0.0 else 1.0
	if race > 0.0 and fade > 0.0:
		var head: = _crack(from + Vector2(0, 2), feet + Vector2(0, 2), u, race, 2.0 if _hit >= 0.0 else 1.0, fade)
		if _hit < 0.0:
			_sheet(WILD_TEX, 27.0, int(_age * 12.0) % 4, head, hpx * 0.32, 1.0)
			_puffs(head, hpx * 0.5, u, fposmod(_age * 4.0, 1.0) * 0.4, 0.4, 4)
	if _hit < 0.0:
		return

	var c: = feet + Vector2(0, 3)
	if _hit < 0.5:
		_sheet(DIG_TEX, 56.0, mini(8, int(_hit * 18.0)), c + Vector2(0, 6), hpx * 1.4, 0.9)
	_rocks(c, hpx, _hit, 12, 2.5, 0.8, 9)
	_puffs(c, hpx * 1.4, u, _hit, 0.9, 10)


func _sheet(tex: Texture2D, frame_px: float, frame: int, centre: Vector2, size: float, a: float) -> void :
	if size <= 0.0:
		return
	draw_texture_rect_region(tex, Rect2((centre - Vector2(size * 0.5, size * 0.85)).round(), Vector2.ONE * roundf(size)), 
		Rect2(float(frame) * frame_px, 0.0, frame_px, frame_px), Color(1, 1, 1, a))



func _rocks(p: Vector2, hpx: float, t: float, n: int, up: float, life: float, salt: int) -> void :
	if t < 0.0 or t >= life:
		return
	for i in n:
		var ang: = _rnd(i * 3 + salt) * TAU
		var sp: = 0.7 + _rnd(i * 3 + salt + 1) * 0.9
		var v: = up * (0.6 + 0.4 * _rnd(i * 3 + salt + 2))
		var hy: = maxf(0.0, v * t - 4.9 * t * t) * 1.3
		var c: = p + Vector2(cos(ang) * sp * t * 1.1 * hpx, sin(ang) * sp * t * 0.35 * hpx - hy * hpx)
		_sheet(ROCK_TEX, 16.0, (int(t * 20.0) + i * 7) % 15, c, hpx * 0.3, 1.0 - t / life)



func _puffs(p: Vector2, hpx: float, u: float, t: float, life: float, n: int) -> void :
	if t < 0.0 or t >= life:
		return
	var e: = t / life
	for i in n:
		var ang: = _rnd(i + 70.0) * TAU
		var rr: = (0.3 + 0.7 * _rnd(i + 20.0)) * _ease(e / 0.6)
		var at: = p + Vector2(cos(ang) * rr * hpx * 0.6, sin(ang) * rr * hpx * 0.2 - hpx * 0.08 - e * hpx * 0.2)
		var s: = roundf(u * (2.0 + 3.0 * e) / u) * u
		draw_rect(Rect2((at - Vector2(s, s) * 0.5).round(), Vector2(s, s)), Color(LIGHT, 0.75 * (1.0 - e)))



func _crack(from: Vector2, to: Vector2, u: float, race: float, width: float, a: float) -> Vector2:
	var n: = 16
	var pts: Array = []
	for i in n + 1:
		var f: = float(i) / n
		pts.append(from.lerp(to, f) + Vector2(0, (_rnd(i * 7.0 + 3.0) - 0.5) * u * 7.0 * sin(PI * f)))
	var head: Vector2 = pts[0]
	var total: = race * n
	var cells: Array = []
	for i in n:
		if float(i) >= total:
			break
		var a0: Vector2 = pts[i]
		var a1: Vector2 = pts[i + 1]
		var seg: = minf(1.0, total - float(i))
		var steps: = maxi(1, int(a0.distance_to(a1) / u))
		for s in int(steps * seg) + 1:
			head = a0.lerp(a1, float(s) / steps).round()
			cells.append(head)

	var core: = Vector2(u, u) * width
	for c in cells:
		draw_rect(Rect2(c - core * 0.5 - Vector2(u, u), core + Vector2(u, u) * 2.0), Color(RIM, a))
	for c in cells:
		draw_rect(Rect2(c - core * 0.5, core), Color(DARK, a))
	return head




static func _pit_texture() -> ImageTexture:
	if _pit_tex != null:
		return _pit_tex
	var n: = 48
	var img: = Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var dx: = (float(x) + 0.5 - n * 0.5) / (n * 0.5)
			var dy: = (float(y) + 0.5 - n * 0.5) / (n * 0.5)
			var r: = sqrt(dx * dx + dy * dy) + (_rnd(float(x) * 13.0 + float(y) * 7.0) - 0.5) * 0.07
			if r <= 0.8:
				img.set_pixel(x, y, DARK)
			elif r <= 0.9:
				img.set_pixel(x, y, EARTH)
			elif r <= 1.0:
				img.set_pixel(x, y, RIM)
	_pit_tex = ImageTexture.create_from_image(img)
	return _pit_tex


func _make_pit() -> void :
	var vfx: = get_node_or_null("/root/Vfx")
	var r: Node = vfx.root() if vfx != null else get_tree().current_scene
	if r == null:
		return
	_pit = Node3D.new()
	r.add_child(_pit)
	_pit.global_position = Vector3(anchor.x, anchor.y + 0.03, anchor.z)
	var R: = maxf(body_h * 0.85, 0.3)
	var sp: = Sprite3D.new()
	sp.texture = _pit_texture()
	sp.axis = Vector3.AXIS_Y
	sp.double_sided = true
	sp.shaded = false
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.pixel_size = 2.0 * R / 48.0
	_pit.add_child(sp)
	for i in 9:
		var ang: = (float(i) + _rnd(i)) * TAU / 9.0
		var cl: = Sprite3D.new()
		cl.texture = WILD_TEX
		cl.hframes = 4
		cl.frame = i % 4
		cl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		cl.shaded = false
		cl.transparent = true
		cl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		var sz: = body_h * (0.26 + 0.1 * _rnd(i + 9.0))
		cl.pixel_size = sz / 27.0
		_pit.add_child(cl)
		cl.position = Vector3(cos(ang), 0.0, sin(ang)) * R * 1.02 + Vector3(0, sz * 0.4, 0)
		_pit_sprites.append(cl)
	_pit.scale = Vector3(0.001, 1.0, 0.001)


func _sync_pit() -> void :
	if not is_instance_valid(_pit):
		return
	var o: = maxf(pit_open(_hit), 0.001)
	_pit.scale = Vector3(o, 1.0, o)
	for cl in _pit_sprites:
		(cl as Sprite3D).scale = Vector3(1.0 / o, 1.0, 1.0 / o)
		(cl as Sprite3D).visible = o > 0.3
