extends Node3D



signal phase_changed(phase: int)
signal arena_revealed

@export var story_enabled: = true
var director: Node
var preview_layer: CanvasLayer
var blue: Sprite3D
var green: Sprite3D
var giovanni: Sprite3D

enum Phase{SEALED, RELEASE, DISCHARGE, EXPLOSION, RUINED}
const SPECIES: = ["Articuno", "Zapdos", "Moltres"]
const COLORS: = [Color(0.25, 0.78, 1.0), Color(1.0, 0.8, 0.08), Color(1.0, 0.22, 0.035)]
const RELEASE_END: = 2.0
const DISCHARGE_END: = 4.4
const SWAP_TIME: = 4.7
const REVEAL_END: = 6.8
const SpriteLook: = preload("res://scripts/sprite_look.gd")
const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")
const Aura: = preload("res://scripts/world/legendary_aura.gd")
const SilphMaterials: = preload("res://scripts/interiors/silph_materials.gd")
const Prop: = preload("res://scripts/interiors/prop_model.gd")

var phase: = Phase.SEALED
var elapsed: = 0.0
var intact: Node3D
var destroyed: Node3D
var glass: Node3D
var enemies: Node3D
var effects: Node3D
var birds: Array[Sprite3D] = []
var bird_looks: Array[Dictionary] = []
var tube_lights: Array[OmniLight3D] = []
var beam_segments: Array[MeshInstance3D] = []
var debris: Array[MeshInstance3D] = []
var player: CharacterBody3D
var camera: Camera3D

const GAME_CAMERA_OFFSET: = Vector3(0, 6.359, 10.177)
const AIM_CLOSE: = Vector3(0, 0.6, 5.5)
const CAMERA_CLOSE: = AIM_CLOSE + GAME_CAMERA_OFFSET
const CAMERA_WIDE: = Vector3(0, 14, 19)
const AIM_WIDE: = Vector3(0, 2, -3)
var camera_home: = CAMERA_CLOSE
var skyline: Node3D
var environment: Environment
var floor_material: ShaderMaterial
var city_backdrop: MeshInstance3D
var flash: ColorRect
var caption: Label
var _anim_clock: = 0.0
var _swapped: = false
var _release_camera_from: = CAMERA_CLOSE
var _release_focus_from: = AIM_CLOSE
var _release_fov_from: = 35.0
var _rng: = RandomNumberGenerator.new()

func _ready() -> void :
	_rng.seed = 144145146
	_environment()
	_build_floor()
	_build_lab()
	_build_ruins()
	_build_cast()
	_build_effects()
	_hud()
	reset()
	for arg in OS.get_cmdline_user_args():
		if arg == "--preview" or arg.begins_with("--shots="):
			story_enabled = false
	if story_enabled:
		preview_layer.hide()
		director = preload("res://scripts/story/silph_finale.gd").new()
		director.name = "Finale"
		add_child(director)
	_capture_if_requested()

func _group_node(node_name: String) -> Node3D:
	var node: = Node3D.new()
	node.name = node_name
	add_child(node)
	return node

func _material(color: Color, glow: = 0.0) -> StandardMaterial3D:
	var material: = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.58
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = Color(color, 1.0)
		material.emission_energy_multiplier = glow
	return material

func _structure(color: Color, kind: int) -> ShaderMaterial:
	return SilphMaterials.make(color, kind)

func _structure_bounds(instance: MeshInstance3D) -> void :
	SilphMaterials.bind_bounds(instance)

func _surface(texture_path: String, tint: = Color.WHITE) -> ShaderMaterial:
	var material: = ShaderMaterial.new()
	material.shader = preload("res://shaders/interior_surface.gdshader")
	material.set_shader_parameter("albedo_tex", load(texture_path))
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("tiles_per_meter", 0.5)
	material.set_shader_parameter("noise_amount", 0.025)
	return material

func _furniture(parent: Node3D, model: String, at: Vector3, yaw: = 0.0, size: = 1.0) -> Node3D:
	var prop: = Prop.new()
	prop.base = "res://assets/models/"
	prop.model = model
	prop.position = at
	prop.rot = yaw
	prop.model_scale = size
	prop.collide = true
	parent.add_child(prop)
	return prop

