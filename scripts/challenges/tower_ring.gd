extends Node3D

signal transition_finished
signal state_changed(state: String)
const RoomScript: = preload("res://scripts/room.gd")
const BuoyScript: = preload("res://scripts/world/buoy.gd")
const GrassScript: = preload("res://scripts/tall_grass.gd")
const PropScript: = preload("res://scripts/interiors/prop_model.gd")
const PRESETS: = {"neutral": "TOWER COURT", "water": "SAILOR — TIDAL BASIN", "rock": "HIKER — STONE QUARRY", "grass": "BUG CATCHER — FOREST GARDEN"}
const COLORS: = {"neutral": Color(0.88, 0.72, 0.42), "water": Color(0.25, 0.8, 0.95), "rock": Color(1.0, 0.64, 0.27), "grass": Color(0.55, 0.87, 0.49)}
const DURATION: = 7.2

const WATER_LEVEL: = -0.25
const POOLS: = [Rect2(-6.65, -4.65, 13.3, 9.3)]
const GRASS_PATCHES: = [Rect2(-5.9, -3.9, 4.5, 3.1), Rect2(1.4, 0.8, 4.5, 3.1)]
const PAD_SIZE: = Vector2(4.0, 3.0)


const PAD_SPOTS: = [Vector2(-4.4, 0), Vector2(1.0, -2.6), Vector2(1.0, 2.6)]
@export var reduced_motion: = false



@export var cam_area: = Vector2.ZERO
var state: = "idle"
var preset: = "neutral"
var running: = false
var elapsed: = 0.0
var duration: = DURATION
var platform: Node3D
var doors: Array[Node3D] = []
var clamps: Array[Node3D] = []
var lamps: Array[MeshInstance3D] = []
var pistons: Array[MeshInstance3D] = []
var buoys: Array[Node3D] = []
var safety: StaticBody3D
var well_light: OmniLight3D
var steam: CPUParticles3D
var _pending: = "neutral"
var _old_retired: = false
var _timeline_start: = 0.0
var _timeline_end: = DURATION
var _closing_only: = false
var _completed_ok: = false
var _retire_closing_sound: = false
var _cue_mask: = 0
var _camera: Node
var _light_levels: = {}
var _overlay: CanvasLayer
var _caption: Label
var _hint: PkHintBar
var _world_environment: WorldEnvironment
var _environment_before: Environment
var marquee: Label3D
var _hud: CanvasLayer
var _hud_visible: = true
var _bursts: Array[CPUParticles3D] = []
var _prior_cutscene: = false
var _prior_controls: = true
var _player_for_transition: Node3D

func _ready() -> void :
	add_to_group("tower_ring")
	_build_machine()
	_make_overlay()
	reset()

func _material(color: Color, emission: = 0.0) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	if emission > 0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

func _box(parent: Node3D, title: String, at: Vector3, size: Vector3, color: Color, solid: = false, emission: = 0.0) -> MeshInstance3D:
	var m: = MeshInstance3D.new()
	m.name = title
	var mesh: = BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	m.material_override = _material(color, emission)
	m.position = at
	parent.add_child(m)
	if solid:
		var body: = StaticBody3D.new()
		body.collision_layer = 5
		var shape: = CollisionShape3D.new()
		var box: = BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		m.add_child(body)
	return m

func _cylinder(parent: Node3D, title: String, at: Vector3, radius: float, height: float) -> MeshInstance3D:
	var m: = MeshInstance3D.new()
	m.name = title
	var mesh: = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	m.mesh = mesh
	var mat: = _material(Color(0.56, 0.65, 0.7))
	mat.metallic = 0.75
	mat.roughness = 0.23
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m

