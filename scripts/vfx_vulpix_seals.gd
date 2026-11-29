extends Control

var user: Node3D
var target: Node3D
var kind: = "grudge"
var age: = 0.0
var flash_t: = 0.0
var ending: = -1.0
var revenge: = -1.0
var origin: = Vector2.ZERO
var anchor: = Vector2.ZERO
var height: = 60.0
const MASK_TEX: = preload("res://assets/vfx/status/grudge_mask.svg")
const SEAL_TEX: = preload("res://assets/vfx/status/imprison_ofuda.svg")
const SEAL_LIT_TEX: = preload("res://assets/vfx/status/imprison_ofuda_lit.svg")

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("vulpix_seal_fx")

func flash() -> void :
	flash_t = 0.4

func trigger(foe: Node3D) -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam != null and is_instance_valid(user) and user.sprite != null:
		var feet: = _point(cam, user, 0.0)
		height = maxf(absf(_point(cam, user, 1.0).y - feet.y), 24.0)
		anchor = feet + Vector2(0, - height * 1.19)
	origin = anchor
	target = foe
	revenge = 0.0

func _process(delta: float) -> void :
	var battle: = get_node_or_null("/root/Battle")
	var dt: float = delta * (battle.fight_speed() if battle != null else 1.0)
	age += dt
	flash_t = maxf(0.0, flash_t - dt)
	if revenge >= 0.0:
		revenge += dt
		if revenge > 1.1 or battle == null or not battle.in_battle:
			queue_free()
	else:
		var active: bool = is_instance_valid(user) and user.alive() and not user.recalling and battle != null and battle.in_battle
		if active:
			active = user.combat.imprison_t > 0.0 if kind == "imprison" else user.combat.grudge and user.combat.grudge_t > 0.0
		if kind == "imprison":
			active = active and is_instance_valid(target) and target.alive() and not target.recalling
		if not active and ending < 0.0:
			ending = 0.0
		if ending >= 0.0:
			ending += dt
			if ending > 0.55:
				queue_free()
	queue_redraw()

func _point(cam: Camera3D, body: Node3D, up: float) -> Vector2:
	return cam.unproject_position(body.sprite.global_position + Vector3.UP * body.look_height() * up)

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	var body: Node3D = target if kind == "imprison" else user
	if revenge >= 0.0:
		_draw_revenge(cam)
		return
	if ending < 0.0 and is_instance_valid(body) and body.sprite != null:
		if cam.is_position_behind(body.global_position):
			return
		var feet: = _point(cam, body, 0.0)
		height = maxf(absf(_point(cam, body, 1.0).y - feet.y), 24.0)
		anchor = feet + Vector2(0, - height * 1.19)
	if ending >= 0.0:
		_fragments(anchor, height / 84.0, ending / 0.55, kind == "imprison")
		return
	var scale_h: = height / 84.0
	if kind == "grudge":
		var appear: = _ease(age / 0.16)
		_mask(anchor + Vector2(0, - sin(age * 6.0) * scale_h * 3.0), scale_h * appear, 1.0)
	else:
		_draw_seals(cam, scale_h)

func _mask(p: Vector2, s: float, alpha: float) -> void :
	var pos: = _snap(p, maxf(3 * s, 1))
	draw_texture_rect(MASK_TEX, Rect2(pos + Vector2(-42, -54) * s, Vector2(84, 96) * s), false, Color(1, 1, 1, alpha))
	for j in 6:
		var ph: = j * 2.399 + age * 1.1
		var r: = 43 + 6 * sin(age * 3 + j)
		_pixel(pos + Vector2(cos(ph) * r, -5 + sin(ph) * r * 0.8) * s, (3 if j % 2 else 4) * s, Color("79508c", alpha) if j % 3 else Color("af79bd", alpha))
	for j in 3:
		_pixel(pos + Vector2(-18 + j * 18, 43 + floorf(sin(age * 5 + j) * 2) * 3) * s, 3 * s, Color("79508c", alpha))

