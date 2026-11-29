extends Control








const SpriteOutlines: = preload("res://scripts/sprite_outlines.gd")
const YEL: = Color("ffd82e")
const YEL2: = Color("fff27a")
const WHT: = Color("fffef0")
const STROBE_Y: = Color("ffe94a")
const SPARK_TEX: = "res://assets/vfx/pmd/spark.png"
const ART_BOOST: = 1.25
const ART_MIN_PX: = 52.0
const REROLL: = 0.04
const WIRE_LIFE: = 0.23
const FOE_LIFE: = 0.42
const STROBE_FROM: = 0.07
const STROBE_TO: = 0.34

var user: Node3D
var windup: = 0.15

var cfg: = {}
var _t: = 0.0
var _shot: Node3D = null
var _launch_t: = -1.0
var _origin: = Vector3.ZERO
var _tip: = Vector3.ZERO
var _state: = "tell"
var _miss_t: = 0.0
var _age: = 0.0
var _target: Node3D = null
var _hit_h: = 1.0
var _add: Control
var _spark: Texture2D

var _wire_l: = -1
var _foe_l: = -1
var _flash_l: = -1


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("style_a_live_wire")
	material = get_node("/root/Vfx").silhouette_canvas_material()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_spark = load(SPARK_TEX)
	_add = Control.new()
	_add.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_add.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat: = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.material = mat
	add_child(_add)
	_add.draw.connect(_draw_additive)



func event(kind: String, target: Node3D) -> void :
	if _state in ["hit", "miss"]:
		return
	if is_instance_valid(_shot):
		_tip = _shot.global_position
	_target = target
	_age = 0.0
	_state = "hit" if kind == "hit" and target != null else "miss"
	if target != null:
		_hit_h = target.look_height()
		if cfg.has("disc"):
			_heavy_burst(target)


static func _rnd(n: float) -> float:
	var v: = sin(n * 127.1 + 311.7) * 43758.5453
	return v - floor(v)


func _process(delta: float) -> void :
	if not is_instance_valid(user):
		queue_free()
		return
	var d: = delta * _speed()
	_t += d
	if _spark_only():

		if _t > windup + 0.15:
			queue_free()
			return
		_add.queue_redraw()
		return
	if _dash() and (_state == "tell" or _state == "travel"):
		_dash_step(d)
	elif _state == "tell" or _state == "travel":
		if not is_instance_valid(_shot):
			_shot = _find_shot()
			if _shot != null:
				_launch_t = _t
				_origin = _shot.global_position
				_state = "travel"
		if is_instance_valid(_shot):
			_tip = _shot.global_position
		elif _state == "travel":
			_state = "miss"
			_age = 0.0
		elif _t > windup + 0.4:
			queue_free()
			return
	else:
		_age += d
		if _age > _foe_life() + 0.1:
			queue_free()
			return
	_update_lights()
	queue_redraw()
	_add.queue_redraw()


func _spark_only() -> bool:
	return bool(cfg.get("spark_only", false))


func _heavy() -> bool:
	return bool(cfg.get("heavy", false))



func _dash() -> bool:
	return bool(cfg.get("dash", false))


func _foe_life() -> float:
	return float(cfg.get("life", FOE_LIFE))



func _heavy_burst(foe: Node3D) -> void :
	var vfx: = get_node_or_null("/root/Vfx")
	if vfx == null:
		return
	var h: float = foe.look_height()
	var flat: = Vector3(foe.global_position.x - user.global_position.x, 0.0, foe.global_position.z - user.global_position.z)
	var dir: = flat.normalized() if flat.length_squared() > 0.0001 else Vector3.RIGHT
	var at: Vector3 = foe.global_position - dir * (0.1 * h) + Vector3.UP * (h * 0.5)
	vfx.style_a_contact_sheet(at, h, dir, {"sheet": "discharge_hit", "size": float(cfg.get("disc", 2.7))})
	var ms: = float(cfg.get("disc2_ms", 110.0))
	var size2: = float(cfg.get("disc2", 1.9))
	if size2 > 0.0:
		get_tree().create_timer(ms / 1000.0 / maxf(_speed(), 0.01)).timeout.connect( func() -> void :
			if is_instance_valid(foe) and is_instance_valid(vfx):
				vfx.style_a_contact_sheet(at - dir * (0.2 * h) + Vector3.DOWN * (0.1 * h), h, dir, {"sheet": "discharge_hit", "size": size2}))