func _build_machine() -> void :

	_box(self, "ShaftBed", Vector3(0, -4.7, 0), Vector3(14, 0.4, 10), Color(0.055, 0.075, 0.1), true)
	for side in [-1.0, 1.0]:
		_box(self, "ShaftSide", Vector3(side * 7.08, -2.3, 0), Vector3(0.16, 4.6, 10), Color(0.09, 0.14, 0.19))
		_box(self, "ShaftEnd", Vector3(0, -2.3, side * 5.08), Vector3(14.3, 4.6, 0.16), Color(0.09, 0.14, 0.19))
		var door: = Node3D.new()
		door.position.x = side * 3.5
		add_child(door)
		doors.append(door)
		_box(door, "Hatch", Vector3(0, - 0.16, 0), Vector3(7, 0.32, 10), Color(0.3, 0.39, 0.44), true)
		for z in [-4.0, -2.0, 0.0, 2.0, 4.0]:
			_box(door, "Seam", Vector3(0, 0.006, z), Vector3(6.8, 0.012, 0.025), Color(0.13, 0.22, 0.28))
		_box(door, "BrassEdge", Vector3( - side * 3.46, 0.015, 0), Vector3(0.06, 0.025, 9.8), Color(0.85, 0.69, 0.38), false, 1)

		_box(self, "Pocket", Vector3(side * 10.6, 0.03, 0), Vector3(7.2, 0.06, 10.4), Color(0.1, 0.18, 0.25))
		for row in [-1, 0, 1]:
			_box(self, "ServicePanel", Vector3(side * 10.6, 0.07, row * 3.3), Vector3(5.8, 0.08, 2.8), Color(0.19, 0.29, 0.37))
			for slot in 7:
				_box(self, "Vent", Vector3(side * 10.6, 0.116, row * 3.3 + (slot - 3) * 0.16), Vector3(3.5, 0.012, 0.045), Color(0.08, 0.14, 0.19))
			for end in [-1.0, 1.0]:
				_cylinder(self, "PanelBolt", Vector3(side * 10.6 + end * 2.65, 0.124, row * 3.3 + 1.16), 0.045, 0.025)
		for z in [-4.5, -1.5, 1.5, 4.5]:
			_box(self, "GuideHousing", Vector3(side * 7.2, - 0.15, z), Vector3(0.4, 0.3, 0.7), Color(0.15, 0.24, 0.31))
		for z in [-4.4, 4.4]:
			_box(self, "Guide", Vector3(side * 6.6, -2.2, z), Vector3(0.24, 4.4, 0.24), Color(0.42, 0.47, 0.5))
			var piston: = _cylinder(self, "Piston", Vector3(side * 6.6, -4.3, z), 0.16, 0.3)
			pistons.append(piston)
			var clamp_node: = Node3D.new()
			clamp_node.position = Vector3(side * 7.0, 0.15, z)
			add_child(clamp_node)
			_box(clamp_node, "Lock", Vector3.ZERO, Vector3(0.5, 0.22, 0.7), Color(0.85, 0.69, 0.38))
			clamps.append(clamp_node)
	for z in [-5.15, 5.15]:
		_box(self, "RimBase", Vector3(0, - 0.06, z), Vector3(14.4, 0.12, 0.28), Color(0.1, 0.19, 0.26))
		_box(self, "Rim", Vector3(0, 0.0, z), Vector3(14.4, 0.014, 0.06), Color(0.71, 0.62, 0.44))
		for i in 14:
			lamps.append(_box(self, "RimLamp", Vector3(-6.6 + i * 1.02, 0.012, z), Vector3(0.58, 0.02, 0.065), COLORS.neutral, false, 1.5))
		for i in 28:
			var stripe: = _box(self, "SafetyMark", Vector3(-6.85 + i * 0.5, 0.013, z + signf(z) * 0.18), Vector3(0.22, 0.012, 0.14), Color(0.7, 0.57, 0.31))
			stripe.rotation.y = - 0.35
	marquee = Label3D.new()
	marquee.text = "BATTLE TOWER"
	marquee.font_size = 48
	marquee.pixel_size = 0.008
	marquee.position = Vector3(0, 0.45, -5.6)
	marquee.modulate = Color(0.79, 0.86, 0.88)
	marquee.outline_size = 6
	add_child(marquee)
	safety = StaticBody3D.new()
	safety.name = "AccessBarrier"
	safety.collision_layer = 1
	add_child(safety)
	for spec in [[Vector3(0, 1.5, -5.4), Vector3(14.8, 3, 0.3)], [Vector3(0, 1.5, 5.4), Vector3(14.8, 3, 0.3)], [Vector3(-7.4, 1.5, 0), Vector3(0.3, 3, 11)], [Vector3(7.4, 1.5, 0), Vector3(0.3, 3, 11)]]:
		var shape: = CollisionShape3D.new()
		var box: = BoxShape3D.new()
		box.size = spec[1]
		shape.shape = box
		shape.position = spec[0]
		safety.add_child(shape)
	well_light = OmniLight3D.new()
	well_light.position = Vector3(0, -1.5, 0)
	well_light.omni_range = 14
	well_light.light_energy = 0
	add_child(well_light)
	steam = CPUParticles3D.new()
	steam.name = "HydraulicSteam"
	steam.amount = 42
	steam.lifetime = 0.85
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	steam.emission_box_extents = Vector3(6.5, 0.02, 4.3)
	steam.initial_velocity_min = 0.4
	steam.initial_velocity_max = 1.1
	steam.direction = Vector3.UP
	steam.spread = 20
	steam.gravity = Vector3(0.1, 0.12, 0.0)
	steam.scale_amount_min = 0.12
	steam.scale_amount_max = 0.55
	var quad: = QuadMesh.new()
	quad.size = Vector2(0.65, 0.65)
	var mat: = _material(Color(0.72, 0.82, 0.85, 0.16))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var gradient: = Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.0))
	gradient.add_point(0.18, Color(1, 1, 1, 0.4))
	gradient.set_color(1, Color(1, 1, 1, 0))
	steam.color_ramp = gradient

	var texture: = GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	var radial: = Gradient.new()
	radial.set_color(0, Color.WHITE)
	radial.set_color(1, Color(1, 1, 1, 0))
	texture.gradient = radial
	mat.albedo_texture = texture
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	steam.mesh = quad
	steam.emitting = false
	add_child(steam)

