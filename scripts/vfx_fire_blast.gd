extends Control

const FLAME: = preload("res://assets/vfx/pmd/fire_blast.png")
const EXPLOSION: = preload("res://assets/vfx/pmd/explosion.png")
const PLUME: = preload("res://assets/vfx/pmd/fire_blast_plume.png")
const GLYPH: = preload("res://assets/vfx/pmd/fire_blast_glyph.png")
const GLYPH_POINTS: = [[0.00391, -0.37891], [0.25391, 0.30859], [0.01562, -0.0625], [-0.00781, -0.15625], [0.38281, 0.28906], [-0.01562, -0.21094], [-0.08594, 0.01562], [0.40234, -0.125], [-0.30469, 0.38281], [0.21484, 0.33594], [0.02734, -0.0625], [0.11328, 0.15625], [0.19531, 0.27344], [0.22656, 0.33594], [-0.08203, -0.01953], [0.03125, -0.03906], [0.03125, -0.13672], [-0.22266, 0.27734], [-0.07422, -0.07812], [0.21875, -0.125], [-0.03125, 0.12109], [-0.00391, -0.23828], [0.26562, 0.23438], [0.01562, -0.31641], [-0.0625, 0.08203], [-0.125, -0.12109], [-0.00781, -0.00391], [-0.13672, 0.14844], [0.35156, -0.14453], [0.19531, 0.27734], [0.03125, -0.25391], [-0.22266, 0.25781], [-0.01953, -0.25781], [-0.06641, -0.27344]]
var user: Node3D
var target: Node3D
var anchor: Node3D
var mode: = "tell"
var point: = Vector3.ZERO
var direction: = Vector3.FORWARD
var body_h: = 1.0
var age: = 0.0
var _generation: = 0
var _second: = false
var _body_layer: Control
var _origin: = Vector3.ZERO
var _glyph_base: TextureRect
var _glyph_glow: TextureRect
var _glyph_flames: Control
var _glyph_centre: = Vector2.ZERO
var _glyph_size: = 0.0
var _glyph_h: = 0.0
var _glyph_fade: = 0.0

func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("fire_blast_fx")


	_body_layer = Control.new()
	_body_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body_layer.material = get_node("/root/Vfx").silhouette_canvas_material()
	_body_layer.draw.connect(_draw_body)
	add_child(_body_layer)
	if mode == "impact":
		_glyph_base = TextureRect.new()
		_glyph_glow = TextureRect.new()
		for layer in [_glyph_base, _glyph_glow]:
			layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.texture = GLYPH
			layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			layer.hide()
			add_child(layer)
		var blend: = CanvasItemMaterial.new()
		blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glyph_glow.material = blend
		_glyph_flames = Control.new()
		_glyph_flames.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glyph_flames.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_glyph_flames.draw.connect(_draw_glyph_flames)
		add_child(_glyph_flames)
	if is_instance_valid(user):
		_generation = user.combat.prepare_gen
		_origin = user.global_position

func finish(_pop: = false) -> void :
	queue_free()

func _process(delta: float) -> void :
	if not is_instance_valid(user) or not user.is_inside_tree():
		queue_free()
		return
	var battle: = get_node_or_null("/root/Battle")
	if battle != null and not battle.in_battle:
		queue_free()
		return
	if mode == "tell":
		if user.combat.prepare_id != "fire_blast" or user.combat.prepare_gen != _generation or user.combat.prepare_t <= 0.0:
			queue_free()
			return
		body_h = user.look_height()
		direction = user.aim_dir()
		point = user.sprite.global_position + Vector3.UP * body_h * 0.7 + direction * body_h * 0.55
	elif mode == "travel":
		if not is_instance_valid(anchor) or anchor.is_queued_for_deletion():
			queue_free()
			return
		point = anchor.global_position
		direction = anchor.vel.normalized()
	age += delta * (user.combat.battle_speed() if mode != "impact" else 1.0)
	if mode == "impact":
		if not _second and age >= 0.17:
			_second = true

			get_node("/root/Vfx").style_a_impact(point, body_h, direction, 2.88, 10, 
				Color("ff6a20"), false, Color("fff0c0"))
		if age >= 2.5:
			queue_free()
			return
	queue_redraw()
	_body_layer.queue_redraw()

