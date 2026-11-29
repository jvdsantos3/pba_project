@tool
extends Node3D





const SURFACE: = preload("res://shaders/interior_surface.gdshader")
const WATER_MAT: = preload("res://resources/look/water.tres")





const WATER_Y: = -0.08
const WATER_BED: = -0.1
const WATER_WALL: = 8


const CAVE_LEVEL: = -0.5
const CAVE_SHORES: = {"n": "bank", "e": "bank", "s": "bank", "w": "bank"}
const WaterShore: = preload("res://scripts/world/water_shore.gd")

@export var floor_holes: Array[Rect2] = []:
	set(v):
		floor_holes = v
		_rebuild()
@export var water: Array[Rect2] = []:
	set(v):
		water = v
		_rebuild()



@export var water_gaps: Array[Rect2] = []:
	set(v):
		water_gaps = v
		_rebuild()


@export var water_style: = "":
	set(v):
		water_style = v
		_rebuild()


@export var sea_outside: = false:
	set(v):
		sea_outside = v
		_rebuild()

@export var size: = Vector2(10, 8):
	set(v):
		size = v
		_rebuild()

@export_range(0, 3) var layout_quarter_turns: = 0:
	set(v):
		layout_quarter_turns = v
		_rebuild()

func _layout_size() -> Vector2:
	return Vector2(size.y, size.x) if layout_quarter_turns % 2 else size

@export var wall_height: = 2.8:
	set(v):
		wall_height = v
		_rebuild()
@export var floor_texture: Texture2D:
	set(v):
		floor_texture = v
		_rebuild()

@export var floor_tint: = Color.WHITE:
	set(v):
		floor_tint = v
		_rebuild()



@export var floor_band_texture: Texture2D:
	set(v):
		floor_band_texture = v
		_rebuild()
@export var wall_texture: Texture2D:
	set(v):
		wall_texture = v
		_rebuild()
@export var wall_tint: = Color(1, 1, 1):
	set(v):
		wall_tint = v
		_rebuild()

@export var exit_x: = 0.0:
	set(v):
		exit_x = v
		_rebuild()

@export var exit_width: = 1.6:
	set(v):
		exit_width = v
		_rebuild()


@export var cave_exit: = false:
	set(v):
		cave_exit = v
		_rebuild()




@export var cave_exit_light: = false:
	set(v):
		cave_exit_light = v
		_rebuild()




@export var inner_exits: Array = []:
	set(v):
		inner_exits = v
		_rebuild()


@export var exit_north_x: = 0.0:
	set(v):
		exit_north_x = v
		_rebuild()
@export var exit_north_width: = 0.0:
	set(v):
		exit_north_width = v
		_rebuild()



@export var stairwell: = Rect2():
	set(v):
		stairwell = v
		_rebuild()
@export var stairwell_depth: = 2.2:
	set(v):
		stairwell_depth = v
		_rebuild()



@export var stairwell_open_south: = false:
	set(v):
		stairwell_open_south = v
		_rebuild()

@export var window_side: = 0:
	set(v):
		window_side = v
		_rebuild()
@export var window_offset: = 0.0:
	set(v):
		window_offset = v
		_rebuild()
@export var window_size: = Vector2(1.6, 1.4):
	set(v):
		window_size = v
		_rebuild()
@export var window_y: = 1.6:
	set(v):
		window_y = v
		_rebuild()
@export var window_mask: Texture2D:
	set(v):
		window_mask = v
		_rebuild()

@export var window_view: Texture2D:
	set(v):
		window_view = v
		_rebuild()

@export var window_view_night: Texture2D:
	set(v):
		window_view_night = v
		_rebuild()
var _window_material: StandardMaterial3D
@export var window_trim: = Color(0.96, 0.95, 0.9):
	set(v):
		window_trim = v
		_rebuild()

@export var window_curtain: = Color(0, 0, 0, 0):
	set(v):
		window_curtain = v
		_rebuild()


@export var wainscot_height: = 0.0:
	set(v):
		wainscot_height = v
		_rebuild()
@export var wainscot_color: = Color(0.48, 0.61, 0.77):
	set(v):
		wainscot_color = v
		_rebuild()