func _make_overlay() -> void :
	_overlay = CanvasLayer.new()
	_overlay.layer = 29
	add_child(_overlay)
	var root: = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.theme()
	_overlay.add_child(root)
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_caption.position.y = 42
	_caption.add_theme_font_size_override("font_size", 26)
	_caption.add_theme_color_override("font_color", Color(0.94, 0.97, 1))
	_caption.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.12))
	_caption.add_theme_constant_override("outline_size", 6)
	root.add_child(_caption)
	var skip: = Button.new()
	skip.text = "SKIP"
	skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -128
	skip.offset_top = -70
	skip.offset_right = -28
	skip.offset_bottom = -28
	skip.pressed.connect(skip_transition)
	root.add_child(skip)
	_hint = PkHintBar.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.position = Vector2(28, -64)
	root.add_child(_hint)
	_hint.set_hints([["pk_back", "Skip transformation"]])
	_overlay.hide()

func _clear_platform() -> void :
	if is_instance_valid(platform):
		platform.free()
	platform = null
	buoys.clear()

func _build_platform(id: String) -> void :
	_clear_platform()
	platform = Node3D.new()
	platform.name = "ArenaPlatform"
	platform.position.y = -4.2
	add_child(platform)
	var helper: = RoomScript.new()
	var slabs: Array = [Rect2(-7, -5, 14, 10)]
	if id == "water":
		for pool in POOLS:
			slabs = helper._subtract(slabs, pool)
	for r: Rect2 in slabs:
		var tile: = _box(platform, "Deck", Vector3(r.get_center().x, - 0.22, r.get_center().y), Vector3(r.size.x, 0.44, r.size.y), Color(0.32, 0.44, 0.53), true)
		if id in ["rock", "grass"]:
			var terrain: = ShaderMaterial.new()
			terrain.shader = load("res://shaders/tower_ground.gdshader")
			terrain.set_shader_parameter("rock_tex", load("res://assets/textures/interior/rock/rock_ground_02_diff_1k.jpg"))
			terrain.set_shader_parameter("grass_tex", load("res://assets/textures/ground_grass.png"))
			terrain.set_shader_parameter("forest", id == "grass")
			tile.material_override = terrain
		else:
			tile.material_override = helper._mat(load("res://assets/textures/interior/floor_gym.png"), Color(0.59, 0.7, 0.76))
	if id == "neutral":

		for x in [-6.75, 6.75]:
			_box(platform, "CourtEdge", Vector3(x, 0.012, 0), Vector3(0.045, 0.014, 9.5), Color(0.72, 0.76, 0.72))
		_box(platform, "CentreLine", Vector3(0, 0.012, 0), Vector3(0.025, 0.014, 9.5), Color(0.72, 0.76, 0.72))
		for x in [-5.0, 5.0]:
			_box(platform, "StartMark", Vector3(x, 0.013, 0), Vector3(0.8, 0.015, 0.045), Color(0.84, 0.72, 0.47))
		var circle: = MeshInstance3D.new()
		var ring_mesh: = TorusMesh.new()
		ring_mesh.inner_radius = 0.65
		ring_mesh.outer_radius = 0.68
		ring_mesh.rings = 48
		ring_mesh.ring_segments = 6
		circle.mesh = ring_mesh
		circle.material_override = _material(Color(0.72, 0.76, 0.72))
		circle.position.y = 0.02
		circle.scale.y = 0.15
		platform.add_child(circle)
	_box(platform, "Chassis", Vector3(0, - 0.67, 0), Vector3(13.9, 0.5, 9.9), Color(0.12, 0.2, 0.26))
	for side in [-1.0, 1.0]:
		_box(platform, "PlatformTrim", Vector3(side * 6.96, - 0.15, 0), Vector3(0.08, 0.22, 10), COLORS[id], false, 0.6)
	if id == "water":
		helper.water.assign(POOLS)
		for spot in PAD_SPOTS:
			helper.water_gaps.append(Rect2(spot - PAD_SIZE * 0.5 - Vector2(0.3, 0.3), PAD_SIZE + Vector2(0.6, 0.6)))

		helper._pools(platform, WATER_LEVEL, WATER_LEVEL - 0.02)
		for child in platform.get_children():
			if child is MeshInstance3D and child.material_override is ShaderMaterial and child.material_override.shader == RoomScript.WATER_MAT.shader:
				var center: Vector2 = child.get_instance_shader_parameter("centre")
				child.set_instance_shader_parameter("centre", center + Vector2(global_position.x, global_position.z))

		for side in [-1.0, 1.0]:
			_box(platform, "BasinWall", Vector3(side * 6.69, WATER_LEVEL * 0.5, 0), Vector3(0.08, - WATER_LEVEL, 9.3), Color(0.12, 0.26, 0.34))
			_box(platform, "BasinWall", Vector3(0, WATER_LEVEL * 0.5, side * 4.69), Vector3(13.45, - WATER_LEVEL, 0.08), Color(0.12, 0.26, 0.34))
		for i in PAD_SPOTS.size():
			var spot: Vector2 = PAD_SPOTS[i]
			var b: = BuoyScript.new()
			b.deck_size = PAD_SIZE
			b.position = Vector3(spot.x, WATER_LEVEL - 0.11, spot.y)
			b.phase = i * 2.3
			b.sync_to_physics = false
			platform.add_child(b)
			b.set_physics_process(false)
			b.remove_from_group("water_platform")
			b.collision_layer = 0
			buoys.append(b)
	elif id == "grass":
		_add_leaf_litter()
		for p in GRASS_PATCHES:
			_box(platform, "GardenCassette", Vector3(p.get_center().x, - 0.015, p.get_center().y), Vector3(p.size.x + 0.14, 0.03, p.size.y + 0.14), Color(0.16, 0.26, 0.25))
			var grass: = GrassScript.new()
			grass.encounters_enabled = false
			grass.collapse_in_battle = false
			grass.size = p.size
			grass.position = Vector3(p.get_center().x, 0, p.get_center().y)
			platform.add_child(grass)
			grass.remove_from_group("tall_grass")
	elif id == "rock":
		for i in 2:
			var at: = Vector3(-3.8, 0, -1.9) if i == 0 else Vector3(3.1, 0, 2)
			for j in 4:
				var rock: = PropScript.new()
				rock.model = ["nature/rock_tallA", "nature/rock_tallB", "nature/rock_smallB", "nature/rock_smallD"][j]
				rock.model_scale = [2.2, 1.25, 0.7, 0.45][j]
				rock.rot = 35 + i * 105 + j * 50
				rock.collide = j < 2
				rock.position = at + Vector3(j * 0.7, 0, j * 0.25)
				platform.add_child(rock)
	helper.free()
	_set_solids(platform, false)

