extends Control


const AsyncAssets: = preload("res://scripts/async_assets.gd")
const Sprites: = preload("res://scripts/pokemon_sprites.gd")
const DURATION: = 9.5
const RELEASE: = 5.7
const CRY_AT: = 6.3
const FRAME: = Vector2(1120, 630)
const CLEARING: = preload("res://assets/evolution/clearing.png")
const VIGNETTE: = preload("res://assets/evolution/vignette.png")
const GLOW: = preload("res://assets/evolution/glow.png")

signal prepared
var assets_ready: = false
var _pair_generation: = 0

var time: = 0.0
var from_species: = "Bulbasaur"
var into_species: = "Ivysaur"

var reference_mode: = false
var world_body: Node3D
var _camera: Camera3D
var _camera_fov: = 0.0
var _camera_size: = 0.0
var _rig: Node3D
var _rig_focus: = {}
var _body_visible: = true
var _label_visible: = true
var _was_evolving: = false
var _textures: Array[Texture2D] = []
var _whites: Array[Texture2D] = []
var _motes: Array[Dictionary] = []
var _seed: = 28


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 62:
		_motes.append({"a": _random() * TAU, "r": 100.0 + _random() * 310.0, 
			"p": _random(), "size": 1.0 + _random() * 3.0})
	set_pair(from_species, into_species)


func _random() -> float:
	_seed = (_seed * 16807) % 2147483647
	return float(_seed - 1) / 2147483646.0


func set_pair(before: String, after: String) -> void :
	_pair_generation += 1
	var generation: = _pair_generation
	assets_ready = false
	from_species = before
	into_species = after
	var inputs: = []
	for species in [before, after]:

		var path: = Sprites.ROOT + Sprites.slug(species) + "/overworld.png"
		if ResourceLoader.exists(path):
			var texture: Texture2D = await AsyncAssets.resource(path)
			var cfg_path: = path.get_base_dir() + "/sprite.json"
			var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(cfg_path)) if FileAccess.file_exists(cfg_path) else {}
			var hf: = int(cfg.get("hframes", 2 if texture.get_height() == texture.get_width() * 2 else 1))
			var vf: = int(cfg.get("vframes", 4 if hf == 2 else 1))
			inputs.append({"image": texture.get_image(), "species": species, "size": Vector2i(texture.get_width() / hf, texture.get_height() / vf)})
		else:
			await Sprites.prepare_species(species)
			inputs.append({"image": Sprites.front(species).get_image()})
	var images: Array = await AsyncAssets.cpu(_pair_images.bind(inputs))
	if generation != _pair_generation:
		return
	var textures: Array[Texture2D] = []
	var whites: Array[Texture2D] = []
	for pair: Array in images:
		textures.append(_nearest(pair[0]))
		whites.append(_nearest(pair[1]))
		if is_inside_tree():
			await get_tree().process_frame
	if generation != _pair_generation:
		return
	_textures = textures
	_whites = whites
	assets_ready = true
	prepared.emit()
	queue_redraw()


static func _pair_images(inputs: Array) -> Array:
	var images: = []
	for input: Dictionary in inputs:
		var image: Image = input.image
		if input.has("size"):
			image = image.get_region(Rect2i(Vector2i.ZERO, input.size))
			if input.species in ["Bulbasaur", "Ivysaur"]:
				image = image.get_region(Rect2i(5, 10, 20, 20))
			else:
				var used: = image.get_used_rect()
				var edge: = maxi(1, maxi(used.size.x, used.size.y))
				var square: = Image.create(edge, edge, false, Image.FORMAT_RGBA8)
				square.blit_rect(image, used, Vector2i((edge - used.size.x) / 2, edge - used.size.y))
				image = square
		else:
			image = image.duplicate()
		image.convert(Image.FORMAT_RGBA8)
		var white: = image.duplicate() as Image
		for y in white.get_height():
			for x in white.get_width():
				white.set_pixel(x, y, Color(1.0, 253.0 / 255.0, 232.0 / 255.0, image.get_pixel(x, y).a))
		images.append([image, white])
	return images


func _nearest(image: Image) -> CanvasTexture:
	var texture: = CanvasTexture.new()
	texture.diffuse_texture = ImageTexture.create_from_image(image)
	texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return texture


