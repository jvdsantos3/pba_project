extends Node3D










const TeleportDiscs: = preload("res://scripts/teleport_discs.gd")
const LIFT: = 0.07
const BEAM_H: = 4.2
const BEAM_R: = 0.62
const RISERS: = 3

const BEAM_SHADER: = "\nshader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never;\nuniform vec4 tint : source_color = vec4(0.72, 0.45, 1.0, 1.0);\nuniform float intensity = 1.0;\nvoid fragment() {\n\t// UV.y runs 0 (top) .. 1 (bottom) on a CylinderMesh side: bright at the floor, fading up the column\n\tfloat h = clamp(UV.y, 0.0, 1.0);\n\tfloat soft = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.2);   // soft edges, bright core\n\tfloat a = (0.18 + 0.82 * pow(h, 1.6)) * (0.35 + 0.65 * soft) * intensity;\n\tALBEDO = tint.rgb * (0.9 + 0.6 * h);\n\tALPHA = clamp(a, 0.0, 1.0);\n}\n"














var _pos: Array = []
var _dark: Array = []
var _ring: Array = []
var _beam: Array = []
var _beam_mat: Array = []
var _risers: Array = []
var _ring_mat: StandardMaterial3D
var _beam_shader: Shader
var _force: = {}
var _t: = 0.0


func setup(discs: Array) -> void :
	top_level = true
	global_transform = Transform3D.IDENTITY
	_ring_mat = _glow_mat(Color(0.72, 0.45, 1.0, 0.9))
	SpikeLog.mark("shader_new:vfx_teleport_discs")
	_beam_shader = preload("res://scripts/perf/shader_cache.gd").of(BEAM_SHADER)
	var cover: = StandardMaterial3D.new()
	cover.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cover.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cover.albedo_color = Color(0.04, 0.05, 0.12, 0.62)
	for p in discs:
		var v: = p as Vector2
		var at: = Vector3(v.x, Transitions.ground_y(Vector3(v.x, 5.0, v.y), 0.0), v.y)
		_pos.append(at)
		var dark: = MeshInstance3D.new()
		var cm: = CylinderMesh.new()
		cm.top_radius = 0.86
		cm.bottom_radius = 0.86
		cm.height = 0.01
		dark.mesh = cm
		dark.material_override = cover
		dark.position = at + Vector3(0, LIFT, 0)
		dark.visible = false
		dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dark)
		_dark.append(dark)
		var ring: = MeshInstance3D.new()
		ring.mesh = _torus(0.74, 0.92)
		ring.material_override = _ring_mat
		ring.position = at + Vector3(0, LIFT + 0.01, 0)
		ring.visible = false
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		_ring.append(ring)
		var made: = _make_beam(Color(0.72, 0.45, 1.0), at)
		add_child(made.pivot)
		made.pivot.visible = false
		_beam.append(made.pivot)
		_beam_mat.append(made.mat)
		var rs: Array = []
		for k in RISERS:
			var r: = MeshInstance3D.new()
			r.mesh = _torus(0.5, 0.6)
			r.material_override = _glow_mat(Color(0.85, 0.6, 1.0, 0.0))
			r.position = at
			r.visible = false
			r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(r)
			rs.append(r)
		_risers.append(rs)




func _make_beam(col: Color, at: Vector3) -> Dictionary:
	var pivot: = Node3D.new()
	pivot.position = at + Vector3(0, LIFT, 0)
	var m: = MeshInstance3D.new()
	var cyl: = CylinderMesh.new()
	cyl.top_radius = BEAM_R * 0.7
	cyl.bottom_radius = BEAM_R
	cyl.height = BEAM_H
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.radial_segments = 20
	m.mesh = cyl
	m.position = Vector3(0, BEAM_H * 0.5, 0)
	var mat: = ShaderMaterial.new()
	mat.shader = _beam_shader
	mat.set_shader_parameter("tint", col)
	mat.set_shader_parameter("intensity", 1.0)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(m)
	return {"pivot": pivot, "mat": mat}


func preview_charge(i: int, ratio: float) -> void :
	_force[i] = ratio