func _add_leaf_litter() -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = 9040
	for sheet in 3:
		var leaves: = MultiMeshInstance3D.new()
		leaves.name = "ForestLeafLitter"
		var mesh: = QuadMesh.new()
		mesh.size = Vector2(0.16, 0.25)
		var mat: = StandardMaterial3D.new()
		mat.albedo_texture = load("res://assets/textures/fx/leaf_green_%d.png" % sheet)
		mat.albedo_color = [Color(0.65, 0.69, 0.32), Color(0.76, 0.65, 0.34), Color(0.49, 0.65, 0.3)][sheet]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.roughness = 1.0
		mesh.material = mat
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = 90
		for i in mm.instance_count:
			var basis: = Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, - PI / 2)
			var at: = Vector3(rng.randf_range(-6.7, 6.7), 0.018, rng.randf_range(-4.7, 4.7))
			mm.set_instance_transform(i, Transform3D(basis, at))
		leaves.multimesh = mm
		leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		platform.add_child(leaves)

func _set_solids(node: Node, on: bool) -> void :
	if node is CollisionObject3D:
		if not node.has_meta("ring_layer"):
			node.set_meta("ring_layer", node.collision_layer)
		node.collision_layer = int(node.get_meta("ring_layer")) if on else 0
	for child in node.get_children():
		_set_solids(child, on)