func _ready() -> void :
	var _p1: = Time.get_ticks_usec()
	_build()
	if window_view_night != null:
		var clock: = get_node_or_null("/root/Clock")
		if clock != null:
			clock.period_changed.connect(_update_window_period)
	if not water.is_empty():
		add_to_group("water_source")
	P1Prof.acc("interior room shell build", Time.get_ticks_usec() - _p1)


func _rebuild() -> void :
	if is_inside_tree():
		_build()


func _mat(tex: Texture2D, tint: Color) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = SURFACE
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("use_tex", tex != null)
	if tex:
		m.set_shader_parameter("albedo_tex", tex)
	m.set_shader_parameter("tiles_per_meter", 0.5)
	return m


func _floor_band(root: Node3D) -> void :


	if floor_band_texture == null:
		return
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = floor_band_texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pm: = PlaneMesh.new()
	pm.size = _layout_size()
	var mi: = MeshInstance3D.new()
	mi.name = "FloorBand"
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3(0, 0.02, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


func _box(root: Node3D, center: Vector3, sz: Vector3, mat: Material, collide: bool, node_name: = "") -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = center
	root.add_child(mi)
	if node_name != "":
		mi.name = node_name
	if collide:
		_collider(root, center, sz)
	return mi


func _collider(root: Node3D, center: Vector3, sz: Vector3, layer: = 1) -> void :
	var sb: = StaticBody3D.new()
	sb.position = center
	sb.collision_layer = layer
	var cs: = CollisionShape3D.new()
	var sh: = BoxShape3D.new()
	sh.size = sz
	cs.shape = sh
	sb.add_child(cs)
	root.add_child(sb)


func _update_window_period(period: String) -> void :
	if _window_material == null or window_view_night == null:
		return
	_window_material.albedo_texture = window_view_night if period == "night" else window_view
	_window_material.albedo_color = {
		"morning": Color(1.08, 1.04, 0.94), "midday": Color(1.15, 1.15, 1.15), 
		"afternoon": Color(1.15, 1.0, 0.86), "sunset": Color(1.0, 0.62, 0.42), 
		"night": Color(0.7, 0.8, 1.0), 
	}.get(period, Color.WHITE)


func _window(root: Node3D) -> void :
	var w: = _layout_size().x
	var d: = _layout_size().y
	var ws: = window_size

	var c: Vector3
	var u: Vector3
	var n: Vector3
	match window_side:
		1:
			c = Vector3(window_offset, window_y, - d / 2)
			u = Vector3(1, 0, 0)
			n = Vector3(0, 0, 1)
		2:
			c = Vector3( - w / 2, window_y, window_offset)
			u = Vector3(0, 0, -1)
			n = Vector3(1, 0, 0)
		_:
			c = Vector3(w / 2, window_y, window_offset)
			u = Vector3(0, 0, 1)
			n = Vector3(-1, 0, 0)
	var trim: = _mat(null, window_trim)
	var part: = func(cu: float, cv: float, cn: float, su: float, sv: float, sn: float, mat: Material) -> void :
		var pos: = c + u * cu + Vector3.UP * cv + n * cn
		var sz: = (u * su).abs() + Vector3.UP * sv + (n * sn).abs()
		_box(root, pos, sz, mat, false)

	var pane: = StandardMaterial3D.new()
	pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pane.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pane.albedo_texture = window_view
	pane.albedo_color = Color(1.15, 1.15, 1.15) if window_view else Color(0.72, 0.86, 1.0)
	var pm: = MeshInstance3D.new()
	if window_view_night != null:

		var quad: = QuadMesh.new()
		quad.size = ws
		pm.mesh = quad
		pm.basis = Basis(u, Vector3.UP, n)
	else:
		var bm: = BoxMesh.new()
		bm.size = (u * ws.x).abs() + Vector3.UP * ws.y + n.abs() * 0.02
		pm.mesh = bm
	pm.material_override = pane
	_window_material = pane
	if window_view_night != null:
		var clock: = get_node_or_null("/root/Clock")
		_update_window_period(String(clock.period()) if clock != null else "midday")
	pm.position = c + n * 0.02
	pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pm)
	var f: = 0.09
	var depth: = 0.12
	part.call(0.0, ws.y / 2 + f / 2, depth / 2, ws.x + f * 2, f, depth, trim)
	part.call(0.0, - ws.y / 2 - f / 2, depth / 2, ws.x + f * 2, f, depth, trim)
	part.call( - ws.x / 2 - f / 2, 0.0, depth / 2, f, ws.y, depth, trim)
	part.call(ws.x / 2 + f / 2, 0.0, depth / 2, f, ws.y, depth, trim)

	part.call(0.0, 0.0, 0.05, 0.05, ws.y, 0.06, trim)
	part.call(0.0, 0.0, 0.05, ws.x, 0.05, 0.06, trim)

	part.call(0.0, - ws.y / 2 - f - 0.03, 0.12, ws.x + f * 2 + 0.16, 0.06, 0.24, trim)
	if window_curtain.a > 0.0:
		var cm: = _mat(null, window_curtain)
		var cw: = ws.x * 0.22
		part.call( - ws.x / 2 - f + cw / 2 - 0.04, 0.06, 0.16, cw, ws.y + 0.2, 0.05, cm)
		part.call(ws.x / 2 + f - cw / 2 + 0.04, 0.06, 0.16, cw, ws.y + 0.2, 0.05, cm)
		part.call(0.0, ws.y / 2 + f + 0.08, 0.17, ws.x + f * 2 + 0.2, 0.22, 0.07, cm)