func _hpx(cam: Camera3D, at: Vector3, h: float) -> float:
	return absf(cam.unproject_position(at + Vector3.UP * h).y - cam.unproject_position(at).y)

func _ease(q: float) -> float:
	return 1.0 - pow(1.0 - clampf(q, 0.0, 1.0), 3.0)

func _rand(n: float) -> float:
	return fposmod(sin(n * 127.1 + 311.7) * 43758.5453, 1.0)


func _sheet(tex: Texture2D, cell: Vector2, frame: int, at: Vector2, size: Vector2, alpha: = 1.0, angle: = 0.0) -> void :
	if frame < 0 or frame >= int(tex.get_width() / cell.x) or alpha <= 0.0:
		return
	draw_set_transform(at, angle)
	draw_texture_rect_region(tex, Rect2( - size * 0.5, size), Rect2(Vector2(frame * cell.x, 0), cell), Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)

func _flame(t: float, at: Vector2, size: float, alpha: = 1.0, angle: = 0.0) -> void :
	_sheet(FLAME, Vector2(40, 40), posmod(int(t * 24.0), 15), at, Vector2.ONE * size, alpha, angle)

func _blob(at: Vector2, r: float, col: String, alpha: float) -> void :
	draw_circle(at, maxf(0.5, r), Color(col, clampf(alpha, 0, 1)))

func _ellipse(at: Vector2, radius: Vector2, col: Color, width: = -1.0) -> void :
	var pts: = PackedVector2Array()
	for i in 65:
		var a: = TAU * i / 64.0
		pts.append(at + Vector2(cos(a), sin(a)) * radius)
	if width < 0.0:
		draw_colored_polygon(pts, col)
	else:
		draw_polyline(pts, col, width, true)

func _draw() -> void :
	var cam: = get_viewport().get_camera_3d()
	if is_instance_valid(_glyph_glow):
		_glyph_base.hide()
		_glyph_glow.hide()
		_glyph_flames.hide()
	if cam == null or cam.is_position_behind(point):
		return
	var at: = cam.unproject_position(point)
	var h: = _hpx(cam, point, body_h)
	var axis: = (cam.unproject_position(point + direction) - at).normalized()
	if mode == "tell":
		_draw_tell(at, h)
	elif mode == "travel":
		_draw_travel(cam, at, h, axis)
	else:
		_draw_impact(cam, at, h, axis)

func _draw_tell(at: Vector2, h: float) -> void :
	var g: = _ease(1.0 - user.combat.prepare_t / maxf(user.combat.prepare_total, 0.001))
	for i in 22:
		var q: = fposmod(age * 3.5 + i * 0.071, 1.0)
		var a: = i * 0.62 + age * 4.0
		var d: = h * (2.2 - 1.9 * q) * (1.0 - 0.3 * g)
		_blob(at + Vector2(cos(a), sin(a) * 0.7) * d, h * (0.06 + 0.04 * g), "ffd04a" if i % 2 else "ff7a20", 0.45 * g * q)
	_blob(at, h * (0.12 + 0.5 * g), "ff5a14", 0.4)
	_blob(at, h * (0.08 + 0.34 * g), "ff8a20", 0.85)
	_blob(at, h * (0.04 + 0.2 * g), "fff2b0", 0.95)
	for i in 8:
		var a: = age * 12 + i * 0.785
		_flame(age + i * 0.06, at + Vector2(cos(a), sin(a)) * h * (0.3 + 0.3 * g) - Vector2(0, h * 0.1), h * (0.4 + 0.4 * g), 0.9)