func _activate() -> void :
	_set_solids(platform, true)
	for b in buoys:
		b.water_y = global_position.y + WATER_LEVEL
		b.rebase()
		b.sync_to_physics = true
		b.reset_physics_interpolation()
		if not reduced_motion:
			b.landed(0.2)
		b.collision_layer = b.LAYERS
		b.add_to_group("water_platform")
		b.set_physics_process(true)
	for child in platform.get_children():
		if child.get_script() == GrassScript:
			child.add_to_group("tall_grass")
	if preset == "water":
		add_to_group("water_source")
	var room: = get_parent()
	if preset in ["rock", "grass"]:
		room.set_meta("field", "rock" if preset == "rock" else "tall_grass")
	else:
		room.remove_meta("field")
	Transitions.invalidate_water_sources()

func _deactivate() -> void :
	remove_from_group("water_source")
	Transitions.invalidate_water_sources()
	get_parent().remove_meta("field")
	if is_instance_valid(platform):
		_set_solids(platform, false)
		for child in platform.get_children():
			if child.is_in_group("tall_grass"):
				child.remove_from_group("tall_grass")
	for b in buoys:
		b.set_physics_process(false)
		b.remove_from_group("water_platform")

func water_rects() -> Array:
	var out: Array = []
	if state != "ready" or preset != "water":
		return out
	for r in POOLS:
		out.append(Rect2(r.position + Vector2(global_position.x, global_position.z), r.size))
	return out

func water_banks() -> Array:
	var out: Array = []
	for r in water_rects():
		out.append_array(Water.bank_strips(r, RoomScript.CAVE_SHORES))
	return out

func water_levels() -> Array:
	var out: Array = []
	for r in water_rects():
		out.append({"rect": r, "level": global_position.y + WATER_LEVEL})
	return out

func _occupied() -> bool:

	var bodies: Array = Game.companions.values()
	for group in ["player", "wild", "npc"]:
		bodies.append_array(get_tree().get_nodes_in_group(group))
	for body in bodies:
		if is_instance_valid(body) and body is Node3D and body.is_inside_tree():
			var p: = to_local(body.global_position)
			if absf(p.x) < 7.8 and absf(p.z) < 5.8:
				return true
	return false


func deploy(id: String, quick: = false) -> bool:
	return await _transition(id, quick, false)

func retract(quick: = false) -> bool:
	if not is_instance_valid(platform) and not running:
		return true
	return await _transition("neutral", quick, true)