func _wainscot(root: Node3D) -> void :
	var w: = _layout_size().x
	var d: = _layout_size().y
	var wh: = wainscot_height
	var t: = 0.05
	var band: = _mat(null, wainscot_color)
	var rail: = _mat(null, wainscot_color.darkened(0.3))
	var base: = _mat(null, wainscot_color.darkened(0.45))


	for seg in _back_spans(w):
		var sw: float = seg[1] - seg[0]
		if sw <= 0.01:
			continue
		var c: float = (seg[0] + seg[1]) / 2.0
		_box(root, Vector3(c, wh / 2, - d / 2 + t / 2), Vector3(sw, wh, t), band, false, "Wainscot")
		_box(root, Vector3(c, wh, - d / 2 + t), Vector3(sw, 0.08, t * 2), rail, false, "Wainscot")
		_box(root, Vector3(c, 0.07, - d / 2 + t), Vector3(sw, 0.14, t * 2.4), base, false, "Wainscot")
	_box(root, Vector3( - w / 2 + t / 2, wh / 2, 0), Vector3(t, wh, d), band, false)
	_box(root, Vector3(w / 2 - t / 2, wh / 2, 0), Vector3(t, wh, d), band, false)
	_box(root, Vector3( - w / 2 + t, wh, 0), Vector3(t * 2, 0.08, d), rail, false)
	_box(root, Vector3(w / 2 - t, wh, 0), Vector3(t * 2, 0.08, d), rail, false)
	_box(root, Vector3( - w / 2 + t, 0.07, 0), Vector3(t * 2.4, 0.14, d), base, false)
	_box(root, Vector3(w / 2 - t, 0.07, 0), Vector3(t * 2.4, 0.14, d), base, false)





func _north_doorway(root: Node3D, oh: float, x: = INF, ow: = -1.0) -> void :
	var d: = _layout_size().y
	if not is_finite(x):
		x = exit_north_x
	if ow < 0.0:
		ow = exit_north_width
	var z: = - d / 2.0

	var bands: = 4
	for i in bands:
		var bh: = oh / bands
		var shade: = Color(0.15, 0.15, 0.18).lerp(Color(0.03, 0.03, 0.04), float(i) / float(bands - 1))
		_box(root, Vector3(x, bh * (i + 0.5), z - 0.02), Vector3(ow, bh, 0.04), _mat(null, shade), false, "DoorOpening")

	var fw: = 0.14
	var fd: = 0.16
	var wood: = _mat(null, Color(0.36, 0.24, 0.15))
	_box(root, Vector3(x - ow / 2 - fw / 2, (oh + fw) / 2, z + fd / 2), Vector3(fw, oh + fw, fd), wood, false, "DoorFrame")
	_box(root, Vector3(x + ow / 2 + fw / 2, (oh + fw) / 2, z + fd / 2), Vector3(fw, oh + fw, fd), wood, false, "DoorFrame")
	_box(root, Vector3(x, oh + fw / 2, z + fd / 2), Vector3(ow + fw * 2, fw, fd), wood, false, "DoorFrame")
	_box(root, Vector3(x, 0.02, z + fd / 2), Vector3(ow, 0.04, fd), wood, false, "DoorFrame")