func _draw_seals(cam: Camera3D, s: float) -> void :
	var pts: Array[Vector2] = []
	var from: = _point(cam, user, 0.74) if is_instance_valid(user) else anchor
	for j in 3:
		var ph: = j * 2.094 + age * 0.42
		var r: = 45.0 + (sin(age * 28.0) * 2.0 if flash_t > 0.0 else 0.0)
		var land: = anchor + Vector2(cos(ph) * r, sin(ph) * 21.0 + 16.0) * s
		var fly: = _ease((age - j * 0.09) / 0.38)
		pts.append(from.lerp(land, fly) + Vector2(0, - sin(fly * PI) * (37 + j * 8) * s))
	if age > 0.325:
		for j in 3:
			_chain(pts[j], pts[(j + 1) % 3], s, clampf((age - 0.325) / 0.325, 0, 1))

	var order: = [0, 1, 2]
	order.sort_custom( func(a, b): return pts[a].y < pts[b].y)
	for j in order:
		var fly: = _ease((age - j * 0.09) / 0.38)
		if fly <= 0.0:
			continue
		var angle: float = (1 - fly) * (-1 + j) * 1.4 + sin(age * 4 + j) * 0.08
		angle = roundf(angle / 0.18) * 0.18
		draw_set_transform(_snap(pts[j], maxf(2 * s, 1)), angle, Vector2.ONE * s)
		var tex: Texture2D = SEAL_LIT_TEX if flash_t > 0.0 else SEAL_TEX
		draw_texture_rect(tex, Rect2(-15, -35, 30, 70), false, Color(1, 1, 1, fly))
		draw_set_transform(Vector2.ZERO)
		if flash_t > 0.0:
			for k in 3:
				var ph: = k * 2.1 + age * 4.0
				_shard(pts[j] + Vector2(cos(ph) * 22, sin(ph) * 30) * s, 2 * s, ph, Color("ffd6a0"))

func _chain(a: Vector2, b: Vector2, s: float, alpha: float) -> void :
	var count: = maxi(2, int(ceil(a.distance_to(b) / maxf(9 * s, 3))))
	var unit: = maxf(2 * s, 1)
	for j in range(1, count):
		var f: = float(j) / count
		var pos: = _snap(a.lerp(b, f) + Vector2(0, sin(f * PI) * (0.0 if flash_t > 0 else 6 + sin(age * 3) * 2) * s), unit)
		var size: = Vector2(4, 2) if j % 2 else Vector2(3, 3)
		size *= unit
		draw_rect(Rect2(pos - size * 0.5 - Vector2.ONE * unit, size + Vector2.ONE * unit * 2), Color("241526", alpha))
		var col: = Color("f6d8a5", alpha) if flash_t > 0 else Color("bd9395", alpha) if j % 2 else Color("876174", alpha)
		draw_rect(Rect2(pos - size * 0.5, size), col)
		draw_rect(Rect2(pos - size * 0.5 + Vector2.ONE * unit, Vector2(maxf(unit, size.x - unit * 2), maxf(unit * 0.5, size.y - unit * 1.5))), Color("241526", alpha))
		draw_rect(Rect2(pos - size * 0.5, Vector2.ONE * unit), Color("fff1ce", alpha) if flash_t > 0 else Color("e0b9aa", alpha))

func _draw_revenge(cam: Camera3D) -> void :
	if not is_instance_valid(target) or target.sprite == null or cam.is_position_behind(target.global_position):
		return
	var dest: = _point(cam, target, 0.9)
	var s: = height / 84.0
	if revenge < 0.5:
		var p: = clampf(revenge / 0.5, 0, 1)
		for j in range(4, -1, -1):
			var pp: = maxf(p - j * 0.045, 0)
			_mask(origin.lerp(dest, pow(pp, 1.8)) + Vector2(0, - sin(pp * PI) * 37 * s), s, 1.0 if j == 0 else (1 - j / 5.0) * 0.23)
	else:
		_fragments(dest, s, (revenge - 0.5) / 0.6, false)

func _fragments(p: Vector2, s: float, progress: float, red: bool) -> void :
	var f: = clampf(progress, 0, 1)
	for j in (22 if red else 18):
		var ph: = j * 2.399
		var col: = Color("efb58d") if red else Color("b47ed4")
		col.a = 1 - f
		_shard(p + Vector2(cos(ph) * (20 + f * 38), sin(ph) * (20 + f * 28) + f * 24) * s, 4 * (1 - f) * s, ph + f, col)

func _shard(p: Vector2, r: float, _angle: float, col: Color) -> void :
	if r > 0.01:
		_pixel(p, maxf(1, roundf(r / 2) * 2), col)

func _pixel(p: Vector2, size: float, col: Color) -> void :
	var side: = maxf(1, roundf(size))
	draw_rect(Rect2(_snap(p - Vector2.ONE * side * 0.5, maxf(1, side * 0.5)), Vector2.ONE * side), col)

func _snap(p: Vector2, unit: float) -> Vector2:
	return (p / unit).round() * unit

func _ease(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0, 1), 3)
