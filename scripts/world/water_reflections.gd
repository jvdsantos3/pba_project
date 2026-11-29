extends Node














const WATER_MAT: = preload("res://resources/look/water.tres")
const REFLECT_SHADER: = preload("res://shaders/water_reflection.gdshader")

const REFLECT_DIST: = 3.0


const SSR_ON_DIST: = 25.0
const SSR_OFF_DIST: = 32.0

const WATER_Y: = 0.04
const GROUPS: = ["player", "npc", "wild", "companion"]



const MAX_BRIDGES: = 12




const OCCLUDE_EVERY: = 0.15
const WATER_LAYER_BIT: = 8

var _sky_top: = Color(-1, -1, -1)
var _sun_color: = Color(-1, -1, -1)
var _ssr_on: = false
var _ssr_t: = 0.0

var _refs: = {}



func apply_sky(env: Environment, sun: DirectionalLight3D = null) -> void :
	if env != null and env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		_sky_top = (env.sky.sky_material as ProceduralSkyMaterial).sky_top_color
		WATER_MAT.set_shader_parameter("sky_top", _sky_top)
	if sun != null:
		_sun_color = sun.light_color
		WATER_MAT.set_shader_parameter("sun_color", _sun_color)


func _process(delta: float) -> void :
	var env: = _active_env()
	var sun: = get_tree().get_first_node_in_group("sun") as DirectionalLight3D
	var top: = _sky_top
	if env != null and env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		top = (env.sky.sky_material as ProceduralSkyMaterial).sky_top_color
	if top != _sky_top or (sun != null and sun.light_color != _sun_color):
		apply_sky(env, sun)
	var rects: = _active_rects()
	var decks: = _deck_rects()
	_refresh(rects, decks)
	_ssr_proximity(delta, rects)




func _ssr_proximity(delta: float, rects: Array) -> void :
	if not Settings.is_high() or RenderingServer.get_current_rendering_method() != "forward_plus":
		return
	_ssr_t += delta
	if _ssr_t < 0.2:
		return
	_ssr_t = 0.0
	var cam: = get_viewport().get_camera_3d() if get_viewport() else null
	if cam == null:
		return
	var eye: = cam.global_position
	var radius: = SSR_OFF_DIST if _ssr_on else SSR_ON_DIST
	var want: = false
	for r in rects:
		var wy: float = Game.water_level_of(r, WATER_Y)
		var c: = Vector3(r.get_center().x, wy, r.get_center().y)
		var near: = Vector3(clampf(eye.x, r.position.x, r.end.x), wy, clampf(eye.z, r.position.y, r.end.y))
		if eye.distance_to(c) <= radius or eye.distance_to(near) <= radius:
			if cam.is_position_in_frustum(c) or cam.is_position_in_frustum(near):
				want = true
				break
	if want != _ssr_on:
		_ssr_on = want
		var env: = _active_env()
		if env != null:
			env.ssr_enabled = want



func _active_env() -> Environment:
	var vp: = get_viewport()
	if vp == null:
		return null
	var w: = vp.find_world_3d()
	return w.environment if w != null else null


func _active_rects() -> Array:
	if not is_inside_tree():
		return []
	return Game.water_rects()



func _deck_rects() -> Array:
	var t: = get_node_or_null("/root/Transitions")
	return t.bridge_rects() if t != null else []


static func _on_deck(decks: Array, x: float, z: float) -> bool:
	var p: = Vector2(x, z)
	for d: Rect2 in decks:
		if d.has_point(p):
			return true
	return false






const CELL: = 4.0
var _near: = {}
var _near_key: = 0


func _near_cells(rects: Array) -> Dictionary:
	var key: = hash(rects)
	if key != _near_key:
		_near_key = key
		_near = {}
		for r: Rect2 in rects:
			var g: = r.grow(REFLECT_DIST)
			for cx in range(floori(g.position.x / CELL), floori(g.end.x / CELL) + 1):
				for cz in range(floori(g.position.y / CELL), floori(g.end.y / CELL) + 1):
					_near[Vector2i(cx, cz)] = true
	return _near



func _refresh(rects: Array, decks: Array) -> void :
	var live: = {}
	if not rects.is_empty():
		var near: = _near_cells(rects)
		for body in _bodies():
			if not is_instance_valid(body) or not body.is_inside_tree():
				continue
			var pos: Vector3 = body.global_position
			if not near.has(Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))):
				continue
			if Water.distance_to_water(rects, pos.x, pos.z) > REFLECT_DIST:
				continue
			if _on_deck(decks, pos.x, pos.z):
				continue


			var sprites: = _sprites_of(body)
			if sprites.is_empty():
				continue
			var r: = _nearest_rect(rects, pos.x, pos.z)
			for spr in sprites:
				_update(body, spr, r, Vector2(pos.x, pos.z), decks)
				live[spr] = true
	for body in _refs.keys():
		if not live.has(body) or not is_instance_valid(body):
			var n = _refs[body].get("node")
			if is_instance_valid(n):
				n.queue_free()
			_refs.erase(body)


func _bodies() -> Array:
	var out: Array = []
	for g in GROUPS:
		out.append_array(get_tree().get_nodes_in_group(g))
	return out


func _sprite_of(body: Node) -> Sprite3D:
	for c in body.get_children():
		if c is Sprite3D:
			return c
	return null




func _sprites_of(body: Node) -> Array:
	var out: Array = []
	for c in body.get_children():
		if c is Sprite3D:
			if c.visible and c.texture != null:
				out.append(c)
		elif c is Node3D:
			out.append_array(_sprites_of(c))
	return out