static func _ease(value: float) -> float:
	var k: = clampf(value, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


static func sample(seconds: float) -> Dictionary:
	var t: = clampf(seconds, 0.0, DURATION) * 1000.0
	var charge: = _ease((t - 700.0) / 1700.0)
	var reveal: = _ease((t - 5700.0) / 650.0)
	var lift: = 18.0 * _ease((t - 1800.0) / 1700.0) * (1.0 - _ease((t - 5700.0) / 430.0))
	var s: = {"dim": 0.08 + 0.56 * charge * (1.0 - reveal), 
		"zoom": 1.0 + 0.07 * _ease(t / 5000.0) - 0.025 * _ease((t - 6200.0) / 1200.0), 
		"y": 402.0 - lift, "size": 140.0, "white": charge, "mix": 0.0, "pulse": 0.0}
	if t >= 2400.0 and t < 5000.0:
		var u: = (t - 2400.0) / 2600.0
		var phase: = u * 2.5 + u * u * 2.0
		s.mix = (1.0 - cos(phase * TAU)) * 0.5
		s.pulse = pow(sin(phase * TAU), 2.0)
		s.white = 1.0
		s.size = 140.0 + s.mix * 18.0 + s.pulse * 5.0
	if t >= 5000.0 and t < 5700.0:
		s.mix = 1.0
		s.size = lerpf(158.0, 115.0, _ease((t - 5000.0) / 480.0))
		s.white = 1.0
	if t >= 5700.0:
		s.mix = 1.0
		s.white = 1.0 - reveal
		s.size = 158.0 + 12.0 * sin(clampf((t - 5700.0) / 650.0, 0.0, 1.0) * PI)
		s.y += 5.0 * sin(clampf((t - 6000.0) / 420.0, 0.0, 1.0) * PI)
	s["lift"] = lift
	s["glow"] = charge * (0.3 + 0.2 * s.pulse) if t < 5700.0 else 0.32 * (1.0 - _ease((t - 6000.0) / 1600.0))
	return s


func seek(seconds: float) -> void :
	time = clampf(seconds, 0.0, DURATION)
	if is_instance_valid(world_body):
		world_body.sprite.hide()
		world_body.label.hide()
	if is_instance_valid(_camera) and not reference_mode:
		var zoom: float = sample(time).zoom
		_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_camera_fov * 0.5)) / zoom))
		_camera.size = _camera_size / zoom
	queue_redraw()




func bind_world(body: Node3D) -> void :
	release_world()
	world_body = body
	_camera = body.get_viewport().get_camera_3d()
	if is_instance_valid(_camera):
		_camera_fov = _camera.fov
		_camera_size = _camera.size
		var parent: = _camera.get_parent()
		if parent.has_method("focus_fixed"):
			_rig = parent
			for key in ["_fixed", "_fixed_at", "_fixed_dist", "_a", "_b", "target"]:
				_rig_focus[key] = _rig.get(key)
			_rig.focus_fixed(body.global_position + Vector3.UP * Sprites.spec(from_species).visible_m * 0.5, _rig._dist)
	_body_visible = body.sprite.visible
	_label_visible = body.label.visible
	_was_evolving = body.evolving
	body.evolving = true
	body.sprite.hide()
	body.label.hide()
	queue_redraw()


func release_world() -> void :
	if is_instance_valid(_camera):
		_camera.fov = _camera_fov
		_camera.size = _camera_size
	if is_instance_valid(_rig):
		for key in _rig_focus:
			_rig.set(key, _rig_focus[key])
	if is_instance_valid(world_body):
		world_body.sprite.visible = _body_visible
		world_body.label.visible = _label_visible
		world_body.evolving = _was_evolving
	world_body = null
	_camera = null
	_rig = null
	_rig_focus.clear()


func _exit_tree() -> void :
	release_world()


func world_projection() -> Dictionary:
	if not is_instance_valid(world_body) or not is_instance_valid(_camera):
		return {}
	var feet: Vector3 = world_body.sprite.global_position
	if _camera.is_position_behind(feet):
		return {}
	var s: = sample(time)

	var before_h: float = Sprites.spec(from_species).visible_m / 140.0
	var after_h: float = Sprites.spec(into_species).visible_m / 158.0
	var meters: float = lerpf(before_h, after_h, s.mix)
	var foot: = _camera.unproject_position(feet)
	var unit: = foot.distance_to(_camera.unproject_position(feet + Vector3.UP * meters))
	return {"feet": foot, "scale": unit, "origin": foot - Vector2(560, 402) * unit}