func _daylight_tongue(root: Node3D, edge: Vector3, out: float, width: float) -> void :
	var sky: = Color(0.86, 0.92, 1.0)
	var glow: = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = sky
	glow.disable_fog = true


	if out < 0.0:
		_box(root, Vector3(edge.x, 0.9, edge.z + out * 2.05), Vector3(width, 1.8, 0.04), glow, false, "TongueDaylight")

	var img: = Image.create(8, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		var k: = float(y) / 63.0
		var a: = pow(1.0 - k, 1.6) * 0.55
		for x in 8:
			var side: = 1.0 - pow(absf(float(x) - 3.5) / 4.0, 3.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * side))
	var pm: = StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.albedo_color = sky
	pm.albedo_texture = ImageTexture.create_from_image(img)
	pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	pm.disable_fog = true
	var q: = MeshInstance3D.new()
	q.name = "TonguePool"
	var qm: = QuadMesh.new()
	qm.size = Vector2(width * 1.4, 4.2)
	qm.orientation = PlaneMesh.FACE_Y
	q.mesh = qm
	q.material_override = pm
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	q.position = Vector3(edge.x, 0.02, edge.z + out * (2.0 - 2.1))
	if out < 0.0:
		q.rotation.y = PI
	root.add_child(q)
	var lamp: = OmniLight3D.new()
	lamp.name = "TongueLight"
	lamp.light_color = sky
	lamp.light_energy = 1.6
	lamp.omni_range = 6.5
	lamp.position = Vector3(edge.x, 1.6, edge.z + out * 1.2)
	root.add_child(lamp)




func _floor_with_well(root: Node3D, fm: Material) -> void :
	var w: = _layout_size().x
	var d: = _layout_size().y
	var r: = stairwell
	var x0: = - w / 2
	var x1: = w / 2
	var z0: = - d / 2
	var z1: = d / 2
	var slabs: = [
		Rect2(x0, z0, w, r.position.y - z0), 
		Rect2(x0, r.end.y, w, z1 - r.end.y), 
		Rect2(x0, r.position.y, r.position.x - x0, r.size.y), 
		Rect2(r.end.x, r.position.y, x1 - r.end.x, r.size.y), 
	]
	for s: Rect2 in slabs:
		if s.size.x > 0.01 and s.size.y > 0.01:
			_box(root, Vector3(s.get_center().x, -0.1, s.get_center().y), Vector3(s.size.x, 0.2, s.size.y), fm, false)
	_collider(root, Vector3(0, -0.1, 0), Vector3(w, 0.2, d))
	var dd: = stairwell_depth
	var dark: = _mat(null, Color(0.5, 0.38, 0.26))
	var floor_dark: = _mat(null, Color(0.16, 0.12, 0.09))
	var c: = r.get_center()
	_box(root, Vector3(r.position.x - 0.05, - dd / 2, c.y), Vector3(0.1, dd, r.size.y), dark, false)
	_box(root, Vector3(r.end.x + 0.05, - dd / 2, c.y), Vector3(0.1, dd, r.size.y), dark, false)
	_box(root, Vector3(c.x, - dd / 2, r.position.y - 0.05), Vector3(r.size.x + 0.2, dd, 0.1), dark, false)
	if not stairwell_open_south:
		_box(root, Vector3(c.x, - dd / 2, r.end.y + 0.05), Vector3(r.size.x + 0.2, dd, 0.1), dark, false)
	_box(root, Vector3(c.x, - dd - 0.05, c.y), Vector3(r.size.x + 0.2, 0.1, r.size.y + 0.2), floor_dark, false)




func _back_spans(w: float) -> Array:
	if exit_north_width <= 0.0:
		return [[ - w / 2, w / 2]]
	return [[ - w / 2, exit_north_x - exit_north_width / 2.0], [exit_north_x + exit_north_width / 2.0, w / 2]]



func _floor_with_pools(root: Node3D, fm: Material) -> void :
	var slabs: Array = [Rect2( - _layout_size() / 2.0, _layout_size())]
	for r in water + floor_holes:
		slabs = _subtract(slabs, r)
	for s: Rect2 in slabs:
		if s.size.x > 0.01 and s.size.y > 0.01:
			_box(root, Vector3(s.get_center().x, -0.1, s.get_center().y), Vector3(s.size.x, 0.2, s.size.y), fm, true)