func _transition(id: String, quick: bool, closing: bool) -> bool:
	if running or not PRESETS.has(id) or Battle.in_battle or _occupied():
		return false
	_pending = id
	_closing_only = closing
	_completed_ok = false
	_prior_cutscene = Game.cutscene
	Game.cutscene = true
	_hud = Dialogue.hud() as CanvasLayer
	if _hud != null:
		_hud_visible = _hud.visible
		_hud.hide()
	var p: = Game.get_player()
	_player_for_transition = p
	_prior_controls = p.controls_enabled if p != null else true
	if p != null:
		p.controls_enabled = false
	elapsed = -1.6 if is_instance_valid(platform) else 0.0
	_timeline_start = elapsed
	_timeline_end = 0.0 if closing else DURATION
	duration = 0.5 if reduced_motion else ((0.7 if closing else 2.4) if quick else _timeline_end - elapsed)
	_old_retired = not is_instance_valid(platform)
	_cue_mask = 0
	_retire_closing_sound = false
	_deactivate()
	if elapsed < 0:
		Audio.start_loop(_loop_key("lift"), "sfx/gym/servo", global_position, -14.0)
	Audio.start_loop(_loop_key("power"), "sfx/gym/hum", global_position, -21.0)
	safety.collision_layer = 1
	running = true
	_set_state("sealed")
	_camera = Dialogue.camera_rig()
	if _camera != null and not reduced_motion:
		_camera.focus_fixed(global_position, Battle._fit_cam_dist(cam_area if cam_area != Vector2.ZERO else Vector2(24, 17)))
	_light_levels.clear()
	var scene: = get_tree().current_scene
	if scene != null:
		for env in scene.find_children("*", "WorldEnvironment", true, false):
			_world_environment = env
			_environment_before = env.environment
			if _environment_before != null:
				env.environment = _environment_before.duplicate()
			break
	for light in get_parent().find_children("*", "OmniLight3D", true, false):
		if not is_ancestor_of(light):
			_light_levels[light] = light.light_energy
	_overlay.show()
	if _old_retired:
		preset = _pending
		_build_platform(preset)
	await transition_finished
	return _completed_ok

func _set_state(value: String) -> void :
	if state != value:
		state = value
		state_changed.emit(value)

func _process(delta: float) -> void :
	if not running:
		return
	elapsed += delta * (_timeline_end - _timeline_start) / duration
	if elapsed < 0.0:
		if elapsed >= - 0.7 and not _retire_closing_sound:
			_retire_closing_sound = true
			Audio.stop_loop(_loop_key("lift"), 0.15)
			Audio.start_loop(_loop_key("slide"), "sfx/moves/rumble", global_position, -20.0)
			Audio.play_at("sfx/gym/servo", global_position, -10.0, 0.8)
		var down: = clampf((elapsed + 1.6) / 0.9, 0, 1)
		platform.position.y = -4.2 * smoothstep(0, 1, down)
		_doors(1.0 - smoothstep( - 0.7, 0, elapsed))
		_caption.text = "RETRACTING ARENA" if elapsed < - 0.7 else "SEALING THE COURT"
		_set_state("retracting" if elapsed < - 0.7 else "closing")
		return
	if _closing_only:
		_finish_closed()
		return
	if not _old_retired:
		_old_retired = true
		preset = _pending
		_build_platform(preset)
	_pose(minf(elapsed, DURATION))
	if elapsed >= DURATION:
		_finish()

func _doors(amount: float) -> void :
	for i in doors.size():
		var side: = -1.0 if i == 0 else 1.0


		doors[i].position = Vector3(side * (3.5 + smoothstep(0.12, 1, amount) * 7.05), - 0.42 * smoothstep(0, 0.12, amount), 0)