func _draw() -> void :
	if _textures.size() != 2:
		return
	var fit: = minf(size.x / FRAME.x, size.y / FRAME.y)
	var origin: = (size - FRAME * fit) * 0.5
	var s: = sample(time)
	if reference_mode:
		draw_rect(Rect2(Vector2.ZERO, size), Color("07120f"))
		draw_set_transform(origin, 0.0, Vector2.ONE * fit)
		draw_texture(CLEARING, Vector2.ZERO)
		draw_rect(Rect2(Vector2.ZERO, FRAME), Color(5.0 / 255.0, 17.0 / 255.0, 19.0 / 255.0, s.dim))
		draw_texture(VIGNETTE, Vector2.ZERO)
		var pivot: = Vector2(560, 380)
		draw_set_transform(origin + pivot * fit * (1.0 - s.zoom), 0.0, Vector2.ONE * fit * s.zoom)
	else:

		draw_rect(Rect2(Vector2.ZERO, size), Color(5.0 / 255.0, 17.0 / 255.0, 19.0 / 255.0, s.dim))
		var projection: = world_projection()
		if projection.is_empty():
			return
		draw_set_transform(projection.origin, 0.0, Vector2.ONE * projection.scale)
	_ellipse(Vector2(560, 409), Vector2(58.0 - s.lift * 0.5, 11), Color("07140c66"))
	_glow(Vector2(560, 340), 180.0 + 40.0 * s.pulse, s.glow)
	var t: = time * 1000.0
	if t > 800.0 and t < 5700.0:
		var strength: = _ease((t - 800.0) / 1000.0) * (1.0 - _ease((t - 5100.0) / 500.0))
		for m in _motes:
			var progress: = fmod((t - 800.0) / 1900.0 + m.p, 1.0)
			var r: float = m.r * (1.0 - progress)
			var angle: float = m.a + progress * 1.5
			_star(Vector2(560.0 + cos(angle) * r, 340.0 + sin(angle) * r * 0.5 - 35.0 * progress), m.size, sin(progress * PI) * strength)
	if s.mix < 1.0:
		_sprite(0, s.y, s.size, s.white, 1.0 - s.mix)
	if s.mix > 0.0:
		_sprite(1, s.y, s.size, s.white, s.mix)
	if t >= 5450.0 and t < 6500.0:
		var k: = clampf((t - 5450.0) / 1050.0, 0.0, 1.0)
		_glow(Vector2(560, 330), 70.0 + _ease(k) * 330.0, sin(k * PI) * 0.8)
	if t >= 5700.0 and t < 7200.0:
		var k: = (t - 5700.0) / 1500.0
		var col: = Color("e6efb4")
		col.a = (1.0 - k) * 0.65
		_ellipse(Vector2(560, 406), Vector2(70.0 + _ease(k) * 260.0, 14.0 + _ease(k) * 55.0), col, true)
		for i in 22:
			var a: = i / 22.0 * TAU + 0.2
			var r: = 65.0 + _ease(k) * (100.0 + (i % 3) * 32.0)
			_star(Vector2(560.0 + cos(a) * r, 335.0 + sin(a) * r * 0.65 + k * 25.0), (i % 3 + 2) * (1.0 - k), sin(PI * sqrt(k)))
	for m in _motes.slice(0, 12):
		_star(Vector2(560.0 + cos(m.a) * m.r * 1.5, 290.0 + sin(m.a) * 100.0 + sin(t / 1600.0 + m.p * 6.0) * 10.0), 1.5, 0.2 + 0.15 * sin(t / 900.0 + m.p * 6.0))


func _sprite(index: int, y: float, edge: float, white: float, alpha: float) -> void :
	var rect: = Rect2(560.0 - edge * 0.5, y - edge, edge, edge)
	draw_texture_rect(_textures[index], rect, false, Color(1, 1, 1, alpha))
	draw_texture_rect(_whites[index], rect, false, Color(1, 1, 1, alpha * white))


func _glow(center: Vector2, radius: float, alpha: float) -> void :
	if alpha > 0.0:
		draw_texture_rect(GLOW, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, Color(1, 1, 1, alpha))


func _ellipse(center: Vector2, radii: Vector2, color: Color, outline: = false) -> void :
	var points: = PackedVector2Array()
	for i in 257:
		var a: = i / 256.0 * TAU
		points.append(center + Vector2(cos(a), sin(a)) * radii)
	if outline:
		draw_polyline(points, color, 2.0, true)
	else:
		draw_colored_polygon(points, color)


func _star(center: Vector2, edge: float, alpha: float) -> void :
	var points: = PackedVector2Array()
	for p in [Vector2(0, -1), Vector2(0.22, -0.22), Vector2(1, 0), Vector2(0.22, 0.22), Vector2(0, 1), Vector2(-0.22, 0.22), Vector2(-1, 0), Vector2(-0.22, -0.22)]:
		points.append(center + p * edge)
	var col: = Color("fffbd1")
	col.a = alpha
	draw_colored_polygon(points, col)