func _dash_step(d: float) -> void :
	var c = user.combat
	var lh: float = user.look_height()
	_origin = user.sprite.global_position + Vector3.UP * lh * 0.5
	_tip = _origin
	if _state == "tell":
		if c.dash_t > 0.0:
			_state = "travel"
			_launch_t = _t
			_miss_t = 0.0
		elif _t > windup + 0.4:
			queue_free()
		return
	if bool(c._dash_hit) and is_instance_valid(c.opponent):
		event("hit", c.opponent)
	elif c.dash_t <= 0.0 and not c._dash_coasting:
		_miss_t += d
		if _miss_t > 0.15:
			queue_free()


func _speed() -> float:
	var c = user.get("combat")
	return c.battle_speed() if c != null else 1.0



func _body_mid(body: Node3D) -> Vector3:
	return body.global_position + Vector3.UP * body.look_height() * 0.5



func _update_lights() -> void :
	var vfx: = get_node_or_null("/root/Vfx")
	if vfx == null:
		return
	if _state == "travel":
		var p: = _tip + Vector3.UP * 0.45
		if _wire_l < 0:
			_wire_l = vfx.cast_light(p, {"energy": 2.6, "range": 4.5, "attack": 0.04, 
				"hold": 0.06, "decay": 0.28, "flicker": true})
		else:
			vfx.move_light(_wire_l, p)
	elif _wire_l >= 0:
		vfx.release_light(_wire_l, 0.12)
		_wire_l = -1
	if _state == "hit" and is_instance_valid(_target):
		var c: = _body_mid(_target)
		if _flash_l < 0:
			_flash_l = vfx.cast_light(c, {"energy": 3.2, "range": 5.0, "attack": 0.0, 
				"hold": 0.04, "decay": 0.24, "color": WHT})
		if _age >= STROBE_FROM and _age < STROBE_TO:
			if _foe_l < 0:
				_foe_l = vfx.cast_light(c, {"energy": 2.2, "range": 4.0, "attack": 0.02, 
					"hold": STROBE_TO - STROBE_FROM + 0.08, "decay": 0.2, 
					"strobe_hz": 22.0, "flicker": true})
			else:
				vfx.move_light(_foe_l, c)


func _exit_tree() -> void :
	var vfx: = get_node_or_null("/root/Vfx")
	if vfx == null:
		return
	for h in [_wire_l, _foe_l, _flash_l]:
		if h >= 0:
			vfx.release_light(h, 0.0)


func _find_shot() -> Node3D:
	for s in get_tree().get_nodes_in_group("live_wire_shot"):
		if s.get("user") == user:
			return s
	return null



func _cam() -> Camera3D:
	return get_viewport().get_camera_3d()



func _hpx(body: Node3D) -> float:
	var cam: = _cam()
	var feet: Vector3 = body.sprite.global_position
	var head: Vector3 = feet + Vector3.UP * body.look_height() * body.sprite.scale.y
	return maxf(absf(cam.unproject_position(head).y - cam.unproject_position(feet).y) * ART_BOOST, ART_MIN_PX)



func _texel_px(body: Node3D) -> float:
	var cam: = _cam()
	var spr: Sprite3D = body.sprite
	var feet: Vector3 = spr.global_position
	var head: Vector3 = feet + Vector3.UP * body.look_height() * spr.scale.y
	var h: = absf(cam.unproject_position(head).y - cam.unproject_position(feet).y)
	return h * spr.pixel_size / maxf(body.look_height(), 0.001)


func _frame_size(spr: Sprite3D) -> Vector2:
	return Vector2(spr.texture.get_width() / spr.hframes, spr.texture.get_height() / spr.vframes)



func _outline(spr: Sprite3D) -> PackedVector2Array:
	return SpriteOutlines.frame(spr.texture, spr.hframes, spr.vframes, spr.frame)


func _texel_to_screen(body: Node3D, tx: Vector2) -> Vector2:
	var spr: Sprite3D = body.sprite
	var fs: = _frame_size(spr)
	var k: = _texel_px(body)
	var o: = _cam().unproject_position(spr.global_position)
	var fl: = -1.0 if spr.flip_h else 1.0
	return o + Vector2((tx.x - fs.x * 0.5 + spr.offset.x * fl) * k * fl, - (fs.y * 0.5 - tx.y + spr.offset.y) * k)



