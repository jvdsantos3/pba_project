extends AnimatableBody3D












@export var deck_size: = Vector2.ZERO
@export var radius: = 1.4
@export var thickness: = 0.5
@export var phase: = 0.0
@export var wave_amp: = 0.08
@export var wave_speed: = 1.1
@export var spring: = 26.0
@export var damping: = 4.0
@export var water_y: = -0.25



@export var capacity_kg: = 90.0
@export var sink_max: = 0.55

@export var texture: Texture2D
@export var foam: = true

@export var crown: = false


@export_range(0.0, 1.0) var raised: = 1.0


@export var rock: = false


@export var model: = ""

const LAYERS: = 1 | 4
const ORANGE: = Color(1.0, 0.52, 0.14)
const WHITE: = Color(0.96, 0.97, 0.95)
const DECK_COLOR: = Color(0.88, 0.96, 0.97)
const ROPE_COLOR: = Color(0.82, 0.7, 0.45)
const STRIPES: = "\nshader_type spatial;\nuniform vec4 c1 : source_color = vec4(1.0, 0.52, 0.14, 1.0);\nuniform vec4 c2 : source_color = vec4(0.96, 0.97, 0.95, 1.0);\nuniform float count = 8.0;\nvarying vec3 lp;\nvoid vertex() { lp = VERTEX; }\nvoid fragment() {\n\tfloat a = atan(lp.x, lp.z) / 6.2831853 + 0.5;\n\tALBEDO = mix(c1.rgb, c2.rgb, step(0.5, fract(a * count)));\n\tROUGHNESS = 0.55;\n}\n"














var moving: = true


var load_kg: = 0.0
var _pending_kg: = 0.0
var _sink: = 0.0


var submerged: = false

var _base: = Vector3.ZERO
var _y: = 0.0
var _vy: = 0.0
var _t: = 0.0
var _foam: MeshInstance3D
var _foam_boost: = 1.0
var _raise_tween: Tween
const HIDE_DEPTH: = 1.1
var _lamp: MeshInstance3D


func _ready() -> void :
	collision_layer = LAYERS
	collision_mask = 0
	add_to_group("water_platform")
	_base = global_position
	_t = phase
	_build()



func _build() -> void :
	for c in get_children():
		c.queue_free()
	var cs: = CollisionShape3D.new()
	if deck_size.x > 0.0 and deck_size.y > 0.0:
		var shape: = BoxShape3D.new()
		shape.size = Vector3(deck_size.x, thickness, deck_size.y)
		cs.shape = shape
	else:
		var cyl: = CylinderShape3D.new()
		cyl.radius = radius
		cyl.height = thickness
		cs.shape = cyl
	add_child(cs)
	var top: = thickness * 0.5
	if deck_size.x > 0.0 and deck_size.y > 0.0:
		_build_rectangular(top)
		return
	if rock:
		_build_rock(top)
		return

	var mi: = MeshInstance3D.new()
	var mesh: = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 0.9
	mesh.height = thickness
	mesh.radial_segments = 24
	if texture != null:
		var tm0: = StandardMaterial3D.new()
		tm0.albedo_texture = texture
		mesh.material = tm0
	else:
		mesh.material = _stripes(12.0)
	mi.mesh = mesh
	add_child(mi)

	var cover: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = radius * 0.86
	cm.bottom_radius = radius * 0.88
	cm.height = maxf(0.06, thickness * 0.16)
	cm.radial_segments = 24
	var cmat: = StandardMaterial3D.new()
	cmat.albedo_color = DECK_COLOR
	cmat.roughness = 0.45
	cm.material = cmat
	cover.mesh = cm
	cover.position.y = top
	add_child(cover)
	var deck_y: = top + cm.height * 0.5 + 0.004

	var ring: = MeshInstance3D.new()
	var rt: = TorusMesh.new()
	rt.inner_radius = radius * 0.86
	rt.outer_radius = radius * 1.04
	rt.rings = 36
	rt.ring_segments = 8
	rt.material = _stripes(8.0)
	ring.mesh = rt
	ring.position.y = top
	add_child(ring)

	var star: = MeshInstance3D.new()
	star.mesh = _star_mesh(radius * 0.52, radius * 0.22)
	star.position.y = deck_y
	var smat: = StandardMaterial3D.new()
	smat.albedo_color = ORANGE
	smat.roughness = 0.5
	star.material_override = smat
	add_child(star)
	if crown:
		var cr: = MeshInstance3D.new()
		var ct: = TorusMesh.new()
		ct.inner_radius = radius * 0.6
		ct.outer_radius = radius * 0.68
		ct.rings = 32
		ct.ring_segments = 6
		ct.material = smat
		cr.mesh = ct
		cr.position.y = deck_y
		cr.scale = Vector3(1.0, 0.1, 1.0)
		add_child(cr)

	var rope_mat: = StandardMaterial3D.new()
	rope_mat.albedo_color = ROPE_COLOR
	rope_mat.roughness = 0.9
	for i in 4:
		var ang: = TAU * float(i) / 4.0 + PI * 0.25
		var rl: = MeshInstance3D.new()
		var lt: = TorusMesh.new()
		lt.inner_radius = 0.1
		lt.outer_radius = 0.15
		lt.rings = 12
		lt.ring_segments = 6
		lt.material = rope_mat
		rl.mesh = lt
		rl.position = Vector3(sin(ang) * radius * 1.0, top - thickness * 0.35, cos(ang) * radius * 1.0)
		rl.rotation = Vector3(PI * 0.5, ang, 0.0)
		add_child(rl)

	_lamp = MeshInstance3D.new()
	var sm: = SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.14
	sm.radial_segments = 8
	sm.rings = 4
	var lmat: = StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.25, 0.2)
	lmat.emission_enabled = true
	lmat.emission = Color(1.0, 0.25, 0.2)
	lmat.emission_energy_multiplier = 2.5
	sm.material = lmat
	_lamp.mesh = sm
	_lamp.position = Vector3(0.0, top + 0.1, - radius * 0.93)
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamp)
	if foam:
		_foam = MeshInstance3D.new()
		var tm: = TorusMesh.new()
		tm.inner_radius = radius * 1.02
		tm.outer_radius = radius * 1.12
		tm.rings = 40
		tm.ring_segments = 6
		var fm: = StandardMaterial3D.new()
		fm.albedo_color = Color(0.9, 0.98, 1.0, 0.38)
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tm.material = fm
		_foam.mesh = tm
		_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_foam)