func _pose(t: float) -> void :
	var opening: = smoothstep(1.3, 2.8, t)
	var rise: = smoothstep(2.8, 5.7, t)
	var locking: = smoothstep(5.7, 6.35, t)
	_doors(opening)
	platform.position.y = -4.2 * (1.0 - rise) + sin(locking * PI) * 0.035
	for i in clamps.size():
		var c: = clamps[i]
		var side: = -1.0 if i < 2 else 1.0
		c.position.x = side * (7.0 + smoothstep(0.7, 1.3, t) * (1 - locking) * 0.38)
	for piston in pistons:
		piston.scale.y = 1 + rise * 13
		piston.position.y = -4.3 + rise * 1.95
	marquee.text = PRESETS[preset]
	if _world_environment != null and is_instance_valid(_world_environment) and _environment_before != null:
		_world_environment.environment.ambient_light_energy = _environment_before.ambient_light_energy * lerpf(1.0, 0.28, sin(clampf(t / DURATION, 0, 1) * PI))
	well_light.light_color = COLORS[preset]
	well_light.light_energy = sin(clampf(t / DURATION, 0, 1) * PI) * 3.0
	for light in _light_levels:
		if is_instance_valid(light):
			light.light_energy = float(_light_levels[light]) * lerpf(1.0, 0.4, sin(clampf(t / DURATION, 0, 1) * PI))
	for i in lamps.size():
		var mat: = lamps[i].material_override as StandardMaterial3D
		mat.albedo_color = COLORS[preset]
		mat.emission = COLORS[preset]
		mat.emission_energy_multiplier = 2.2 if smoothstep(6.1, 7, t) > float(i % 14) / 14 else 0.25
	steam.emitting = t > 1.65 and t < 6.35
	var phase: = "sealed"
	if t >= 6.35:
		phase = "ready"
	elif t >= 5.7:
		phase = "locking"
	elif t >= 2.8:
		phase = "raising"
	elif t >= 1.3:
		phase = "opening"
	_set_state(phase if phase != "ready" else "locking")
	_caption.text = PRESETS[preset] + "\n" + {"sealed": "RELEASING LOCKS", "opening": "OPENING HATCH", "raising": "DEPLOYING ARENA", "locking": "LOCKING PLATFORM", "ready": "ARENA READY"}[phase]
	if _camera != null and not reduced_motion:
		_camera.focus_fixed(global_position + Vector3(0, 0.15, 0), Battle._fit_cam_dist(cam_area if cam_area != Vector2.ZERO else Vector2(23 + rise, 16 + rise)))
	_audio_cues(t)

func _loop_key(id: String) -> String:
	return "tower_ring_%d_%s" % [get_instance_id(), id]

func _burst(center: Vector3, color: Color, seam: = false) -> void :
	var puff: = steam.duplicate() as CPUParticles3D
	puff.name = "PressureRelease"
	puff.one_shot = true
	puff.emitting = false
	puff.amount = 36 if seam else 24
	puff.lifetime = 0.95
	puff.explosiveness = 0.88
	puff.emission_box_extents = Vector3(0.08, 0.04, 4.1) if seam else Vector3(6.3, 0.03, 4.1)
	puff.initial_velocity_min = 1.0
	puff.initial_velocity_max = 2.2
	puff.scale_amount_min = 0.2
	puff.scale_amount_max = 0.65
	puff.color = color
	puff.position = center
	add_child(puff)
	_bursts.append(puff)
	puff.finished.connect( func():
		_bursts.erase(puff)
		puff.queue_free())
	puff.restart()
	puff.emitting = true

func _audio_cues(t: float) -> void :
	if reduced_motion:
		if t >= 6.03 and (_cue_mask & (1 << 9)) == 0:
			_cue_mask |= 1 << 9
			Audio.play_at("sfx/gym/thunk", global_position, -14.0, 0.8)
		return

	var cues: = [0.12, 0.74, 0.99, 1.32, 1.58, 2.8, 4.15, 5.68, 5.9, 6.04, 6.3, 6.55]
	for i in cues.size():
		if t < cues[i] or (_cue_mask & (1 << i)) != 0:
			continue
		_cue_mask |= 1 << i
		match i:
			0:
				Audio.play_at("sfx/gym/light_on", global_position, -16.0, 0.75)
			1, 2:
				var offset: = Vector3(-5 if i == 1 else 5, 0, 0)
				Audio.play_at("sfx/gym/thunk", global_position + offset, -10.0, 0.82 if i == 1 else 0.72, true)
				_burst(Vector3(0, 0.08, 0), Color(0.82, 0.9, 0.94, 0.85), true)
				Audio.play_at("sfx/moves/launch_wind", global_position, -17.0, 0.6, true)
			3:
				Audio.play_at("sfx/gym/servo", global_position, -8.0, 0.7)
			4:
				Audio.start_loop(_loop_key("slide"), "sfx/moves/rumble", global_position, -22.0)
			5:
				Audio.stop_loop(_loop_key("slide"), 0.15)
				Audio.start_loop(_loop_key("lift"), "sfx/gym/servo", global_position, -14.0)
				Audio.play_at("sfx/gym/thunk", global_position, -17.0, 0.55)
			6:
				Audio.play_at("sfx/moves/rumble", global_position, -21.0, 0.6)
			7:
				Audio.stop_loop(_loop_key("lift"), 0.25)
				Audio.play_at("sfx/gym/servo", global_position, -12.0, 0.55, true)
			8:
				Audio.play_at("sfx/gym/thunk", global_position + Vector3(-6, 0, 0), -12.0, 0.85, true)
			9:
				Audio.play_at("sfx/gym/thunk", global_position, -3.0, 0.6, true)
				Audio.play_at("sfx/moves/rumble", global_position, -10.0, 0.65, true)
				_burst(Vector3(0, 0.05, 0), Color(0.76, 0.69, 0.55, 0.7) if preset == "rock" else Color(0.79, 0.9, 0.93, 0.6))
				if _camera != null and not reduced_motion:
					_camera.shake(0.065, 0.22)
			10:
				var slot: String = {"water": "sfx/world/splash_out", "rock": "sfx/world/ledge_land", "grass": "sfx/world/grass_rustle", "neutral": "sfx/gym/servo"}[preset]
				Audio.play_at(slot, global_position, -8.0, 0.8)
			11:
				Audio.play_at("sfx/gym/light_on", global_position, -10.0, 1.1, true)

