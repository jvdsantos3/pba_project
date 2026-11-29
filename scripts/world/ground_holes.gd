extends MeshInstance3D










const WaterShore: = preload("res://scripts/world/water_shore.gd")
const Water: = preload("res://scripts/world/water.gd")
const PathMask: = preload("res://scripts/world/terrain/path_mask.gd")
const PLANE_SIZE: = 1200.0
const GROUND_LAYER: = 1 | 4
const LAND_THICKNESS: = 1.0
const SAFETY_Y: = -3.0

var _land: Node3D
var _floor: Node3D
var _hole_count: = 0
var holes: Array = []
var _plane: PlaneMesh
var _base_parts: Array = []
var _covers: = {}


func _ready() -> void :
	_floor = get_parent().get_node_or_null("Floor")
	add_to_group("ground_holes")
	set_holes(_scan_maps())



func _scan_maps() -> Array:
	var out: Array = []
	var dir: = DirAccess.open("res://data/maps")
	if dir == null:
		return out
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s" % f))
		if not d is Dictionary:
			continue
		for body in Water.bodies((d as Dictionary).get("water", []), f.get_basename()):
			var plateau: = false
			for rect: Rect2 in body.rects:
				if not is_zero_approx(PathMask.height_at(d, rect.get_center().x, rect.get_center().y)):
					plateau = true
					break
			if plateau:
				continue
			for h: Rect2 in Water.body_holes(body):
				out.append(h)
	return out



func set_holes(rects: Array) -> void :
	_hole_count = rects.size()
	holes = rects.duplicate()


	if _plane == null and mesh is PlaneMesh:
		_plane = mesh
	var side: float = _plane.size.x if _plane != null else PLANE_SIZE
	var parts: Array = [Rect2( - side * 0.5, - side * 0.5, side, side)]
	for i in _hole_count:
		parts = WaterShore.minus(parts, rects[i])




	_base_parts = parts
	_remesh()
	_rebuild_land(parts)
	if _floor != null:
		_floor.position.y = SAFETY_Y if _hole_count > 0 else 0.0






func set_cover(id: String, rects: Array) -> void :
	if rects.is_empty():
		_covers.erase(id)
	else:
		_covers[id] = rects
	_remesh()


func _remesh() -> void :
	if _plane == null:
		return
	if _hole_count == 0 and _covers.is_empty():
		mesh = _plane
		return
	var parts: Array = _base_parts
	for id in _covers:
		for r: Rect2 in _covers[id]:
			parts = WaterShore.minus(parts, r)
	mesh = _cut_mesh(parts, _ground_mat())



func _ground_mat() -> ShaderMaterial:
	if material_override is ShaderMaterial:
		return material_override
	if _plane != null and _plane.material is ShaderMaterial:
		return _plane.material
	if mesh is PrimitiveMesh and (mesh as PrimitiveMesh).material is ShaderMaterial:
		return (mesh as PrimitiveMesh).material
	return null






func _cut_mesh(parts: Array, mat: Material) -> ArrayMesh:
	var v: = PackedVector3Array()
	var n: = PackedVector3Array()
	var uv: = PackedVector2Array()
	for p: Rect2 in parts:
		if p.size.x <= 0.01 or p.size.y <= 0.01:
			continue
		var r: = p.grow(0.01)
		var a: = Vector3(r.position.x, 0, r.position.y)
		var b: = Vector3(r.end.x, 0, r.position.y)
		var c: = Vector3(r.end.x, 0, r.end.y)
		var d: = Vector3(r.position.x, 0, r.end.y)
		for q: Vector3 in [a, b, c, a, c, d]:
			v.append(q)
			n.append(Vector3.UP)
			uv.append(Vector2(q.x, q.z))
	var arr: = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	var m: = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if mat != null:
		m.surface_set_material(0, mat)
	return m



func _rebuild_land(parts: Array) -> void :
	if is_instance_valid(_land):
		_land.queue_free()
	_land = null
	if _hole_count == 0:
		return
	_land = Node3D.new()
	_land.name = "LandHoles"
	add_child(_land)
	for p: Rect2 in parts:
		if p.size.x <= 0.01 or p.size.y <= 0.01:
			continue
		var body: = StaticBody3D.new()
		body.collision_layer = GROUND_LAYER
		body.collision_mask = 0
		var cs: = CollisionShape3D.new()
		var bs: = BoxShape3D.new()
		bs.size = Vector3(p.size.x, LAND_THICKNESS, p.size.y)
		cs.shape = bs
		body.add_child(cs)
		body.position = Vector3(p.get_center().x, - LAND_THICKNESS * 0.5, p.get_center().y)
		_land.add_child(body)