func _build_rock(top: float) -> void :
	wave_amp = 0.0
	capacity_kg = 1000.0
	if model != "" and ResourceLoader.exists(model):
		_build_rock_model(top)
		return
	var stone: = StandardMaterial3D.new()
	stone.albedo_color = Color(0.46, 0.43, 0.4)
	stone.roughness = 0.95
	var wet: = StandardMaterial3D.new()
	wet.albedo_color = Color(0.27, 0.28, 0.3)
	wet.roughness = 0.7
	var body: = MeshInstance3D.new()
	var bm: = CylinderMesh.new()
	bm.top_radius = radius * 0.92
	bm.bottom_radius = radius * 1.08
	bm.height = thickness
	bm.radial_segments = 9
	bm.material = stone
	body.mesh = bm
	add_child(body)
	var skirt: = MeshInstance3D.new()
	var sm: = CylinderMesh.new()
	sm.top_radius = radius * 1.08
	sm.bottom_radius = radius * 1.18
	sm.height = 0.5
	sm.radial_segments = 9
	sm.material = wet
	skirt.mesh = sm
	skirt.position.y = - thickness * 0.5 + 0.1
	add_child(skirt)
	for i in 3:
		var a: = phase + TAU * float(i) / 3.0
		var chunk: = MeshInstance3D.new()
		var cm: = SphereMesh.new()
		cm.radius = radius * 0.34
		cm.height = radius * 0.5
		cm.radial_segments = 7
		cm.rings = 4
		cm.material = stone
		chunk.mesh = cm
		chunk.position = Vector3(sin(a) * radius * 0.95, top - 0.05, cos(a) * radius * 0.95)
		add_child(chunk)
	if foam:
		_foam = MeshInstance3D.new()
		var tm: = TorusMesh.new()
		tm.inner_radius = radius * 1.12
		tm.outer_radius = radius * 1.28
		tm.rings = 32
		tm.ring_segments = 6
		var fm: = StandardMaterial3D.new()
		fm.albedo_color = Color(0.9, 0.98, 1.0, 0.45)
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tm.material = fm
		_foam.mesh = tm
		_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_foam)