func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material, collide: = false) -> MeshInstance3D:
	var mesh: = BoxMesh.new()
	mesh.size = size
	var instance: = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	_structure_bounds(instance)
	instance.position = at
	parent.add_child(instance)
	if collide:
		var body: = StaticBody3D.new()
		var shape: = CollisionShape3D.new()
		var box: = BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		instance.add_child(body)
	return instance

func _cylinder(parent: Node3D, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh: = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 48
	var instance: = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	_structure_bounds(instance)
	instance.position = at
	parent.add_child(instance)
	return instance

func _ring(parent: Node3D, at: Vector3, radius: float, material: Material) -> void :
	var mesh: = TorusMesh.new()
	mesh.inner_radius = radius - 0.07
	mesh.outer_radius = radius + 0.07
	mesh.rings = 32
	mesh.ring_segments = 8
	var instance: = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	_structure_bounds(instance)
	instance.position = at
	parent.add_child(instance)

func _environment() -> void :
	var world: = WorldEnvironment.new()
	var env: = Environment.new()
	environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.018, 0.028, 0.042)
	var sky_material: = ShaderMaterial.new()
	sky_material.shader = preload("res://shaders/silph_sky.gdshader")
	env.sky = Sky.new()
	env.sky.sky_material = sky_material
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.6, 0.82)
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.volumetric_fog_density = 0.0
	env.fog_enabled = false

	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 48.0
	env.fog_depth_end = 140.0
	env.fog_depth_curve = 1.3
	env.fog_density = 1.0
	env.fog_light_color = Color(0.2, 0.28, 0.37)
	env.fog_light_energy = 1.0
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.65
	world.environment = env
	add_child(world)
	var moon: = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-40, -25, 0)
	moon.light_color = Color(0.85, 0.9, 1.0)
	moon.light_energy = 0.75
	moon.shadow_enabled = true
	add_child(moon)
	camera = Camera3D.new()
	camera.position = camera_home
	camera.fov = 35
	camera.far = 120
	add_child(camera)
	camera.look_at(AIM_CLOSE)
	camera.current = true

	var city: = _group_node("SaffronSkyline")
	skyline = city
	var facade: = ShaderMaterial.new()
	facade.shader = preload("res://shaders/silph_city.gdshader")

	city_backdrop = MeshInstance3D.new()
	city_backdrop.name = "SaffronPaintedBackdrop"
	var quad: = QuadMesh.new()
	city_backdrop.mesh = quad
	var painting: = StandardMaterial3D.new()
	painting.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	painting.albedo_texture = preload("res://assets/textures/silph/saffron_backdrop.png")
	painting.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	painting.disable_fog = true
	city_backdrop.material_override = painting
	city_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.add_child(city_backdrop)
	_update_city_backdrop()
	_box(city, Vector3(0, -12, 0), Vector3(31.5, 23.2, 25.5), facade).name = "SilphTowerShaft"

func _update_city_backdrop() -> void :
	if city_backdrop == null:
		return
	var view: = get_viewport().get_visible_rect().size
	var aspect: = view.x / maxf(view.y, 1.0)
	var distance: = 90.0
	var height: = 2.0 * distance * tan(deg_to_rad(camera.fov) * 0.5)

	var image_aspect: = 1672.0 / 941.0
	var width: = maxf(height * aspect, height * image_aspect)
	height = width / image_aspect
	(city_backdrop.mesh as QuadMesh).size = Vector2(width, height)
	city_backdrop.global_transform = camera.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, - distance))