static func _jag(a: Vector2, b: Vector2, h: float, seed: float, amp: float, steps: int) -> PackedVector2Array:
	var dv: = b - a
	var dl: = maxf(dv.length(), 0.001)
	var n: = Vector2( - dv.y, dv.x) / dl
	var pts: = PackedVector2Array([a])
	for i in range(1, steps):
		var q: = float(i) / steps
		var j: = (_rnd(seed * 13.0 + i * 7.0) - 0.5) * 2.0 * amp * h * sqrt(sin(PI * q))
		pts.append(a + dv * q + n * j)
	pts.append(b)
	return pts


func _stroke(pts: PackedVector2Array, h: float, a: = 1.0, w: = 1.0) -> void :
	if pts.size() < 2 or a <= 0.01:
		return
	draw_polyline(pts, Color(YEL, a * 0.5), maxf(5.0, h * 0.1 * w), true)
	draw_polyline(pts, Color(YEL2, a), maxf(2.5, h * 0.045 * w), true)
	draw_polyline(pts, Color(WHT, a), maxf(1.0, h * 0.018 * w), true)


func _forks(pts: PackedVector2Array, h: float, seed: float, a: float, n: int) -> void :
	if pts.size() < 3:
		return
	for k in n:
		var i: = 1 + int(_rnd(seed + k * 9.0) * (pts.size() - 2))
		var p: = pts[i]
		var q: = pts[mini(i + 1, pts.size() - 1)]
		var ang: = (q - p).angle() + (-1.0 if _rnd(seed + k * 5.0 + 1.0) < 0.5 else 1.0) * (0.6 + _rnd(seed + k * 3.0) * 0.5)
		var l: = h * (0.16 + _rnd(seed + k * 7.0) * 0.16)
		var m: = p + Vector2(cos(ang), sin(ang)) * l * 0.55 + Vector2((_rnd(seed + k) - 0.5) * h * 0.06, 0.0)
		var e: = p + Vector2(cos(ang + 0.35), sin(ang + 0.35)) * l
		_stroke(PackedVector2Array([p, m, e]), h, a * 0.9, 0.5)



func _skin_arcs(body: Node3D, h: float, alpha: float, n: int) -> void :
	if alpha <= 0.02 or body.sprite == null or body.sprite.texture == null:
		return
	var e: = _outline(body.sprite)
	if e.is_empty():
		return
	var k: = _texel_px(body)
	var ph: = floorf(_t / 0.055)
	for i in n:
		var s: = ph * 17.0 + i * 5.0
		var a: Vector2 = e[int(_rnd(s) * e.size())]
		var b: = a
		for j in range(1, 9):
			var q: Vector2 = e[int(_rnd(s + j * 3.0) * e.size())]
			var dd: = a.distance_to(q) * k
			if dd > h * 0.14 and dd < h * 0.5:
				b = q
				break
		if b == a:
			continue
		_stroke(_jag(_texel_to_screen(body, a), _texel_to_screen(body, b), h, s, 0.07, 6), h, 
			alpha * (0.6 + 0.4 * _rnd(s + 9.0)), 0.5)


func _ground_arcs(feet: Vector2, h: float, age: float) -> void :
	if age < 0.0 or age > FOE_LIFE:
		return
	var a: = 1.0 - age / FOE_LIFE
	var ph: = floorf(age / 0.05)
	for i in 5:
		var ang: = _rnd(i * 3.0 + ph * 7.0) * TAU
		var r0: = h * 0.12
		var r1: = h * (0.34 + _rnd(i + ph) * 0.3)
		_stroke(_jag(feet + Vector2(cos(ang) * r0, sin(ang) * r0 * 0.3), feet + Vector2(cos(ang) * r1, sin(ang) * r1 * 0.3), 
			h, ph * 11.0 + i, 0.05, 5), h, a, 0.4)



func _wire(from: Vector2, to: Vector2, h: float, a: float) -> void :
	var ph: = floorf(_t / REROLL)
	var first: = PackedVector2Array()
	var heavy: = _heavy()
	var n: = int(cfg.get("strands", 3))
	for k in n:
		var pts: = _jag(from, to, h, ph * 5.0 + k * 101.0, 0.17 + 0.06 * k, 13)
		if k == 0:
			first = pts
		_stroke(pts, h, a * (0.55 if k > 0 else 1.0), 1.0 if k == 0 else (0.7 if heavy else 0.55))
	_forks(first, h, ph * 4.0, a, 7 if heavy else 4)