func _build_rock_model(top: float) -> void :
	var inst: Node3D = (load(model) as PackedScene).instantiate()
	add_child(inst)
	var box: = AABB()
	var first: = true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
		box = a if first else box.merge(a)
		first = false
	var width: = maxf(maxf(box.size.x, box.size.z), 0.01)
	var k: = radius * 2.0 / width
	inst.scale = Vector3.ONE * k
	inst.rotation.y = phase
	inst.position = Vector3( - (box.position.x + box.size.x * 0.5) * k, top - box.end.y * k, - (box.position.z + box.size.z * 0.5) * k)
	if foam:
		_foam = MeshInstance3D.new()
		var tm: = TorusMesh.new()
		tm.inner_radius = radius * 1.0
		tm.outer_radius = radius * 1.14
		tm.rings = 32
		tm.ring_segments = 6
		var fm: = StandardMaterial3D.new()
		fm.albedo_color = Color(0.9, 0.98, 1.0, 0.45)
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tm.material = fm
		_foam.mesh = tm
		_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_foam)



func _deck_box(at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var mesh: = BoxMesh.new()
	mesh.size = dimensions
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.48
	mesh.material = mat
	mi.mesh = mesh
	mi.position = at
	add_child(mi)
	return mi

func _build_rectangular(top: float) -> void :
	var w: = deck_size.x
	var d: = deck_size.y
	_deck_box(Vector3.ZERO, Vector3(w, thickness, d), Color(0.16, 0.28, 0.34))
	_deck_box(Vector3(0, top - 0.025, 0), Vector3(w - 0.18, 0.05, d - 0.18), DECK_COLOR)
	for side in [-1.0, 1.0]:
		_deck_box(Vector3(0, top - 0.12, side * (d * 0.5 - 0.04)), Vector3(w, 0.2, 0.08), ORANGE)
		_deck_box(Vector3(side * (w * 0.5 - 0.04), top - 0.12, 0), Vector3(0.08, 0.2, d), ORANGE)
		for i in 5:
			_deck_box(Vector3((i - 2) * w / 5.2, top + 0.004, side * (d * 0.5 - 0.14)), Vector3(w / 12.0, 0.012, 0.12), ORANGE)
	for i in 7:
		_deck_box(Vector3((i - 3) * (w - 0.45) / 7.0, top + 0.004, 0), Vector3(0.015, 0.008, d - 0.5), Color(0.55, 0.68, 0.69))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_deck_box(Vector3(x * (w * 0.5 - 0.2), top + 0.025, z * (d * 0.5 - 0.22)), Vector3(0.1, 0.05, 0.1), Color(0.58, 0.64, 0.65))
	if foam:

		_foam = MeshInstance3D.new()
		var st: = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for edge in [Rect2( - w / 2 - 0.1, - d / 2 - 0.1, w + 0.2, 0.08), Rect2( - w / 2 - 0.1, d / 2 + 0.02, w + 0.2, 0.08), Rect2( - w / 2 - 0.1, - d / 2, 0.08, d), Rect2(w / 2 + 0.02, - d / 2, 0.08, d)]:
			var a: = Vector3(edge.position.x, 0, edge.position.y)
			var b: = Vector3(edge.end.x, 0, edge.position.y)
			var c: = Vector3(edge.end.x, 0, edge.end.y)
			var e: = Vector3(edge.position.x, 0, edge.end.y)
			for vertex in [a, c, b, a, e, c]:
				st.set_normal(Vector3.UP)
				st.add_vertex(vertex)
		_foam.mesh = st.commit()
		var mat: = StandardMaterial3D.new()
		mat.albedo_color = Color(0.9, 0.98, 1.0, 0.32)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_foam.material_override = mat
		_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_foam)


func edge_radius(direction: Vector2) -> float:
	if deck_size.x <= 0.0 or deck_size.y <= 0.0:
		return radius
	if direction.length_squared() < 1e-05:
		return minf(deck_size.x, deck_size.y) * 0.5
	var v: = global_basis.inverse() * Vector3(direction.x, 0, direction.y)
	var d: = Vector2(v.x, v.z).normalized()
	return minf(deck_size.x * 0.5 / maxf(absf(d.x), 1e-05), deck_size.y * 0.5 / maxf(absf(d.y), 1e-05))


func rebase() -> void :
	_base = global_position
	_y = 0.0
	_vy = 0.0
	_sink = 0.0
	_pending_kg = 0.0
	load_kg = 0.0