func _nearest_rect(rects: Array, x: float, z: float) -> Rect2:
	var best: Rect2 = rects[0]
	var bd: = INF
	for r in rects:
		var p: = Vector2(clampf(x, r.position.x, r.end.x), clampf(z, r.position.y, r.end.y))
		var d: = p.distance_squared_to(Vector2(x, z))
		if d < bd:
			bd = d
			best = r
	return best





func _update(body: Node3D, spr: Sprite3D, r: Rect2, at: Vector2, decks: Array = []) -> void :
	var entry = _refs.get(spr)
	var node: MeshInstance3D
	var mat: ShaderMaterial
	var mesh: PlaneMesh
	if entry == null or not is_instance_valid(entry.get("node")):
		node = MeshInstance3D.new()
		node.name = "WaterReflection"
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mat = ShaderMaterial.new()
		mat.shader = REFLECT_SHADER
		mesh = PlaneMesh.new()
		mesh.orientation = PlaneMesh.FACE_Z
		node.mesh = mesh
		node.material_override = mat
		body.add_child(node)
		_refs[spr] = {"node": node, "mat": mat, "mesh": mesh}
	else:
		node = entry["node"]
		mat = entry["mat"]
		mesh = entry["mesh"]



	var wy: float = Game.water_level_of(r, WATER_Y)
	var pos: Vector3 = body.global_position
	node.global_position = Vector3(at.x, 2.0 * wy - pos.y - spr.position.y, at.y)
	mesh.center_offset = Vector3(0.0, - spr.offset.y * spr.pixel_size * spr.scale.y, 0.0)
	var hf: = maxi(1, spr.hframes)
	var vf: = maxi(1, spr.vframes)
	var tex: = spr.texture
	var size: = Vector2(float(tex.get_width()) / hf, float(tex.get_height()) / vf) * spr.pixel_size
	size *= Vector2(spr.scale.x, spr.scale.y)
	if mesh.size != size:
		mesh.size = size

	var col: = spr.frame % hf
	var row: = spr.frame / hf
	mat.set_shader_parameter("albedo_tex", spr.texture)
	mat.set_shader_parameter("uv_rect", Vector4(float(col) / hf, float(row) / vf, 1.0 / hf, 1.0 / vf))
	mat.set_shader_parameter("tint", spr.modulate)
	var fx = body.get("_fx_tint")
	mat.set_shader_parameter("wash", fx if fx is Color else Color(1, 1, 1, 0))
	mat.set_shader_parameter("flip_h", spr.flip_h)
	mat.set_shader_parameter("water_y", wy)
	mat.set_shader_parameter("water_centre", r.get_center())
	mat.set_shader_parameter("water_half", r.size * 0.5)

	var boxes: = PackedVector4Array()
	for d: Rect2 in decks:
		if boxes.size() >= MAX_BRIDGES:
			break
		boxes.append(Vector4(d.get_center().x, d.get_center().y, d.size.x * 0.5, d.size.y * 0.5))
	while boxes.size() < MAX_BRIDGES:
		boxes.append(Vector4(0.0, 0.0, -1.0, -1.0))
	var entry2: Dictionary = _refs[spr]
	entry2["occ_t"] = float(entry2.get("occ_t", 0.0)) - get_process_delta_time()
	if float(entry2["occ_t"]) <= 0.0:
		entry2["occ_t"] = OCCLUDE_EVERY + randf() * 0.05

		var inner: = r.grow( - minf(0.4, minf(r.size.x, r.size.y) * 0.25))
		var seen: = Vector2(clampf(at.x, inner.position.x, inner.end.x), clampf(at.y, inner.position.y, inner.end.y))
		node.visible = not _occluded(body, Vector3(seen.x, wy + 0.05, seen.y))
	mat.set_shader_parameter("bridge_count", mini(decks.size(), MAX_BRIDGES))
	mat.set_shader_parameter("bridge_rects", boxes)
	var cam: = get_viewport().get_camera_3d() if get_viewport() else null
	if cam != null:
		mat.set_shader_parameter("cam_vp", cam.get_camera_projection() * Projection(cam.global_transform.affine_inverse()))




func _occluded(body: Node3D, point: Vector3) -> bool:
	var vp: = get_viewport()
	var cam: = vp.get_camera_3d() if vp else null
	var p: = Dialogue.player()
	if cam == null or p == null or not (p is CollisionObject3D):
		return false
	var q: = PhysicsRayQueryParameters3D.create(cam.global_position, point)
	q.collision_mask = int(p.collision_mask) & ~ WATER_LAYER_BIT
	var skip: Array[RID] = []
	for b in _bodies():
		if b is CollisionObject3D:
			skip.append(b.get_rid())
	q.exclude = skip
	return not vp.find_world_3d().direct_space_state.intersect_ray(q).is_empty()






static func visible_fraction(eye: Vector3, feet: Vector3, water_y: float, r: Rect2, height: = 1.6) -> float:
	var at: = Vector2(feet.x, feet.z)
	if feet.y - water_y > 0.1 and not r.has_point(at):
		return 0.0
	const N: = 16
	var hits: = 0
	for i in N:
		var y: = feet.y + height * float(i) / float(N - 1)
		var mirror: = Vector3(feet.x, 2.0 * water_y - y, feet.z)
		var denom: = mirror.y - eye.y
		if denom > -0.0001:
			continue
		var t: = (water_y - eye.y) / denom
		if t <= 0.0 or t >= 1.0:
			continue
		var cross: = eye + (mirror - eye) * t
		if r.has_point(Vector2(cross.x, cross.z)):
			hits += 1
	return float(hits) / float(N)