func _process(delta: float) -> void :
	_t += delta
	var g: = get_node_or_null("/root/Battle")
	if _pos.is_empty():
		return
	var now: = Time.get_ticks_msec() / 1000.0
	var ready: Array = g.get("disc_ready") if g != null else []
	var charge: Array = []
	charge.resize(_pos.size())
	charge.fill(0.0)
	if g != null:
		var bodies: Array = (g.allies as Array).duplicate()
		if g.get("wild") != null:
			bodies.append(g.wild)
		for b in bodies:
			if not is_instance_valid(b) or b.get("combat") == null:
				continue
			var st: Dictionary = b.combat._disc_state
			var i: = int(st.get("disc", -1))
			if i < 0 or i >= charge.size() or now < float(st.get("lock_until", 0.0)):
				continue
			var need: = TeleportDiscs.charge_time(b.combat.types)
			charge[i] = maxf(charge[i], clampf((now - float(st.get("since", now))) / need, 0.0, 1.0))
	for i in _force:
		if int(i) < charge.size():
			charge[int(i)] = float(_force[i])
	for i in _pos.size():
		var cooling: bool = i < ready.size() and now < float(ready[i]) and not _force.has(i)
		(_dark[i] as Node3D).visible = cooling
		var c: float = 0.0 if cooling else float(charge[i])
		var on: = c > 0.02
		var ring: = _ring[i] as Node3D
		ring.visible = on
		(_beam[i] as Node3D).visible = on
		if not on:
			for r in _risers[i]:
				(r as Node3D).visible = false
			continue
		var k: float = 0.55 + 0.45 * c
		ring.scale = Vector3(k, 1.0, k)
		var pivot: = _beam[i] as Node3D
		pivot.scale = Vector3(0.55 + 0.45 * c, 0.2 + 0.8 * c, 0.55 + 0.45 * c)
		(_beam_mat[i] as ShaderMaterial).set_shader_parameter("intensity", 0.35 + 0.95 * c + 0.12 * sin(_t * 18.0))

		for r in _risers[i].size():
			var rise: float = fposmod(_t * (0.9 + 1.4 * c) + float(r) / float(RISERS), 1.0)
			var node: = _risers[i][r] as MeshInstance3D
			node.visible = true
			node.position = _pos[i] + Vector3(0, LIFT + 0.1 + rise * BEAM_H * (0.25 + 0.75 * c) * 0.8, 0)
			var s: float = lerpf(1.25, 0.7, rise)
			node.scale = Vector3(s, 1.0, s)
			(node.material_override as StandardMaterial3D).albedo_color.a = sin(rise * PI) * (0.35 + 0.6 * c)



func blink(from: Vector3, to: Vector3) -> void :
	_collapse(from)
	_arrive(to)


func _collapse(at: Vector3) -> void :
	var made: = _make_beam(Color(0.85, 0.6, 1.0), at)
	var pivot: Node3D = made.pivot
	add_child(pivot)
	pivot.global_position = Vector3(at.x, at.y + LIFT, at.z)
	(made.mat as ShaderMaterial).set_shader_parameter("intensity", 1.8)
	var tw: = create_tween().set_parallel(true)
	tw.tween_property(pivot, "scale", Vector3(0.25, 0.0, 0.25), 0.2).from(Vector3(1.0, 1.0, 1.0)).set_ease(Tween.EASE_IN)
	tw.tween_property(made.mat, "shader_parameter/intensity", 0.0, 0.2)
	tw.chain().tween_callback(pivot.queue_free)
	_ring_pulse(at, 1.8, 0.3, 0.2, Color(0.85, 0.6, 1.0))
	_light_pulse(at, 2.5, 0.2)


func _arrive(at: Vector3) -> void :
	var made: = _make_beam(Color(0.92, 0.78, 1.0), at)
	var pivot: Node3D = made.pivot
	add_child(pivot)
	pivot.global_position = Vector3(at.x, at.y + LIFT, at.z)
	pivot.scale = Vector3(1.5, 1.0, 1.5)
	(made.mat as ShaderMaterial).set_shader_parameter("intensity", 2.6)
	var tw: = create_tween().set_parallel(true)
	tw.tween_property(made.mat, "shader_parameter/intensity", 0.0, 0.5).set_ease(Tween.EASE_OUT)
	tw.tween_property(pivot, "scale", Vector3(0.4, 1.15, 0.4), 0.5).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(pivot.queue_free)
	_ring_pulse(at, 0.5, 3.0, 0.45, Color(0.95, 0.8, 1.0))
	_light_pulse(at, 4.5, 0.5)
	_motes(at)


func _ring_pulse(at: Vector3, from_s: float, to_s: float, secs: float, col: Color) -> void :
	var m: = MeshInstance3D.new()
	m.mesh = _torus(0.5, 0.7)
	m.material_override = _glow_mat(Color(col.r, col.g, col.b, 1.0))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = Vector3(at.x, at.y + LIFT + 0.02, at.z)
	var tw: = create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3(to_s, 1.0, to_s), secs).from(Vector3(from_s, 1.0, from_s))
	tw.tween_property(m.material_override, "albedo_color:a", 0.0, secs)
	tw.chain().tween_callback(m.queue_free)


func _light_pulse(at: Vector3, energy: float, secs: float) -> void :
	var light: = OmniLight3D.new()
	light.light_color = Color(0.8, 0.55, 1.0)
	light.light_energy = energy
	light.omni_range = 6.0
	add_child(light)
	light.global_position = at + Vector3(0, 1.2, 0)
	var tw: = create_tween()
	tw.tween_property(light, "light_energy", 0.0, secs)
	tw.tween_callback(light.queue_free)



func _motes(at: Vector3) -> void :
	var p: = CPUParticles3D.new()
	p.one_shot = true
	p.amount = 22
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.2
	p.gravity = Vector3(0, -1.0, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	var q: = QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(0.9, 0.7, 1.0, 0.95)
	q.material = mat
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = Vector3(at.x, at.y + LIFT, at.z)
	p.emitting = true
	var tw: = create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(p.queue_free)


static func _torus(inner: float, outer: float) -> TorusMesh:
	var t: = TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 24
	t.ring_segments = 4
	return t


static func _glow_mat(c: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = c
	return m
