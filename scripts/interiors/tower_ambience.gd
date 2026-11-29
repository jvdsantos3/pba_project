@tool
extends Node3D




@export var room_size: = Vector2(21.6, 18.0)

@export var spots: = PackedVector3Array()

@export var mote_color: = Color(0.8, 0.74, 1.0)

@export var soul_color: = Color(0.76, 0.88, 1.0)


@export var mist_color: = Color(0.72, 0.68, 0.95)

@export var lit_souls: = 4


@export var mist_clouds: = PackedVector3Array()

var _souls: Array[Node3D] = []
var _phases: Array[float] = []
var _base_y: Array[float] = []

const WILD_FRAME_PAD: = 2.0


func _ready() -> void :

	if not Engine.is_editor_hint():
		var battle: = get_node_or_null("/root/Battle")
		if battle != null:
			battle.wild_frame_pad = WILD_FRAME_PAD
	_build_motes()
	_build_mist()


	var done: = false
	if not Engine.is_editor_hint():
		var game: = get_node_or_null("/root/Game")
		done = game != null and bool(game.flags.get("tower_6f_done", false))
	if not done:
		for i in mist_clouds.size():
			_build_mist_cloud(mist_clouds[i], i)
	_build_souls()


func _exit_tree() -> void :
	if Engine.is_editor_hint():
		return
	var battle: = get_node_or_null("/root/Battle")
	if battle != null:
		battle.wild_frame_pad = battle.FRAME_PAD


func _glow_texture() -> ImageTexture:


	var n: = 32
	var img: = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c: = (n - 1) * 0.5
	for y in n:
		for x in n:
			var d: = clampf(Vector2(x - c, y - c).length() / c, 0.0, 1.0)
			var v: = pow(1.0 - d, 1.5)
			img.set_pixel(x, y, Color(v, v, v, v))
	return ImageTexture.create_from_image(img)