func _build_floor() -> void :
	floor_material = ShaderMaterial.new()
	floor_material.shader = preload("res://shaders/silph_floor.gdshader")
	floor_material.set_shader_parameter("floor_tex", preload("res://assets/textures/interior/floor_lab.png"))
	_box(self, Vector3(0, -0.4, 0), Vector3(32, 0.8, 26), floor_material, true).name = "SharedArenaFloor"
	var trim: = _material(Color(0.06, 0.11, 0.15))

	for x in [-16.0, 16.0]:
		_box(self, Vector3(x, 0.25, 0), Vector3(0.4, 0.5, 26), trim, true)
		var guard: = _box(self, Vector3(x, 2, 0), Vector3(0.3, 4, 26), trim, true)
		guard.visible = false
	for z in [-13.0, 13.0]:
		_box(self, Vector3(0, 0.25, z), Vector3(32, 0.5, 0.4), trim, true)
		var guard: = _box(self, Vector3(0, 2, z), Vector3(32, 4, 0.3), trim, true)
		guard.visible = false
	var arena: = Marker3D.new()
	arena.name = "ArenaCenter"
	add_child(arena)

	var inset: = _material(Color(0.055, 0.11, 0.14))
	var guidance: = _material(Color(0.25, 0.55, 0.58), 0.15)
	for x in [-11.8, 11.8]:
		_box(self, Vector3(x, 0.014, 0), Vector3(0.3, 0.02, 18), inset)
		for z in [-7.8, -4.0, 0.0, 4.0, 7.8]:
			_box(self, Vector3(x, 0.029, z), Vector3(0.1, 0.018, 0.6), guidance)



func _build_lab() -> void :
	intact = _group_node("IntactArchitecture")
	glass = _group_node("ContainmentGlass")
	var steel: = _structure(Color(0.16, 0.23, 0.28), 0)
	var panel: = _structure(Color(0.26, 0.34, 0.38), 0)
	var ceramic: = _structure(Color(0.56, 0.64, 0.65), 2)
	var black: = _material(Color(0.018, 0.034, 0.046))
	var light_strip: = _material(Color(0.46, 0.8, 0.85), 0.8)

	_box(intact, Vector3(0, 3.8, -12.3), Vector3(31.2, 7.6, 0.65), steel)
	for x in [-15.5, 15.5]:
		_box(intact, Vector3(x, 3.7, 0), Vector3(0.55, 7.4, 25), panel)
		_box(intact, Vector3(x, 0.65, 0), Vector3(0.75, 1.3, 25), steel)
		for z in [-10.5, -3.5, 3.5, 10.5]:
			_box(intact, Vector3(x * 0.97, 3.7, z), Vector3(0.8, 7.4, 0.9), ceramic)
			_box(intact, Vector3(x * 0.94, 3.7, z + 0.48), Vector3(0.08, 5.4, 0.07), light_strip)
		_box(intact, Vector3(x, 7.5, 0), Vector3(1.0, 0.55, 26), steel)
	_box(intact, Vector3(0, 7.25, -7.4), Vector3(28, 0.75, 2.3), steel)
	_box(intact, Vector3(0, 7.0, -8.55), Vector3(27, 0.09, 0.1), light_strip)
	for x in [-12, -4, 4, 12]:
		_box(intact, Vector3(x, 3.4, -11.85), Vector3(0.3, 6.8, 0.3), ceramic)
	for i in 3:
		var x: float = (i - 1) * 8.0
		var color: Color = COLORS[i]
		_box(intact, Vector3(x, 3.8, -11.9), Vector3(6.6, 5.0, 0.2), black)
		_box(intact, Vector3(x, 1.5, -11.65), Vector3(6.5, 0.2, 0.35), ceramic)

		for dx in [-2.4, -1.2, 1.2, 2.4]:
			_box(intact, Vector3(x + dx, 3.7, -11.65), Vector3(0.18, 3.7, 0.22), panel)
		_box(intact, Vector3(x, 5.6, -11.55), Vector3(3.8, 0.65, 0.18), panel)
		for dx in range(-5, 6):
			_box(intact, Vector3(x + dx * 0.3, 5.6, -11.43), Vector3(0.06, 0.42, 0.04), black)
		_box(intact, Vector3(x, 6.8, -9.5), Vector3(0.6, 0.45, 4.2), ceramic)

		_cylinder(intact, Vector3(x, 0.26, -6), 2.6, 0.52, steel).name = "ContainmentPlatform%d" % i
		_cylinder(intact, Vector3(x, 0.58, -6), 2.35, 0.16, panel)
		_ring(intact, Vector3(x, 0.69, -6), 2.26, _material(Color(color, 1), 0.6))
		_cylinder(intact, Vector3(x, 6.75, -6), 2.55, 0.65, steel)
		_cylinder(intact, Vector3(x, 7.12, -6), 1.85, 0.16, panel)
		_ring(intact, Vector3(x, 6.42, -6), 2.28, light_strip)
		var containment: = ShaderMaterial.new()
		containment.shader = preload("res://shaders/silph_containment.gdshader")
		containment.set_shader_parameter("tint", color.lerp(Color(0.35, 0.65, 0.72), 0.6))
		var shell: = _cylinder(glass, Vector3(x, 3.55, -6), 2.25, 5.7, containment)
		(shell.mesh as CylinderMesh).cap_top = false
		(shell.mesh as CylinderMesh).cap_bottom = false
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var warning: = _material(Color(0.64, 0.46, 0.18))
		for dx in range(-3, 4):
			var stripe: = _box(intact, Vector3(x + dx * 0.43, 0.028, -3.3), Vector3(0.18, 0.018, 0.45), warning)
			stripe.rotation.y = -0.55

		for angle in [PI, 0.0, PI * 1.5]:
			_box(intact, Vector3(x + cos(angle) * 2.28, 3.5, -6 + sin(angle) * 2.28), Vector3(0.12, 5.8, 0.16), ceramic)
		for angle in range(0, 360, 60):
			var a: = deg_to_rad(float(angle))
			_box(intact, Vector3(x + cos(a) * 2.4, 0.28, -6 + sin(a) * 2.4), Vector3(0.18, 0.24, 0.22), ceramic)
		var light: = OmniLight3D.new()
		light.position = Vector3(x, 4.8, -5.4)
		light.light_color = color.lerp(Color(0.65, 0.9, 1), 0.45)
		light.omni_range = 5.5
		light.light_energy = 1.1
		intact.add_child(light)
		tube_lights.append(light)
		var sprite: = Sprite3D.new()
		var look: = PokemonSprites.apply(sprite, SPECIES[i])
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.position = Vector3(x, 1.4, -6)
		add_child(sprite)
		Aura.setup(sprite, SPECIES[i])
		birds.append(sprite)
		bird_looks.append(look)
		var label: = Label3D.new()
		label.text = "0%d / %s" % [i + 1, SPECIES[i].to_upper()]
		label.font_size = 32
		label.pixel_size = 0.008
		label.position = Vector3(x, 6.85, -3.43)
		label.modulate = Color(0.6, 0.8, 0.83)
		intact.add_child(label)

		_furniture(intact, "gym_kit/dp_control_panel", Vector3(x + 2.9, 0, -2.8), 0, 0.65)
	for side in [-1.0, 1.0]:
		for z in [-8.3, -4.8]:
			_furniture(intact, "gym_kit/bw2_machine01", Vector3(side * 13.3, 0, z), - side * 90, 0.9)

		_box(intact, Vector3(side * 14.6, 1.6, 1.2), Vector3(0.8, 3.2, 5), steel)
		for z in [-0.4, 1.2, 2.8]:
			_box(intact, Vector3(side * 14.1, 2.2, z), Vector3(0.06, 0.7, 1.1), _material(Color(0.1, 0.45, 0.54), 0.4))
	var sign: = Label3D.new()
	sign.text = "S I L P H   /   CONTAINMENT DIVISION"
	sign.font_size = 42
	sign.pixel_size = 0.01
	sign.position = Vector3(0, 7.7, -11.85)
	sign.modulate = Color(0.56, 0.73, 0.77)
	intact.add_child(sign)