func _draw_travel(cam: Camera3D, at: Vector2, h: float, axis: Vector2) -> void :
	for i in 22:
		var q: = i / 22.0
		var tail: = at - axis * h * 0.16 * i + Vector2(0, - h * 0.05 * q + sin(age * 30 + i) * h * 0.04)
		if i % 3 == 0:
			_blob(tail - Vector2(0, h * 0.1), h * (0.3 - 0.16 * q), "322622", 0.35 * (1 - q))
		_flame(age + i * 0.035, tail, h * (1.1 - 0.7 * q), 0.95 * (1 - q * 0.7), axis.angle() + PI / 2 + sin(age * 20 + i) * 0.15)
	_blob(at, h * 0.98, "ff460a", 0.28)
	_sheet(EXPLOSION, Vector2(88, 88), 6 + posmod(int(age * 14), 4), at, Vector2.ONE * h * 1.9)
	for i in 12:
		var a: = age * 16 + i * 0.5236
		_flame(age + i * 0.045, at + Vector2(cos(a), sin(a)) * h * 0.7 * 0.78, h * 0.8, 0.95, a + PI / 2)

	var progress: float = anchor.art_progress()
	for i in 14:
		var q: = i / 14.0
		var p: = maxf(0.0, progress - q * 0.18) / maxf(progress, 0.001)
		var ground: = _origin.lerp(point, p)
		ground.y = Transitions.ground_y(ground, user.ground_y())
		var gp: = cam.unproject_position(ground)
		_ellipse(gp, Vector2(h * 0.1, h * 0.025), Color("14100a", 0.35 * (1 - q)))
		draw_rect(Rect2(gp + Vector2(0, 1 - (i % 3) * 3), Vector2(maxf(3, h / 14), maxf(3, h / 10))), Color("ff7a20" if i % 2 else "ffd04a", 1 - q))

func _draw_impact(cam: Camera3D, _feet: Vector2, h: float, axis: Vector2) -> void :

	var centre: = cam.unproject_position(point + Vector3.UP * body_h * 0.5 - direction * body_h * 0.1)
	var ground: = point
	ground.y = Transitions.ground_y(point, point.y)
	var gp: = cam.unproject_position(ground) + Vector2(0, 3)
	var sa: = 1.0 - clampf((age - 0.9) / 1.6, 0, 1)
	var plume_size: = Vector2(h * 2.6, h * 2.6 * 128 / 96.0)
	_sheet(PLUME, Vector2(96, 128), int(age * 14), Vector2(centre.x, gp.y + 6) - Vector2(0, plume_size.y * 0.5), plume_size)
	_sheet(EXPLOSION, Vector2(88, 88), int(age * 22), centre - Vector2(0, h * 0.1), Vector2.ONE * h * 3)
	if age > 0.09:
		_sheet(EXPLOSION, Vector2(88, 88), int((age - 0.09) * 22), centre + Vector2( - h * 0.45, h * 0.1), Vector2.ONE * h * 2, 0.9)
	if age < 0.8:
		var q: = age / 0.8
		var r: = h * (0.4 + 3.4 * _ease(q))
		_ellipse(gp, Vector2(r, r * 0.32), Color("ff6a20", 1 - q), maxf(4, h / 6 * (1 - q)))
		r = h * (0.3 + 2.7 * _ease(q))
		_ellipse(gp, Vector2(r, r * 0.32), Color("ffd04a", 1 - q), maxf(2, h / 14))
		r = h * (0.2 + 1.8 * _ease(q))
		_ellipse(centre, Vector2(r, r * 0.9), Color(1, 1, 1, 1 - q), maxf(1.5, h / 30))
	if age < 1.3:
		for i in 42:
			var a: = - PI / 2 + (_rand(i + 2) - 0.5) * 2.4
			var v: = (2.4 + _rand(i + 9) * 3.8) * h
			var p: = centre + Vector2(cos(a), sin(a)) * v * age + Vector2(0, 4.2 * h * age * age * 1.1)
			draw_rect(Rect2(p, Vector2.ONE * maxf(2, h / 16)), Color("ffd04a" if i % 3 else "fff6c8", 1 - age / 1.3))
	if age > 0.16:
		var q: = clampf((age - 0.16) / 1.5, 0, 1)
		for i in 9:
			_blob(Vector2(centre.x + sin(i * 2 + age * 4) * h * 0.15, gp.y - h * (0.4 + 2.2 * q * (i / 9.0 + 0.3))), h * (0.25 + 0.4 * i / 9.0 * q), "372824", 0.5 * (1 - q) * (0.4 + 0.6 * sa))
	if age < 1.9:
		var reveal: = _ease((age - 0.06) / 0.16)
		var fade: = 1.0 - clampf((age - 1.25) / 0.65, 0, 1)
		var size: = h * 2.7 * (0.55 + 0.45 * reveal)
		var gc: = centre - Vector2(axis.x * h * 1.35, h * 0.1 + axis.y * h * 0.5)
		for layer in [_glyph_base, _glyph_glow]:
			layer.position = gc - Vector2.ONE * size * 0.5
			layer.size = Vector2.ONE * size
			layer.show()
		_glyph_base.modulate = Color(1, 1, 1, fade * clampf(reveal * 1.3, 0, 1))
		_glyph_glow.modulate = Color(1, 1, 1, 0.35 * fade * (0.7 + 0.3 * sin(age * 20)))
		_glyph_centre = gc
		_glyph_size = size
		_glyph_h = h
		_glyph_fade = fade
		_glyph_flames.show()
		_glyph_flames.queue_redraw()
	_ellipse(gp, Vector2(h * 0.8, h * 0.2), Color("14100a", sa * 0.8))

