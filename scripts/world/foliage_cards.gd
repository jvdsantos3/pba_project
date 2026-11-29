extends Node3D

const Props: = preload("res://scripts/world/props.gd")
const SHADER: = preload("res://shaders/hgss_foliage.gdshader")
const GRASS: = "res://assets/sprites/foliage/pallet_roadside_atlas_v1.png"
const BUSHES: = "res://assets/sprites/foliage/pallet_bushes_atlas_v1.png"
static var _frames: = {}
var count: = 0
var bushes: = 0

static func frames(path: String, _columns: int, _rows: int) -> Array:
	if _frames.has(path): return _frames[path]
	var forest: = path == "res://assets/sprites/foliage/viridian/understory-v1.png"
	var style: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/foliage/viridian/understory-v1.json")) if forest else JSON.parse_string(FileAccess.get_file_as_string("res://data/foliage_styles.json")).pallet_2d
	var entries: Array = style.bush_frames if path == BUSHES else style.frames
	var texture: Texture2D = load(path)
	var result: = []
	for entry in entries:
		var mat: = ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("albedo_tex", texture)
		mat.set_shader_parameter("uv_rect", Vector4(entry.uv[0], entry.uv[1], entry.uv[2], entry.uv[3]))
		mat.set_shader_parameter("tint", Color(0.84, 0.88, 0.83))
		mat.set_shader_parameter("match_leaf_palette", true)
		mat.set_shader_parameter("leaf_shadow", Color.html(style.palette[0]))
		mat.set_shader_parameter("leaf_mid", Color.html(style.palette[1]))
		mat.set_shader_parameter("leaf_light", Color.html(style.palette[2]))
		mat.set_shader_parameter("sway", 0.035)
		result.append({"material": mat, "aspect": entry.aspect})
	_frames[path] = result
	return result




static func _sort(data: Dictionary) -> Dictionary:
	var default_atlas: = String(data.get("foliage_atlas", GRASS))
	var groups: = {}
	var stats: = {"flowers": 0, "planter": 0, "bushes": 0}
	for plant in data.get("foliage_cards", []):
		var atlas_path: = String(plant.get("atlas", default_atlas))
		var cx: = floori(float(plant.pos[0]) / 8.0)
		var cz: = floori(float(plant.pos[1]) / 8.0)
		var key: = "%s_%d_%d_%d" % [atlas_path.get_file(), plant.frame, cx, cz]
		var group = groups.get(key)
		if group == null:
			group = {"frame": int(plant.frame), "atlas": atlas_path, "count": 0, "rows": [], 
				"origin": Vector3((cx + 0.5) * 8, 0, (cz + 0.5) * 8)}
			groups[key] = group
		var s: = float(plant.height)
		var o: Vector3 = group.origin

		(group.rows as Array).append_array([s, 0.0, 0.0, float(plant.pos[0]) - o.x, 
			0.0, s, 0.0, float(plant.y) + 0.012, 0.0, 0.0, s, float(plant.pos[1]) - o.z])
		group.count += 1
		if plant.frame >= 4: stats.flowers += 1
		if plant.get("planter", false): stats.planter += 1
		if plant.get("wall_cover", false): stats.bushes += 1
	for key in groups:
		groups[key]["buffer"] = PackedFloat32Array(groups[key].rows)
	return {"groups": groups, "stats": stats}



func build(prop_root: Node3D, data: Dictionary, tick: = Callable(), off_thread: = Callable()) -> void :
	var sorted: = {}
	if off_thread.is_valid():
		if not await off_thread.call( func() -> void : sorted.merge(_sort(data))): return
	else:
		sorted = _sort(data)
	var groups: Dictionary = sorted.groups
	set_meta("flower_sprites", sorted.stats.flowers)
	set_meta("planter_flower_sprites", sorted.stats.planter)
	bushes += sorted.stats.bushes
	for key in groups:
		var group: Dictionary = groups[key]
		var frame: Dictionary = frames(group.atlas, 4, 2)[group.frame]
		var quad: = QuadMesh.new()
		quad.size = Vector2(float(frame.aspect), 1)
		quad.center_offset.y = 0.5
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		mm.instance_count = group.count
		mm.buffer = group.buffer
		var origin: Vector3 = group.origin
		var node: = MultiMeshInstance3D.new()
		node.name = "Cards_" + key
		node.position = origin
		node.multimesh = mm
		node.material_override = frame.material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 0.5
		Props.pallet_decor(node, true)
		add_child(node)
		count += mm.instance_count
		if tick.is_valid() and not await tick.call(): return
	var bush_atlas: = frames(BUSHES, 2, 2)
	for old in prop_root.get_children():


		if not is_instance_valid(old): continue
		if not old.has_meta("geoms"): continue
		var is_bush: = false
		for geom in old.get_meta("geoms"):
			is_bush = is_bush or (geom is MeshInstance3D and geom.mesh != null and geom.mesh.resource_path.contains("berry_bush_full.glb"))
		if not is_bush: continue
		for geom in old.get_meta("geoms"):
			geom.visible = false
		var at: Vector3 = old.global_position
		var index: = int(fposmod(sin(at.x * 127.1 + at.z * 311.7) * 43758.5453, 1.0) * 4) % 4
		var frame: Dictionary = bush_atlas[index]
		var quad: = QuadMesh.new()
		quad.size = Vector2(1.03, 1.03 / float(frame.aspect))
		quad.center_offset.y = quad.size.y / 2
		var bush: = MeshInstance3D.new()
		bush.name = "Bush2D"
		bush.mesh = quad
		bush.material_override = frame.material
		bush.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bush.extra_cull_margin = 0.6
		Props.pallet_decor(bush, true)
		old.add_child(bush)
		bushes += 1
		if tick.is_valid() and not await tick.call(): return