func _build_motes() -> void :
	var p: = GPUParticles3D.new()
	p.name = "Motes"
	p.amount = 160
	p.lifetime = 11.0
	p.preprocess = 11.0
	p.local_coords = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3( - room_size.x, -1, - room_size.y), Vector3(room_size.x * 2.0, 5, room_size.y * 2.0))
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(room_size.x * 0.46, 1.35, room_size.y * 0.46)
	pm.gravity = Vector3(0, 0.012, 0)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.16
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.22
	pm.turbulence_noise_scale = 3.2
	pm.scale_min = 0.6
	pm.scale_max = 1.5
	var fade: = Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.2, 1.0))
	fade.add_point(Vector2(0.8, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	var ct: = CurveTexture.new()
	ct.curve = fade
	pm.alpha_curve = ct
	p.process_material = pm
	var q: = QuadMesh.new()
	q.size = Vector2(0.13, 0.13)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _glow_texture()
	m.albedo_color = Color(mote_color.r, mote_color.g, mote_color.b, 0.85)
	m.emission_enabled = true
	m.emission = mote_color
	m.emission_energy_multiplier = 2.0
	q.material = m
	p.draw_pass_1 = q
	p.position.y = 1.5
	add_child(p)


func _build_mist() -> void :
	var p: = GPUParticles3D.new()
	p.name = "GroundMist"
	p.amount = 96
	p.lifetime = 15.0
	p.preprocess = 15.0
	p.local_coords = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3( - room_size.x, -1, - room_size.y), Vector3(room_size.x * 2.0, 3, room_size.y * 2.0))
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(room_size.x * 0.48, 0.08, room_size.y * 0.48)
	pm.gravity = Vector3(0, 0.004, 0)
	pm.direction = Vector3(1, 0, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.01
	pm.initial_velocity_max = 0.06
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.06
	pm.turbulence_noise_scale = 4.0
	pm.scale_min = 0.9
	pm.scale_max = 2.2
	p.process_material = pm
	var q: = QuadMesh.new()
	q.size = Vector2(3.2, 1.2)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _glow_texture()
	m.albedo_color = Color(mist_color.r, mist_color.g, mist_color.b, 0.18)
	m.no_depth_test = false
	q.material = m
	p.draw_pass_1 = q
	p.position.y = 0.18
	add_child(p)





func _build_mist_cloud(at: Vector3, index: int) -> void :
	var p: = GPUParticles3D.new()
	p.name = "TowerMist" if index == 0 else "TowerMist%d" % (index + 1)



	p.amount = 110
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.local_coords = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 4, 8))
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(2.0, 0.62, 1.5)
	pm.gravity = Vector3(0, 0.02, 0)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.09
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.16
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.65
	pm.scale_max = 1.35
	var fade: = Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.25, 1.0))
	fade.add_point(Vector2(0.75, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	var ct: = CurveTexture.new()
	ct.curve = fade
	pm.alpha_curve = ct
	p.process_material = pm
	var q: = QuadMesh.new()
	q.size = Vector2(0.95, 0.95)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _glow_texture()

	m.albedo_color = Color(0.8, 0.77, 1.0, 0.34)

	m.emission_enabled = true
	m.emission = Color(0.52, 0.45, 0.95)
	m.emission_energy_multiplier = 0.22
	m.no_depth_test = false
	q.material = m
	p.draw_pass_1 = q

	p.position = Vector3(at.x, 0.95, at.z)
	add_child(p)







var _marowak: Sprite3D = null
var _marowak_fx: Node3D = null


func mist_point() -> Vector3:
	return mist_clouds[0] if mist_clouds.size() > 0 else Vector3.ZERO


func _mist_nodes() -> Array:
	return find_children("TowerMist*", "GPUParticles3D", true, false)


func _make_marowak(at: Vector3) -> void :
	if _marowak != null and is_instance_valid(_marowak):
		return
	var tex: Texture2D = load("res://assets/pokemon/marowak/overworld.png")
	if tex == null:
		push_warning("[tower] marowak overworld sheet missing")
		return
	var s: = Sprite3D.new()
	s.name = "TowerMarowak"
	s.texture = tex
	s.hframes = 4
	s.vframes = 4
	s.frame = 0
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	s.pixel_size = 1.15 / 32.0
	s.position = Vector3(at.x, 0.575, at.z)
	s.modulate = Color(0.86, 0.8, 1.0, 0.0)
	add_child(s)
	_marowak = s



func _converge(at: Vector3) -> GPUParticles3D:
	var p: = GPUParticles3D.new()
	p.name = "TowerCondense"
	p.amount = 140
	p.lifetime = 1.4
	p.one_shot = true
	p.explosiveness = 0.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(2.2, 0.9, 1.8)
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.05
	pm.radial_accel_min = -2.2
	pm.radial_accel_max = -1.4
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	var fade: = Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.15, 1.0))
	fade.add_point(Vector2(0.85, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	var ct: = CurveTexture.new()
	ct.curve = fade
	pm.alpha_curve = ct
	p.process_material = pm
	var q: = QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _glow_texture()
	m.albedo_color = Color(0.82, 0.79, 1.0, 0.5)
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(at.x, 0.95, at.z)
	add_child(p)
	p.emitting = true
	return p



func condense() -> void :
	var at: = mist_point()
	_make_marowak(at)
	var fx: = _converge(at)
	_marowak_fx = fx
	for p in _mist_nodes():
		var tw: = create_tween()
		tw.tween_property(p, "amount_ratio", 0.0, 1.2)
	var tw2: = create_tween()
	tw2.tween_property(_marowak, "modulate:a", 1.0, 1.5)
	await tw2.finished
	for p in _mist_nodes():
		p.emitting = false
		p.visible = false



func hide_marowak() -> void :
	if _marowak != null and is_instance_valid(_marowak):
		_marowak.visible = false
	if _marowak_fx != null and is_instance_valid(_marowak_fx):
		_marowak_fx.queue_free()
		_marowak_fx = null



func show_marowak() -> void :
	if _marowak != null and is_instance_valid(_marowak):
		_marowak.visible = true
		_marowak.modulate.a = 1.0



func reform_mist() -> void :
	if _marowak != null and is_instance_valid(_marowak):
		_marowak.queue_free()
		_marowak = null
	for p in _mist_nodes():
		p.visible = true
		p.emitting = true
		var tw: = create_tween()
		tw.tween_property(p, "amount_ratio", 1.0, 0.8)



func disperse() -> void :
	var at: = mist_point()
	if _marowak != null and is_instance_valid(_marowak):
		var tw: = create_tween()
		tw.tween_property(_marowak, "modulate:a", 0.0, 0.7)
		await tw.finished

	for i in 3:
		var fx: = _converge(at + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)))
		var pm: = fx.process_material as ParticleProcessMaterial
		pm.radial_accel_min = 1.0
		pm.radial_accel_max = 2.2
		pm.emission_box_extents = Vector3(0.4, 0.3, 0.4)
		fx.restart()
	if _marowak != null and is_instance_valid(_marowak):
		_marowak.queue_free()
		_marowak = null
	for p in _mist_nodes():
		p.queue_free()
	await get_tree().create_timer(0.6).timeout


func _build_souls() -> void :
	var count: = mini(spots.size(), 8)
	for i in count:
		var root: = Node3D.new()
		root.name = "Soul%d" % i
		root.position = Vector3(spots[i].x, 0.0, spots[i].z)
		var orb: = MeshInstance3D.new()
		var sm: = SphereMesh.new()
		sm.radius = 0.095
		sm.height = 0.19
		orb.mesh = sm
		var mat: = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = soul_color
		mat.emission_enabled = true
		mat.emission = soul_color
		mat.emission_energy_multiplier = 3.2
		orb.material_override = mat
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(orb)
		var halo: = MeshInstance3D.new()
		var hq: = QuadMesh.new()
		hq.size = Vector2(0.62, 0.62)
		halo.mesh = hq
		var hm: = StandardMaterial3D.new()
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hm.albedo_texture = _glow_texture()
		hm.albedo_color = Color(soul_color.r, soul_color.g, soul_color.b, 0.42)
		hm.no_depth_test = false
		halo.material_override = hm
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(halo)
		if i < lit_souls:
			var light: = OmniLight3D.new()
			light.light_color = soul_color
			light.light_energy = 0.95
			light.omni_range = 3.8
			light.shadow_enabled = false
			root.add_child(light)
		add_child(root)
		_souls.append(root)
		_phases.append(float(i) * 1.7)
		_base_y.append(0.62 + float(i % 4) * 0.25)


func _process(_delta: float) -> void :
	var t: = Time.get_ticks_msec() * 0.001
	for i in _souls.size():
		if is_instance_valid(_souls[i]):
			_souls[i].position.y = _base_y[i] + sin(t * 0.9 + _phases[i]) * 0.12