func _draw_glyph_flames() -> void :
	for i in GLYPH_POINTS.size():
		var d: = age - 0.12 - i * 0.007
		if d < 0:
			continue
		var p: = Vector2(GLYPH_POINTS[i][0], GLYPH_POINTS[i][1])
		var sz: = _glyph_h * 0.42
		var at: = _glyph_centre + p * _glyph_size - Vector2(0, _glyph_h * 0.084)
		var frame: = 5 + posmod(int(d * 22 + i), 7)
		_glyph_flames.draw_texture_rect_region(FLAME, Rect2(at - Vector2.ONE * sz * 0.5, Vector2.ONE * sz), Rect2(frame * 40, 0, 40, 40), Color(1, 1, 1, _glyph_fade * 0.9))
	if age < 0.26:
		_glyph_flames.draw_circle(_glyph_centre, _glyph_h * 0.9 * _ease(age / 0.26), Color("fff6c8", 0.8 * (1 - age / 0.26)))
	if age > 0.2 and age < 1.8 and is_instance_valid(target):
		var spr: Sprite3D = target.sprite
		var cam: = get_viewport().get_camera_3d()
		if spr != null and spr.is_visible_in_tree() and cam != null and not cam.is_position_behind(spr.global_position):
			var feet: = cam.unproject_position(spr.global_position)
			var h: = _hpx(cam, spr.global_position, target.look_height())
			for i in 5:
				var sz: = h * 0.5
				var at: = feet + Vector2(h * (-0.45 + i * 0.18), - h * 0.05)
				var frame: = posmod(int((age + i * 0.07) * 24), 15)
				var alpha: = 0.95 * (1 - clampf((age - 0.9) / 0.9, 0, 1))
				_glyph_flames.draw_texture_rect_region(FLAME, Rect2(at - Vector2.ONE * sz * 0.5, Vector2.ONE * sz), Rect2(frame * 40, 0, 40, 40), Color(1, 1, 1, alpha))

func _draw_body() -> void :
	if mode != "impact":
		return
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	if age < 0.17 or age > 2.2 or not is_instance_valid(target) or not target.is_inside_tree():
		return
	var spr: Sprite3D = target.sprite
	if spr == null or spr.texture == null or not spr.is_visible_in_tree() or cam.is_position_behind(spr.global_position):
		return
	var fw: = float(spr.texture.get_width()) / spr.hframes
	var fh: = float(spr.texture.get_height()) / spr.vframes
	var src: = Rect2((spr.frame % spr.hframes) * fw, (spr.frame / spr.hframes) * fh, fw, fh)
	var h: = _hpx(cam, spr.global_position, target.look_height())
	var ppm: float = h / target.look_height() * spr.pixel_size
	var size: = Vector2(fw * spr.scale.x, fh * spr.scale.y) * ppm
	var centre: = cam.unproject_position(spr.global_position) + Vector2(spr.offset.x * spr.scale.x, - spr.offset.y * spr.scale.y) * ppm
	if spr.flip_h:
		_body_layer.draw_set_transform(Vector2(centre.x * 2, 0), 0, Vector2(-1, 1))
	_body_layer.draw_texture_rect_region(spr.texture, Rect2(centre - size * 0.5, size), src, Color.WHITE if age < 0.26 else Color("231612", 0.62 * (1 - clampf((age - 1.4) / 0.8, 0, 1))))
	_body_layer.draw_set_transform(Vector2.ZERO)