func _build_ruins() -> void :
	destroyed = _group_node("DestroyedArchitecture")
	var aftermath: = preload("res://scripts/interiors/silph_aftermath.gd").new()
	aftermath.name = "ResidualFires"
	destroyed.add_child(aftermath)
	var concrete: = _structure(Color(0.34, 0.38, 0.4), 1)
	var broken_face: = _structure(Color(0.46, 0.46, 0.42), 3)
	var steel: = _structure(Color(0.16, 0.23, 0.28), 0)

	for side in [-1.0, 1.0]:
		_box(destroyed, Vector3(side * 15.5, 0.65, 0), Vector3(0.65, 1.3, 25), concrete, true)
		for z in [-10.5, -3.5, 3.5, 10.5]:
			var h: = 4.0 if z == -10.5 else 1.4 + _rng.randf_range(0, 1.9)
			_box(destroyed, Vector3(side * 15.05, h * 0.5, z), Vector3(0.8, h, 0.9), concrete, true)
			_box(destroyed, Vector3(side * 15.05, h + 0.05, z), Vector3(0.82, 0.14, 0.92), broken_face)
			for k in 3:
				var rod: = _box(destroyed, Vector3(side * 15.05 + (k - 1) * 0.18, h + 0.32, z), Vector3(0.035, 0.7, 0.035), steel)
				rod.rotation.z = side * 0.15
		var lintel: = _box(destroyed, Vector3(side * 13.8, 3.9, -10.5), Vector3(3.1, 0.35, 0.65), steel)
		lintel.rotation.z = side * 0.18
		var fragment: = MeshInstance3D.new()
		var wall_piece: = PrismMesh.new()
		wall_piece.size = Vector3(2.2, 2.4, 0.8)
		fragment.mesh = wall_piece
		fragment.material_override = concrete
		_structure_bounds(fragment)
		fragment.position = Vector3(side * 14.8, 1.2, -7.7)
		destroyed.add_child(fragment)

		for z in [-9.8, -1.7, 5.7]:
			for k in 7:
				var size: = Vector3(_rng.randf_range(0.6, 1.4), _rng.randf_range(0.3, 0.85), _rng.randf_range(0.5, 1.4))
				var chunk: = MeshInstance3D.new()
				var wedge: = PrismMesh.new()
				wedge.size = size
				chunk.mesh = wedge
				chunk.material_override = concrete if k % 3 else broken_face
				_structure_bounds(chunk)
				chunk.position = Vector3(side * (13.5 + _rng.randf_range(-0.5, 1)), size.y * 0.5, z + _rng.randf_range(-1, 1))
				chunk.rotation.y = _rng.randf_range(0, TAU)
				destroyed.add_child(chunk)

		var fallen: = _box(destroyed, Vector3(side * 14.6, 1.0, -8.6), Vector3(0.28, 2.7, 0.35), steel)
		fallen.rotation.z = side * 0.56

	for x in [-12.0, 12.0]:
		_box(destroyed, Vector3(x, 0.8, -12.25), Vector3(7, 1.6, 0.6), concrete, true)
		_box(destroyed, Vector3(x, 1.65, -12.25), Vector3(7, 0.12, 0.7), broken_face)

	for i in 3:
		var x: float = (i - 1) * 8.0
		for k in 4:
			var piece: = _box(destroyed, Vector3(x + (k - 1.5) * 0.7, 0.09, -9.6), Vector3(0.65, 0.16, 0.3), steel)
			piece.rotation.y = k * 0.35