func _subtract(rects: Array, hole: Rect2) -> Array:
	var out: Array = []
	for r: Rect2 in rects:
		if not r.intersects(hole):
			out.append(r)
			continue
		var i: = r.intersection(hole)
		if i.position.y > r.position.y:
			out.append(Rect2(r.position.x, r.position.y, r.size.x, i.position.y - r.position.y))
		if i.end.y < r.end.y:
			out.append(Rect2(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y))
		if i.position.x > r.position.x:
			out.append(Rect2(r.position.x, i.position.y, i.position.x - r.position.x, i.size.y))
		if i.end.x < r.end.x:
			out.append(Rect2(i.end.x, i.position.y, r.end.x - i.end.x, i.size.y))
	return out





func _pools(root: Node3D, surface_y: = WATER_Y, bed_y: = WATER_BED) -> void :
	if water_style in ["cave", "cave_bright"]:
		for r: Rect2 in water:
			_cave_look(WaterShore.build(root, r, CAVE_LEVEL, CAVE_SHORES, 0.0, Vector2.ZERO, false, []), water_style == "cave_bright")
		return
	var mat: = (WATER_MAT as ShaderMaterial).duplicate() as ShaderMaterial
	mat.set_shader_parameter("shallow_width", Water.SHALLOW_WIDTH)
	mat.set_shader_parameter("warp", 0.0)
	mat.set_shader_parameter("margin", 0.15)
	mat.set_shader_parameter("edge", 0.06)
	mat.set_shader_parameter("shore_width", 0.2)
	mat.set_shader_parameter("foam", 0.15)
	mat.set_shader_parameter("sand", Vector3(0.88, 0.93, 0.97))
	mat.set_shader_parameter("deep_tint", Vector3(0.6, 0.84, 1.05))
	mat.set_shader_parameter("shallow_band", Vector3(0.6, 0.84, 1.05))
	mat.set_shader_parameter("shallow_tint", Vector3(0.6, 0.84, 1.05))


	mat.set_shader_parameter("water_roughness", 0.55)
	mat.set_shader_parameter("water_specular", 0.15)
	var margin: = float(mat.get_shader_parameter("margin"))
	for r: Rect2 in water:
		var c: = Vector3(r.get_center().x, 0.0, r.get_center().y)
		_collider(root, c + Vector3(0, bed_y - 0.25, 0), Vector3(r.size.x, 0.5, r.size.y), 1)
		var walls: Array = [r]
		for g: Rect2 in water_gaps:
			walls = _subtract(walls, g)
		for s: Rect2 in walls:
			if s.size.x > 0.01 and s.size.y > 0.01:
				_collider(root, Vector3(s.get_center().x, 1.5, s.get_center().y), 
					Vector3(s.size.x, 3.0, s.size.y), WATER_WALL)
		var mi: = MeshInstance3D.new()
		var pm: = PlaneMesh.new()
		pm.size = Vector2(r.size.x + margin * 2.0, r.size.y + margin * 2.0)
		mi.mesh = pm
		mi.material_override = mat
		mi.position = c + Vector3(0, surface_y, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		mi.set_instance_shader_parameter("centre", r.get_center())
		mi.set_instance_shader_parameter("half_size", r.size * 0.5)
		mi.set_instance_shader_parameter("beach_edges", Vector4.ZERO)




func _sea(root: Node3D) -> void :
	var mat: = (WATER_MAT as ShaderMaterial).duplicate() as ShaderMaterial
	mat.set_shader_parameter("warp", 0.0)
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = Vector2(54, 140)
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3(0, -2.5, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.set_instance_shader_parameter("centre", Vector2.ZERO)
	mi.set_instance_shader_parameter("half_size", Vector2(5000, 5000))





func _cave_look(shore: Node, bright: = false) -> void :
	for n in shore.find_children("*", "", true, false):
		if is_instance_valid(n) and n.has_meta("grass_lip"):
			n.queue_free()
		elif n is MeshInstance3D and n.material_override is ShaderMaterial\
		and (n.material_override as ShaderMaterial).shader == (WATER_MAT as ShaderMaterial).shader:
			var m: = (n.material_override as ShaderMaterial).duplicate() as ShaderMaterial
			m.set_shader_parameter("deep_tint", Vector3(0.28, 0.62, 0.9) if bright else Vector3(0.1, 0.22, 0.32))
			m.set_shader_parameter("shallow_tint", Vector3(0.55, 0.82, 0.95) if bright else Vector3(0.22, 0.32, 0.38))
			m.set_shader_parameter("shallow_band", Vector3(0.4, 0.75, 0.92) if bright else Vector3(0.12, 0.26, 0.34))
			m.set_shader_parameter("glint_strength", 0.35 if bright else 0.15)
			n.material_override = m
		elif bright and n is MeshInstance3D and n.material_override is StandardMaterial3D\
		and (n.material_override as StandardMaterial3D).albedo_color.is_equal_approx(WaterShore.BED_COLOR):
			(n.material_override as StandardMaterial3D).albedo_color = Color(0.42, 0.7, 0.9)
		elif n is MeshInstance3D and n.material_override is ShaderMaterial\
		and (n.material_override as ShaderMaterial).get_shader_parameter("albedo_tex") != null:

			var sm: = StandardMaterial3D.new()
			sm.albedo_color = Color(0.72, 0.84, 0.92) if bright else Color(0.13, 0.17, 0.2)
			sm.roughness = 1.0
			n.material_override = sm






func water_levels() -> Array:
	var out: Array = []
	if water_style in ["cave", "cave_bright"]:
		for r in water_rects():
			out.append({"rect": r, "level": CAVE_LEVEL})
	return out


func water_banks() -> Array:
	var out: Array = []
	for r in water_rects():
		out.append_array(Water.bank_strips(r, CAVE_SHORES))
	return out



func water_rects() -> Array:
	var o: = global_position
	var out: Array = []
	for r in water:
		out.append(Rect2(r.position.x + o.x, r.position.y + o.z, r.size.x, r.size.y))
	return out


func _build() -> void :
	_window_material = null
	var old: = get_node_or_null("_Generated")
	if old:
		remove_child(old)
		old.free()
	var root: = Node3D.new()
	root.name = "_Generated"
	add_child(root)
	var fm: = _mat(floor_texture, floor_tint)
	var wm: = _mat(wall_texture, wall_tint)
	var trim: = _mat(null, wall_tint.darkened(0.45))
	var w: = _layout_size().x
	var d: = _layout_size().y
	var h: = wall_height

	if stairwell.has_area():
		_floor_with_well(root, fm)
	elif water.is_empty() and floor_holes.is_empty():
		_box(root, Vector3(0, -0.1, 0), Vector3(w, 0.2, d), fm, true)
	else:
		_floor_with_pools(root, fm)
		_pools(root)
	if sea_outside:
		_sea(root)
	_floor_band(root)


	if exit_north_width > 0.0:
		var oh: = minf(2.2, h)
		for seg in _back_spans(w):
			var nsw: float = seg[1] - seg[0]
			if nsw <= 0.01:
				continue
			var ncx: float = (seg[0] + seg[1]) / 2.0
			_box(root, Vector3(ncx, h / 2, - d / 2 - 0.15), Vector3(nsw, h, 0.3), wm, true)

		_box(root, Vector3(exit_north_x, (h + oh) / 2, - d / 2 - 0.15), Vector3(exit_north_width, h - oh, 0.3), wm, false)
		if layout_quarter_turns != 2 and not cave_exit_light:
			_north_doorway(root, oh)
	else:
		_box(root, Vector3(0, h / 2, - d / 2 - 0.15), Vector3(w + 0.6, h, 0.3), wm, true)
	_box(root, Vector3( - w / 2 - 0.15, h / 2, 0), Vector3(0.3, h, d), wm, true)
	_box(root, Vector3(w / 2 + 0.15, h / 2, 0), Vector3(0.3, h, d), wm, true)
	if wainscot_height > 0.0:
		_wainscot(root)
	else:
		for seg in _back_spans(w):
			var sw: float = seg[1] - seg[0]
			if sw <= 0.01:
				continue
			_box(root, Vector3((seg[0] + seg[1]) / 2.0, 0.12, - d / 2 + 0.03), Vector3(sw, 0.24, 0.06), trim, false)
	if window_side > 0:
		_window(root)

	var segs: = [[ - w / 2, exit_x - exit_width / 2], [exit_x + exit_width / 2, w / 2]]
	if exit_width <= 0.0:
		segs = [[ - w / 2, w / 2]]
	for seg in segs:
		var sw: float = seg[1] - seg[0]
		if sw <= 0.01:
			continue
		var cx: float = (seg[0] + seg[1]) / 2.0
		var front_h: = 0.6 if layout_quarter_turns == 0 else h
		_box(root, Vector3(cx, front_h / 2.0, d / 2 + 0.15), Vector3(sw, front_h, 0.3), wm, false)
		_collider(root, Vector3(cx, 1.5, d / 2 + 0.15), Vector3(sw, 3, 0.3))
	if exit_width > 0.0 and layout_quarter_turns != 0:
		var oh: = minf(2.2, h)
		_box(root, Vector3(exit_x, (h + oh) / 2, d / 2 + 0.15), Vector3(exit_width, h - oh, 0.3), wm, false)
		var front_frame: = Node3D.new()
		front_frame.name = "FrontDoorway"
		front_frame.rotation.y = PI
		root.add_child(front_frame)
		_north_doorway(front_frame, oh, - exit_x, exit_width)

	if exit_width > 0.0:
		if cave_exit_light:
			_box(root, Vector3(exit_x, -0.1, d / 2 + 1.0), Vector3(exit_width, 0.2, 2.0), fm, true)
			_daylight_tongue(root, Vector3(exit_x, 0, d / 2), 1.0, exit_width)
		elif cave_exit:
			var void_mat: = StandardMaterial3D.new()
			void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			void_mat.albedo_color = Color.BLACK
			void_mat.disable_fog = true
			_box(root, Vector3(exit_x, -0.1, d / 2 + 1.0), Vector3(exit_width, 0.2, 2.0), void_mat, true)
		else:
			var mat_m: = _mat(null, Color(0.55, 0.22, 0.2))
			_box(root, Vector3(exit_x, 0.01, d / 2 - 0.45), Vector3(exit_width, 0.02, 0.8), mat_m, false)
			_box(root, Vector3(exit_x, -0.1, d / 2 + 1.0), Vector3(exit_width, 0.2, 2.0), fm, true)
		_collider(root, Vector3(exit_x - exit_width / 2 - 0.15, 1.5, d / 2 + 1.0), Vector3(0.3, 3, 2))
		_collider(root, Vector3(exit_x + exit_width / 2 + 0.15, 1.5, d / 2 + 1.0), Vector3(0.3, 3, 2))
		_collider(root, Vector3(exit_x, 1.5, d / 2 + 2.15), Vector3(exit_width, 3, 0.3))

	if exit_north_width > 0.0:
		if cave_exit_light:
			_daylight_tongue(root, Vector3(exit_north_x, 0, - d / 2), -1.0, exit_north_width)
		else:
			var nmat: = _mat(null, Color(0.55, 0.22, 0.2))
			_box(root, Vector3(exit_north_x, 0.01, - d / 2 + 0.45), Vector3(exit_north_width, 0.02, 0.8), nmat, false)
		_box(root, Vector3(exit_north_x, -0.1, - d / 2 - 1.0), Vector3(exit_north_width, 0.2, 2.0), fm, true)
		_collider(root, Vector3(exit_north_x - exit_north_width / 2 - 0.15, 1.5, - d / 2 - 1.0), Vector3(0.3, 3, 2))
		_collider(root, Vector3(exit_north_x + exit_north_width / 2 + 0.15, 1.5, - d / 2 - 1.0), Vector3(0.3, 3, 2))
		_collider(root, Vector3(exit_north_x, 1.5, - d / 2 - 2.15), Vector3(exit_north_width, 3, 0.3))
	for ie in inner_exits:
		_daylight_tongue(root, Vector3(ie.x, 0, ie.y), 1.0, ie.z)

	root.rotation.y = layout_quarter_turns * PI / 2.0

	if layout_quarter_turns != 0:
		for child in root.get_children():
			if child is MeshInstance3D and child.mesh is BoxMesh and child.material_override == wm:
				var at: Vector3 = root.basis * child.position
				if at.z > size.y / 2.0 and child.mesh.size.y > 0.6:
					child.mesh.size.y = 0.6
					child.position.y = 0.3