func _input(event: InputEvent) -> void :
	if running and event.is_action_pressed("pk_back"):
		get_viewport().set_input_as_handled()
		skip_transition()

func skip_transition() -> void :
	if not running:
		return
	if _closing_only:
		_finish_closed()
		return
	if not _old_retired:
		_old_retired = true
		preset = _pending
		_build_platform(preset)
	_cue_mask = (1 << 12) - 1
	_pose(DURATION)
	_finish()

func _finish_closed() -> void :
	_clear_platform()
	_doors(0)
	preset = "neutral"
	marquee.text = "BATTLE TOWER"
	steam.emitting = false
	well_light.light_energy = 0
	safety.collision_layer = 0
	_set_state("idle")
	for lamp in lamps:
		(lamp.material_override as StandardMaterial3D).emission_energy_multiplier = 0.25
	running = false
	_completed_ok = true
	Audio.play_at("sfx/gym/thunk", global_position, -10.0, 0.75)
	_restore_presentation()
	transition_finished.emit()

func _finish() -> void :
	platform.position.y = 0
	_doors(1)
	steam.emitting = false
	well_light.light_energy = 0
	_set_state("ready")
	_completed_ok = true
	_activate()
	safety.collision_layer = 0
	running = false
	_restore_presentation()
	transition_finished.emit()

func _restore_presentation() -> void :
	if _world_environment != null and is_instance_valid(_world_environment):
		_world_environment.environment = _environment_before
	_world_environment = null
	_environment_before = null
	for id in ["power", "slide", "lift"]:
		Audio.stop_loop(_loop_key(id), 0.15)
	if _hud != null and is_instance_valid(_hud):
		_hud.visible = _hud_visible
	_hud = null
	if is_instance_valid(_overlay):
		_overlay.hide()
	for light in _light_levels:
		if is_instance_valid(light):
			light.light_energy = _light_levels[light]
	_light_levels.clear()


	if is_instance_valid(_camera) and is_instance_valid(_player_for_transition) and cam_area == Vector2.ZERO:
		_camera.focus_follow(_player_for_transition)
	_camera = null
	Game.cutscene = _prior_cutscene
	if is_instance_valid(_player_for_transition):
		_player_for_transition.controls_enabled = _prior_controls
	_player_for_transition = null


func reset() -> void :
	var was_running: = running
	_completed_ok = false
	_deactivate()
	_clear_platform()
	for puff in _bursts:
		if is_instance_valid(puff):
			puff.queue_free()
	_bursts.clear()
	_doors(0)
	for c in clamps:
		c.position.x = signf(c.position.x) * 7
	safety.collision_layer = 0
	steam.emitting = false
	well_light.light_energy = 0
	preset = "neutral"
	marquee.text = "BATTLE TOWER"
	_set_state("idle")
	running = false
	if was_running:
		_restore_presentation()
		transition_finished.emit()

func _exit_tree() -> void :
	if running:
		running = false
		_completed_ok = false
		_restore_presentation()
		transition_finished.emit()