func _person(parent: Node3D, texture_path: String, at: Vector3, back: = false) -> Sprite3D:
	var sprite: = Sprite3D.new()
	sprite.texture = load(texture_path)
	sprite.hframes = 3
	sprite.vframes = 4
	sprite.frame = 3 * sprite.hframes if back else 0
	sprite.pixel_size = 0.05
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.offset.y = float(sprite.texture.get_height()) / sprite.vframes / 2.0
	sprite.position = at
	SpriteLook.setup(sprite)
	parent.add_child(sprite)
	return sprite

func _build_cast() -> void :
	enemies = _group_node("RocketCommand")
	giovanni = _person(enemies, "res://assets/sprites/npc_giovanni.png", Vector3(0, 0, 1))
	giovanni.name = "Giovanni"
	_person(enemies, "res://assets/sprites/npc_koga.png", Vector3(-4, 0, -0.8)).name = "Koga"
	_person(enemies, "res://assets/sprites/hd2d/NPC_150_Gym_Leader_Lt_Surge.png", Vector3(4, 0, -0.8)).name = "Surge"
	_person(enemies, "res://assets/sprites/npc_sabrina.png", Vector3(0, 0, -2.4)).name = "Sabrina"
	blue = _person(self, "res://assets/sprites/npc_rival.png", Vector3(-2, 0, 5.0), true)
	green = _person(self, "res://assets/sprites/trainer_green.png", Vector3(2, 0, 5.0), true)
	player = load("res://scenes/player.tscn").instantiate() as CharacterBody3D
	player.position = Vector3(0, 0, 5.5)
	add_child(player)