func _stripes(count: float) -> ShaderMaterial:
	SpikeLog.mark("shader_new:buoy")
	var sh: Shader = preload("res://scripts/perf/shader_cache.gd").of(STRIPES)
	var m: = ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("c1", ORANGE)
	m.set_shader_parameter("c2", WHITE)
	m.set_shader_parameter("count", count)
	return m



func _star_mesh(r_out: float, r_in: float) -> ArrayMesh:
	var verts: = PackedVector3Array()
	var idx: = PackedInt32Array()
	verts.append(Vector3.ZERO)
	for i in 10:
		var r: = r_out if i % 2 == 0 else r_in
		var a: = PI * float(i) / 5.0
		verts.append(Vector3(sin(a) * r, 0.0, - cos(a) * r))
	for i in 10:
		idx.append(0)
		idx.append(1 + i)
		idx.append(1 + (i + 1) % 10)
	var arr: = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_INDEX] = idx
	var normals: = PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	arr[Mesh.ARRAY_NORMAL] = normals
	var am: = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am




func set_raised(on: bool, secs: = 0.9) -> Tween:
	if _raise_tween != null and _raise_tween.is_valid():
		_raise_tween.kill()
	if secs <= 0.0:
		raised = 1.0 if on else 0.0
		_foam_boost = 1.0
		return null
	_raise_tween = create_tween()
	if on:
		_foam_boost = 1.8
		_raise_tween.set_parallel(true)
		_raise_tween.tween_property(self, "raised", 1.0, secs).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_raise_tween.tween_property(self, "_foam_boost", 1.0, secs * 1.4).set_trans(Tween.TRANS_SINE)
		Audio.play_at("sfx/world/splash_out", global_position, -4.0, randf_range(0.9, 1.1))
	else:
		_raise_tween.tween_property(self, "raised", 0.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		Audio.play_at("sfx/world/splash_in", global_position, -6.0, randf_range(0.9, 1.1))
	return _raise_tween




func landed(impact: float) -> void :
	if rock:
		return
	_vy -= impact
	Audio.play_at("sfx/world/buoy", global_position, -5.0, 1.0 - clampf(impact, 0.0, 2.0) * 0.1)



func add_load(kg: float) -> void :
	_pending_kg += kg



func _footprint_kg() -> float:
	var kg: = 0.0
	for b in get_tree().get_nodes_in_group("combatant"):
		if b is Node3D and b.get("combat") != null and covers(b.global_position.x, b.global_position.z)\
		and absf(b.global_position.y - global_position.y) < 2.0:
			kg += float(b.combat.weight_kg)
	return kg



func covers(x: float, z: float, margin: = 0.0) -> bool:
	if deck_size.x > 0.0 and deck_size.y > 0.0:
		var p: = to_local(Vector3(x, global_position.y, z))
		return absf(p.x) <= deck_size.x * 0.5 + margin and absf(p.z) <= deck_size.y * 0.5 + margin
	return Vector2(x - global_position.x, z - global_position.z).length() <= radius + margin


func _physics_process(delta: float) -> void :
	load_kg = _pending_kg
	_pending_kg = 0.0
	var target: = 0.0
	if moving:
		_t += delta * wave_speed
		target = sin(_t) * wave_amp
	_vy += ( - spring * (_y - target) - damping * _vy) * delta
	_y += _vy * delta


	var over: = load_kg > capacity_kg



	if submerged and not over:
		over = _footprint_kg() > capacity_kg
	var want: = - sink_max if over else 0.0
	_sink = lerpf(_sink, want, 1.0 - exp(-8.0 * delta))
	global_position = _base + Vector3(0.0, _y + _sink - (1.0 - raised) * HIDE_DEPTH, 0.0)
	collision_layer = LAYERS if raised > 0.02 else 0



	var under: = _base.y + _sink - (1.0 - raised) * HIDE_DEPTH + thickness * 0.5 < water_y
	if under != submerged:
		submerged = under
		if under:
			remove_from_group("water_platform")
		else:
			add_to_group("water_platform")
	if _lamp != null:
		_lamp.visible = fmod(_t * 0.9, TAU) < PI * 0.55
	if _foam != null:
		var pulse: = (1.0 + sin(_t * 2.2) * 0.05) * _foam_boost
		_foam.scale = Vector3(pulse, 1.0, pulse)
		_foam.visible = raised > 0.02
		_foam.global_position = Vector3(global_position.x, water_y, global_position.z)
