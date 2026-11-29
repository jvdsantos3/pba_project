extends Node3D






const UiDraw: = preload("res://scripts/ui/ui_draw.gd")
const SQUISH_S: = 0.2
const DROPS_PER: = 3
static var _tex: ImageTexture

var user: Node3D
var status: = "burn"

var _t: = 0.0
var _col: = Color(0.93, 0.45, 0.2)
var _next: = 0
var _drops: Array = []


static func texture() -> ImageTexture:
	if _tex != null:
		return _tex
	var img: = Image.create(8, 10, false, Image.FORMAT_RGBA8)
	for y in 10:
		for x in 8:
			var q: = float(y) / 9.0
			var half: = 3.4 * sqrt(maxf(0.0, 1.0 - pow((q - 0.68) / 0.34, 2.0))) if q >= 0.5 else lerpf(0.3, 2.9, q * 2.0)
			if absf(float(x) + 0.5 - 4.0) <= half:
				var c: = Color(0.51, 0.75, 1.0, 1.0)
				if x == 3 and y >= 5 and y <= 7:
					c = Color(0.9, 0.96, 1.0, 1.0)
				img.set_pixel(x, y, c)
	_tex = ImageTexture.create_from_image(img)
	return _tex


func _ready() -> void :
	var t: Array = UiDraw.STATUS_TAGS.get(status, UiDraw.STATUS_TAGS["burn"])
	_col = t[1]
	Vfx.popup(user.head_pos(0.35), String(t[0]), _col, 1.0, "status")


func _process(delta: float) -> void :
	if not is_instance_valid(user) or user.sprite == null or not user.alive():
		_finish()
		return
	var b: = get_node_or_null("/root/Battle")
	var dt: float = delta * (b.fight_speed() if b != null else 1.0)
	_t += dt
	_step_drops(dt)

	if user.combat.prepare_id != "facade" or user.combat.prepare_t <= 0.0:
		if _drops.is_empty():
			_finish()
		else:
			_restore()
		return
	var u: = fmod(_t, SQUISH_S) / SQUISH_S
	var sq: = sin(u * PI)
	user._amb_deform = Vector2(1.0 + 0.18 * sq, 1.0 - 0.2 * sq)
	var base: Color = user.base_tint() if user.has_method("base_tint") else Color.WHITE
	user.sprite.modulate = base.lerp(_col, 0.35 + 0.25 * sin(_t * 16.0))

	if _next < int(_t / SQUISH_S) + 1 and _t >= float(_next) * SQUISH_S + 0.1 and _next < 3:
		_next += 1
		_throw_drops()


func _throw_drops() -> void :
	var h: float = user.look_height()
	for i in DROPS_PER:
		var s: = Sprite3D.new()
		s.texture = texture()
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.top_level = true
		s.pixel_size = 0.045 * h / 4.0
		add_child(s)
		s.global_position = user.sprite.global_position + Vector3(0.0, h * 0.95, 0.0)
		var dir: = float(i - 1) * (0.7 + randf() * 0.5)
		var side: Vector3 = user.global_basis.x.normalized() if user.global_basis.x.length() > 0.1 else Vector3.RIGHT
		_drops.append({"spr": s, "v": side * dir * h * 0.9 + Vector3.UP * h * 0.8, "age": 0.0})


func _step_drops(dt: float) -> void :
	var h: float = user.look_height() if is_instance_valid(user) else 1.0
	for d in _drops.duplicate():
		d.age += dt
		var s: Sprite3D = d.spr
		d.v += Vector3.DOWN * h * 4.5 * dt
		s.global_position += d.v * dt
		s.modulate.a = clampf(1.0 - (float(d.age) - 0.15) / 0.3, 0.0, 1.0)
		if d.age > 0.45:
			s.queue_free()
			_drops.erase(d)


func _restore() -> void :
	if is_instance_valid(user) and user.sprite != null:
		user._amb_deform = Vector2.ONE
		user.sprite.modulate = user.base_tint() if user.has_method("base_tint") else Color.WHITE


func _finish() -> void :
	_restore()
	queue_free()