func _build_effects() -> void :
	effects = _group_node("ReleaseEffects")
	for i in 3:
		for k in 12:
			var segment: = _cylinder(effects, Vector3.ZERO, 0.1 if i == 1 else 0.2, 1.0, _material(COLORS[i], 4.0))
			segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			beam_segments.append(segment)
	for k in 30:
		var chunk: = _box(effects, Vector3.ZERO, Vector3(0.25, 0.4, 0.3), _material(Color(0.25, 0.3, 0.34)))
		debris.append(chunk)

func _hud() -> void :
	var layer: = CanvasLayer.new()
	preview_layer = layer
	layer.layer = 50
	add_child(layer)
	caption = Label.new()
	caption.position = Vector2(24, 170)
	caption.add_theme_font_size_override("font_size", 22)
	layer.add_child(caption)
	var help: = Label.new()
	help.text = "SILPH CO. / FINAL FLOOR     SPACE: release   R: reset   1: intact   2: ruined   Arrows: walk"
	help.position = Vector2(24, get_viewport().get_visible_rect().size.y - 38)
	layer.add_child(help)
	flash = ColorRect.new()
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(0.9, 0.97, 1.0, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(flash)

func reset() -> void :
	elapsed = 0.0
	_swapped = false
	phase = Phase.SEALED
	intact.show()
	_set_intact_collision(true)
	glass.show()
	enemies.show()
	destroyed.hide()
	effects.hide()
	floor_material.set_shader_parameter("ruined", 0.0)
	flash.color.a = 0.0
	camera_home = CAMERA_CLOSE
	camera.position = camera_home
	camera.fov = 35
	camera.look_at(AIM_CLOSE)
	skyline.hide()
	environment.background_mode = Environment.BG_COLOR
	environment.fog_enabled = false
	player.position = Vector3(0, 0.05, 5.5)
	player.velocity = Vector3.ZERO
	player.controls_enabled = true
	caption.text = "01 / CONTAINMENT"
	for i in 3:
		birds[i].position = Vector3((i - 1) * 8, 1.4, -6)
		tube_lights[i].light_energy = 1.1
	phase_changed.emit(phase)

func release() -> void :
	if phase != Phase.SEALED:
		return
	elapsed = 0.0
	_release_camera_from = camera.position
	var forward: = - camera.global_basis.z
	_release_focus_from = camera.position + forward * maxf((2.0 - camera.position.y) / minf(forward.y, -0.01), 0.1)
	_release_fov_from = camera.fov
	player.controls_enabled = false
	player.velocity = Vector3.ZERO
	_set_phase(Phase.RELEASE, "02 / CONTAINMENT FAILURE")

func show_ruined() -> void :
	elapsed = REVEAL_END
	_swap_architecture()
	_set_phase(Phase.RUINED, "05 / ROOFTOP ARENA")
	flash.color.a = 0.0
	effects.hide()
	camera_home = CAMERA_WIDE
	camera.position = camera_home
	camera.fov = 42
	camera.look_at(AIM_WIDE)
	player.controls_enabled = true
	for i in 3:
		birds[i].position = Vector3((i - 1) * 8, 2.5, -4.5)
		tube_lights[i].light_energy = 0.8

func _set_phase(next: int, text: String) -> void :
	phase = next
	caption.text = text
	_phase_audio(next)
	phase_changed.emit(phase)

func _set_intact_collision(enabled: bool) -> void :

	for body: CollisionObject3D in intact.find_children("*", "CollisionObject3D", true, false):
		if not body.has_meta("silph_collision"):
			body.set_meta("silph_collision", [body.collision_layer, body.collision_mask])
		var layers: Array = body.get_meta("silph_collision")
		body.collision_layer = int(layers[0]) if enabled else 0
		body.collision_mask = int(layers[1]) if enabled else 0



func _phase_audio(next: int) -> void :
	for i in 3:
		Audio.stop_loop("finale_beam_%d" % i, 0.3 if next == Phase.EXPLOSION else 0.05)
	match next:
		Phase.RELEASE:
			Audio.play("sfx/finale/glass_crack", -2.0, 1.0)
			Audio.play("sfx/moves/rumble", -6.0, 0.8)
			for i in 3:
				get_tree().create_timer(0.25 + i * 0.4).timeout.connect( func():
					if phase == Phase.RELEASE:
						Audio.cry(SPECIES[i], birds[i].position, 0.9, 2.0))
		Phase.DISCHARGE:
			var beams: = ["sfx/finale/ice_beam", "sfx/finale/bolt_beam", "sfx/finale/fire_beam"]
			for i in 3:
				Audio.start_loop("finale_beam_%d" % i, beams[i], birds[i].position, -4.0)
				Audio.cry(SPECIES[i], birds[i].position, 0.8, 3.0)
			Audio.play("sfx/moves/beam_charge", -3.0, 0.7)
			Audio.play("sfx/moves/rumble", -4.0, 0.7)
		Phase.EXPLOSION:
			Audio.play_exact("sfx/finale/roof_boom", 1.0, 1.0)
			Audio.play("sfx/moves/thunder", -3.0, 0.65)
			get_tree().create_timer(0.35).timeout.connect( func(): Audio.play_exact("sfx/finale/debris", -3.0, 1.0))
		Phase.RUINED:
			Audio.stop_loop("roof_wind", 0.1)
			Audio.start_loop("roof_wind", "sfx/moves/gust_jet", null, -26.0)
			get_tree().create_timer(9.0).timeout.connect( func(): Audio.stop_loop("roof_wind", 3.0))
		_:
			Audio.stop_loop("roof_wind", 0.1)


func _swap_architecture() -> void :
	if _swapped:
		return
	_swapped = true
	intact.hide()
	_set_intact_collision(false)
	glass.hide()
	destroyed.show()
	skyline.show()
	environment.background_mode = Environment.BG_SKY
	environment.fog_enabled = true
	floor_material.set_shader_parameter("ruined", 1.0)
	arena_revealed.emit()

func _process(delta: float) -> void :
	_update_city_backdrop()
	_anim_clock += delta
	_animate_birds()
	if phase == Phase.SEALED or phase == Phase.RUINED:
		return
	elapsed += delta
	if phase == Phase.RELEASE and elapsed >= RELEASE_END:
		glass.hide()
		effects.show()
		for i in 3:
			Vfx.burst(birds[i].position + Vector3.UP, COLORS[i], 24, 0.8, 5.0, 0.15)
		_set_phase(Phase.DISCHARGE, "03 / ELEMENTAL OVERLOAD")
	if phase == Phase.DISCHARGE and elapsed >= DISCHARGE_END:
		_set_phase(Phase.EXPLOSION, "04 / STRUCTURAL FAILURE")
		Vfx.shockwave(Vector3(0, 0.2, -3), 18.0, Color(0.8, 0.9, 1.0), 1.0)
	if phase == Phase.EXPLOSION and elapsed >= SWAP_TIME:
		_swap_architecture()
	if elapsed >= REVEAL_END:
		show_ruined()
		return
	_update_release_visuals()
	_update_city_backdrop()

func _animate_birds() -> void :
	for i in birds.size():
		var look: Dictionary = bird_looks[i]
		var pmd: Dictionary = look.get("pmd", {})
		var anim_name: = "Idle"
		if phase != Phase.SEALED:
			anim_name = "Hover" if pmd.has("Hover") else "Walk"
		if birds[i].has_meta("flight_direction") and pmd.has("Fly"):
			anim_name = "Fly"
		if not pmd.has(anim_name):
			continue
		var anim: Dictionary = pmd[anim_name]
		var durations: Array = anim.durations
		var total: = 0.0
		for duration in durations:
			total += float(duration)
		var time: = fmod(_anim_clock, maxf(total, 0.01))
		var frame_index: = 0
		while frame_index < durations.size() - 1 and time >= float(durations[frame_index]):
			time -= float(durations[frame_index])
			frame_index += 1
		var sprite: = birds[i]
		sprite.texture = anim.texture
		sprite.hframes = int(anim.frames)
		sprite.vframes = int(anim.dirs)
		var direction: Vector3 = sprite.get_meta("flight_direction", Vector3.BACK)
		var row: = posmod(int(round(atan2(direction.x, direction.z) / (PI / 4.0))), 8) % sprite.vframes
		sprite.frame = row * sprite.hframes + frame_index
		var anchors: Array = anim.anchor
		if not anchors.is_empty():
			var anchor: Array = anchors[mini(row, anchors.size() - 1)][frame_index]
			sprite.offset = Vector2(float(anim.w) / 2 - float(anchor[0]), float(anchor[1]) - float(anim.h) / 2)

func _update_release_visuals() -> void :
	var lift: = smoothstep(0.4, RELEASE_END + 0.7, elapsed)
	for i in 3:
		birds[i].position = Vector3((i - 1) * 8, lerpf(1.4, 2.5, lift), lerpf(-6.0, -4.5, lift))
		tube_lights[i].light_energy = 2 + 3 * maxf(0, sin(elapsed * 14 + i)) if phase != Phase.EXPLOSION else 0.8
	var beam_on: = phase == Phase.DISCHARGE
	for i in 3:
		var start: = birds[i].position + Vector3.UP * 1.3
		var target: = Vector3((i - 1) * 13.5, 8.0, -10.0)
		for k in 12:
			var segment: = beam_segments[i * 12 + k]
			segment.visible = beam_on
			var a: = start.lerp(target, float(k) / 12)
			var b: = start.lerp(target, float(k + 1) / 12)
			if i == 1:
				a.x += sin(k * 8.1 + floor(elapsed * 16)) * 0.4
				b.x += sin((k + 1) * 8.1 + floor(elapsed * 16)) * 0.4
			else:
				a.x += sin(k * 1.3 + elapsed * 8) * 0.12
				b.x += sin((k + 1) * 1.3 + elapsed * 8) * 0.12
			segment.position = (a + b) * 0.5
			segment.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
			segment.scale = Vector3(1.0, a.distance_to(b), 1.0)
	var blast_time: = maxf(elapsed - DISCHARGE_END, 0.0)
	for k in debris.size():
		var chunk: = debris[k]
		chunk.visible = blast_time > 0
		var angle: = k * 2.39996
		chunk.position = Vector3(cos(angle) * (4 + blast_time * 8), 7 + blast_time * 5 - blast_time * blast_time * 6, -4 + sin(angle) * (4 + blast_time * 7))
		chunk.rotation = Vector3(blast_time * (k + 1), angle, blast_time * 3)
	if phase == Phase.EXPLOSION:
		flash.color.a = smoothstep(DISCHARGE_END, SWAP_TIME, elapsed) if elapsed < SWAP_TIME else 1.0 - smoothstep(SWAP_TIME + 0.2, REVEAL_END, elapsed)
	var shake: = 0.04 if phase == Phase.RELEASE else (0.16 if phase == Phase.DISCHARGE else 0.35 * (1.0 - smoothstep(SWAP_TIME, REVEAL_END, elapsed)))
	var reveal: = smoothstep(SWAP_TIME + 0.2, REVEAL_END, elapsed)
	var pan: = smoothstep(0.0, RELEASE_END, elapsed)
	var close_aim: = _release_focus_from.lerp(AIM_WIDE, pan)
	var staged_position: = AIM_WIDE + GAME_CAMERA_OFFSET * 1.65
	camera_home = _release_camera_from.lerp(staged_position, pan).lerp(CAMERA_WIDE, reveal)
	camera.position = camera_home + Vector3(sin(elapsed * 63), cos(elapsed * 71), 0) * shake
	camera.fov = lerpf(_release_fov_from, 42.0, reveal)
	camera.look_at(close_aim.lerp(AIM_WIDE, reveal))

func _unhandled_key_input(event: InputEvent) -> void :
	if story_enabled:
		return
	if not event.is_pressed() or event.is_echo():
		return
	match event.physical_keycode:
		KEY_SPACE: release()
		KEY_R, KEY_1: reset()
		KEY_2: show_ruined()

func _capture_if_requested() -> void :
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--shots="):
			continue
		var path: = arg.trim_prefix("--shots=")
		DirAccess.make_dir_recursive_absolute(path)
		await get_tree().create_timer(1.0).timeout
		await _shot(path + "/before.png")
		release()
		await get_tree().create_timer(3.1).timeout
		await _shot(path + "/release.png")
		await get_tree().create_timer(4.2).timeout
		await _shot(path + "/after.png")
		get_tree().quit()

func _shot(path: String) -> void :
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