func _world_to_screen(p: Vector3) -> Vector2:
	return _cam().unproject_position(p)


func _contact_screen() -> Vector2:
	if is_instance_valid(_target):
		var p: Vector3 = _target.global_position + Vector3(0, _target.look_height() * 0.5, 0)
		return _world_to_screen(p)
	return _world_to_screen(_tip)



func _draw() -> void :
	if _cam() == null or user.sprite == null or _spark_only():
		return
	var uh: = _hpx(user)
	var mouth: = _world_to_screen(_origin) if _state != "tell" else _mouth_tell()
	if _dash() and _state != "tell":
		mouth = _world_to_screen(user.sprite.global_position + Vector3.UP * user.look_height() * 0.5)
	var pre: = clampf(_t / maxf(windup, 0.001), 0.0, 1.0)

	var cas: = pre
	if _state == "travel":
		cas = 1.0 - clampf((_t - _launch_t) / 0.22, 0.0, 1.0) * 0.5
	elif _state in ["hit", "miss"]:
		cas = 1.0 - clampf(_age / (0.26 if _dash() else 0.16), 0.0, 1.0)
	if _dash() and _state == "travel":
		cas = 1.0
	_skin_arcs(user, uh, cas, 4)
	if _state == "travel" and _dash():
		pass
	elif _state == "travel":
		_wire(mouth, _world_to_screen(_tip), uh, 1.0)
		if _heavy():
			_path_arcs(_origin, _tip, uh, 1.0)
	elif _state == "hit" or _state == "miss":
		if _age < WIRE_LIFE:
			var to: = _contact_screen() if _state == "hit" else _world_to_screen(_tip)
			var wa: = 1.0 - clampf((_age - 0.09) / 0.14, 0.0, 1.0)
			_wire(mouth, to, uh, wa)
			if _heavy():
				var end_w: = _tip
				if _state == "hit" and is_instance_valid(_target):
					end_w = _target.global_position + Vector3.UP * _hit_h * 0.5
				_path_arcs(_origin, end_w, uh, wa)
		if _state == "hit" and is_instance_valid(_target):
			_draw_foe()



func _path_arcs(a: Vector3, b: Vector3, h: float, alpha: float) -> void :
	var gy: float = user.ground_y() if user.has_method("ground_y") else 0.0
	var ph: = floorf(_t / 0.06)
	for i in range(1, 9):
		if _rnd(ph * 3.0 + i) <= 0.5:
			continue
		var w: = a.lerp(b, float(i) / 9.0)
		var top: = _world_to_screen(w)
		var ground: = _world_to_screen(Vector3(w.x, gy, w.z)) + Vector2((_rnd(i + ph) - 0.5) * h * 0.5, 2.0)
		_stroke(_jag(top, ground, h, ph * 3.0 + i, 0.05, 3), h, alpha * 0.8, 0.45)


func _mouth_tell() -> Vector2:
	var cam: = _cam()
	var spr: Sprite3D = user.sprite
	var h: = absf(cam.unproject_position(spr.global_position + Vector3.UP * user.look_height()).y - cam.unproject_position(spr.global_position).y)
	var dir: = Vector3.ZERO
	if user.has_method("aim_dir"):
		dir = user.aim_dir()
	var fwd: = cam.unproject_position(spr.global_position + dir) - cam.unproject_position(spr.global_position)
	var sx: = 1.0 if fwd.x >= 0.0 else -1.0
	return cam.unproject_position(spr.global_position) + Vector2(sx * h * 0.39, - h * 0.52)


func _draw_foe() -> void :
	var foe: Node3D = _target
	var fh: = _hpx(foe)
	var contact: = _contact_screen()
	var feet: = _world_to_screen(foe.global_position)
	if _age < FOE_LIFE:
		_skin_arcs(foe, fh, 1.0 - clampf((_age - 0.2) / 0.22, 0.0, 1.0), 7 if _heavy() else 5)
	if _age < 0.17 + 0.06 and not _dash():
		var ph: = floorf(_age / 0.045)
		for i in 3:
			var g: = feet + Vector2((i - 1) * fh * 0.34, - fh * 0.02)
			_stroke(_jag(contact, g, fh, ph * 9.0 + i, 0.1, 5), fh, 1.0 - clampf((_age - 0.06) / 0.17, 0.0, 1.0), 0.5)
	if not _dash():
		_ground_arcs(feet, fh, _age - 0.03)
	if _heavy():
		_draw_heavy_foe(fh, contact, feet)
	if _age >= STROBE_FROM and _age < STROBE_TO:
		var on: = int(_age / 0.045) % 2 == 0
		_strobe(foe, (STROBE_Y if on else Color.WHITE), (0.62 if on else 0.42) * (1.0 - clampf((_age - 0.24) / 0.1, 0.0, 1.0)))




func _draw_heavy_foe(fh: float, contact: Vector2, feet: Vector2) -> void :
	var age: = _age
	if age < 0.7:
		var q: = age / 0.7
		var e: = 1.0 - pow(1.0 - q, 3.0)
		_ellipse(feet + Vector2(0, 2), fh * (0.3 + 2.6 * e), fh * (0.3 + 2.6 * e) * 0.32, Color(STROBE_Y, 1.0 - q), maxf(3.0, fh / 8.0 * (1.0 - q)))
		_ellipse(contact, fh * (0.2 + 1.7 * e), fh * (0.2 + 1.7 * e) * 0.9, Color(1, 1, 1, 1.0 - q), maxf(1.5, fh / 26.0))
	if age < 0.9:
		var a: = 1.0 - clampf((age - 0.25) / 0.65, 0.0, 1.0)
		var ph: = floorf(age / 0.045)
		var nr: = int(cfg.get("radial", 9))
		var reach: = 0.7 + 0.9 * (1.0 - pow(1.0 - clampf(age / 0.18, 0.0, 1.0), 3.0))
		for i in nr:
			var an: = float(i) / nr * TAU + 0.2
			var tip: = feet + Vector2(cos(an), sin(an) * 0.38) * fh * reach
			_stroke(_jag(feet + Vector2(0, 2), tip, fh, ph * 3.0 + i * 3.0, 0.05, 6), fh, 
				a * (1.0 if _rnd(ph + i) > 0.3 else 0.3), 0.55)
		var sz: = maxf(2.0, fh / 16.0)
		for i in int(cfg.get("debris", 22)):
			var an2: = - PI * 0.5 + (_rnd(i + 2.0) - 0.5) * 2.6
			var v: = (2.2 + _rnd(i + 9.0) * 3.4) * fh
			var p: = contact + Vector2(cos(an2) * v * age, sin(an2) * v * age + 4.0 * fh * age * age)
			draw_rect(Rect2(p, Vector2(sz, sz)), Color(YEL2 if i % 2 else Color.WHITE, 1.0 - clampf(age / 0.9, 0.0, 1.0)))


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, width: float) -> void :
	var pts: = PackedVector2Array()
	for i in 41:
		var a: = TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, width, true)


func _strobe(foe: Node3D, col: Color, a: float) -> void :
	var spr: Sprite3D = foe.sprite
	if spr == null or spr.texture == null:
		return
	var fs: = _frame_size(spr)
	var k: = _texel_px(foe)
	var o: = _cam().unproject_position(spr.global_position)
	var fl: = -1.0 if spr.flip_h else 1.0
	draw_set_transform(o, 0.0, Vector2(fl, 1.0))
	draw_texture_rect_region(spr.texture, Rect2(Vector2(( - fs.x * 0.5 + spr.offset.x) * k, - (fs.y * 0.5 + spr.offset.y) * k), fs * k), 
		Rect2(Vector2(spr.frame_coords.x * fs.x, spr.frame_coords.y * fs.y), fs), Color(col, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_additive() -> void :
	if _state != "tell" or _dash() or _spark == null or user.sprite == null or _cam() == null:
		return
	var pre: = clampf(_t / maxf(windup, 0.001), 0.0, 1.0)
	var uh: = _hpx(user)
	var size: = uh * (0.2 + 0.4 * pre) * float(cfg.get("charge_scale", 1.0))
	var f: = int(_t * 0.02 * 1000.0) % 4
	_add.draw_texture_rect_region(_spark, Rect2(_mouth_tell() - Vector2(size, size) * 0.5, Vector2(size, size)), 
		Rect2(Vector2(f * 72.0, 0), Vector2(72, 72)), Color(1, 1, 1, 0.5 + 0.5 * pre))
