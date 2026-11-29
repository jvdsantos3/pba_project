@tool
extends Node3D














signal built
signal decorated

const Props: = preload("res://scripts/world/props.gd")
const AsyncAssets: = preload("res://scripts/async_assets.gd")
const LEDGE_SCRIPT: = "res://scripts/world/ledge.gd"
const TEX_GRASS: = preload("res://assets/textures/ground_grass.png")
const GROUND_SHADER: = preload("res://shaders/ground.gdshader")
const CliffWall: = preload("res://scripts/world/terrain/cliff_wall.gd")
const GrassLip: = preload("res://scripts/world/terrain/grass_lip.gd")
const Steps: = preload("res://scripts/world/terrain/steps.gd")
const PathMask: = preload("res://scripts/world/terrain/path_mask.gd")
const Raised: = preload("res://scripts/world/terrain/raised.gd")
const WATER_MAT: = preload("res://resources/look/water.tres")
const SUN_SHAFT: = preload("res://scripts/world/sun_shaft.gd")
const VOLCANO: = preload("res://scripts/world/volcano.gd")
const ROOFS: = {
	"red": "res://assets/models/kenney/suburban/Textures/colormap_roof_red.png", 
	"slate": "res://assets/models/kenney/suburban/Textures/colormap_roof_slate.png", 
	"blue": "res://assets/models/kenney/suburban/Textures/colormap_roof_blue.png", 
	"green": "res://assets/models/kenney/suburban/Textures/colormap_roof_green.png", 
}
const RAMP_SLOPE: = 2.8
const EDGE_WALL: = 1.6
const RAMP_WALL_MIN_DROP: = 0.2
const GROUND_LAYERS: = 1 | 4

const WATER_LAYER: = 8


const BENCH_MODELS: = ["hgss/common/bench", "hgss/common/camp_bench", 
	"hgss/common/log_bench", "hgss/common/stone_bench"]

@export_file("*.json") var map_file: = ""
@export var rebuild: = false:
	set(v):
		rebuild = false
		if v and is_inside_tree():
			build()
@export var tree_view_range: = 70.0


@export var mask_dir: = "res://data/masks"


@export var frame_budget: = 120


@export var frame_ms: = 8.0


const MOBILE_FRAME_MS: = 4.0

const GL_BUDGET: = 30

var data: = {}
var is_built: = false
var is_decorated: = false
var boosted: = false
var _held: Array = []
var _paced: = false
var canopy: Node3D
var backdrop: MeshInstance3D
var _root: Node3D
var _rng: = RandomNumberGenerator.new()


var _col_sinks: = {}
const COLLIDER_CELL: = 32.0
var _budget: = 0
var _work_usec: = 0
var _max_work: = 0
var _per_frame: = 0
var _limit_usec: = 0


func _ready() -> void :
	build()





static var _prefetch: = {}
const PREFETCH_IN_FLIGHT: = 2


static func prefetch(path: String) -> void :
	if _prefetch.has(path) or not OS.has_feature("threads") or not FileAccess.file_exists(path):
		return
	var out: Array = []
	var task: = WorkerThreadPool.add_task( func() -> void :
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		out.append(d)


		var extra: = _warm_extra(d, path) if d is Dictionary else {"res": [], "images": {}}
		out.append((_model_paths(d) if d is Dictionary else []) + (extra.res as Array))
		out.append(extra.images))
	_prefetch[path] = {"task": task, "out": out, "models": []}








static func prefetch_done(path: String) -> bool:
	var e = _prefetch.get(path)
	if e == null:
		return true
	if not WorkerThreadPool.is_task_completed(int(e.task)):
		return false


	var todo: Array = e.out[1] if (e.out as Array).size() > 1 else []
	var flying: = 0
	for mp: String in e.models:
		if ResourceLoader.load_threaded_get_status(mp) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			flying += 1
	var next: = int(e.get("next", 0))
	while flying < PREFETCH_IN_FLIGHT and next < todo.size():
		var mp: = String(todo[next])
		next += 1
		if ResourceLoader.exists(mp) and ResourceLoader.load_threaded_request(mp) == OK:
			(e.models as Array).append(mp)
			flying += 1
	e["next"] = next
	return flying == 0 and next >= todo.size()







static func _warm_extra(d: Dictionary, map_path: String) -> Dictionary:
	var res: = {}
	var cards: = {}
	var stack: Array = [d]
	while not stack.is_empty():
		var o = stack.pop_back()
		if o is Array:
			for v in o:
				if v is Dictionary or v is Array:
					stack.append(v)
		elif o is Dictionary:
			for k in o:
				var v = o[k]
				if v is Dictionary or v is Array:
					stack.append(v)
				elif v is String and v != "":
					if v.begins_with("res://") and (v.ends_with(".png") or v.ends_with(".tres")) and not v.contains("/data/masks/"):
						res[v] = true
					elif k == "tex":
						res["res://assets/textures/paving/%s.png" % v] = true
						res["res://assets/textures/%s.png" % v] = true
					elif k == "tree_card":
						cards[v] = true
	if not cards.is_empty():
		for manifest in ["res://assets/sprites/foliage/trees/v3/manifest.json", "res://assets/sprites/foliage/trees/viridian/manifest.json"]:
			var m = JSON.parse_string(FileAccess.get_file_as_string(manifest))
			if m is Dictionary:
				for tree in m.get("trees", []):
					if cards.has(tree.get("id", "")) and tree.has("texture"):
						res[String(tree.texture)] = true
	if d.has("foliage_cards"):
		res["res://assets/sprites/foliage/pallet_roadside_atlas_v1.png"] = true
		res["res://assets/sprites/foliage/pallet_bushes_atlas_v1.png"] = true
	var images: = {}
	var zid: = map_path.get_file().get_basename()
	for i in 8:
		var mp: = PathMask.mask_file(zid, i)
		if not FileAccess.file_exists(mp):
			break
		var img: = PathMask.decode(mp)
		if img != null:
			images[mp] = img
	var sdf: Variant = d.get("water_sdf", null)
	if sdf is Dictionary and sdf.has("path"):
		var simg: = PathMask.decode(String(sdf.path))
		if simg != null:
			images[String(sdf.path)] = simg
	return {"res": res.keys(), "images": images}




static func _model_paths(d: Dictionary) -> Array:
	var seen: = {}
	var stack: Array = [d]
	while not stack.is_empty():
		var o = stack.pop_back()
		if o is Array:
			for v in o:
				if v is Dictionary or v is Array:
					stack.append(v)
		elif o is Dictionary:
			var root: = String(o.get("root", ""))
			for k in o:
				var v = o[k]
				if k == "model" and v is String and v != "":
					seen[Props.model_path(v, root)] = true
				elif k == "models" and v is Array:
					for m in v:
						if m is String:
							seen[Props.model_path(m, root)] = true
				elif v is Dictionary or v is Array:
					stack.append(v)
	return seen.keys()





static func drain_prefetch() -> void :
	for path in _prefetch:
		AsyncAssets.abandon(_prefetch[path].models, [int(_prefetch[path].task)])
	_prefetch.clear()


static var _held_last: Array = []


static func _take_prefetched(path: String) -> Variant:
	var e = _prefetch.get(path)
	if e == null:
		return null
	_prefetch.erase(path)
	WorkerThreadPool.wait_for_task_completion(int(e.task))
	var warm: = {}
	for mp: String in e.models:
		if ResourceLoader.load_threaded_get_status(mp) == ResourceLoader.THREAD_LOAD_LOADED:
			warm[mp] = ResourceLoader.load_threaded_get(mp)
	Props.adopt(warm)
	_held_last = warm.values()
	if (e.out as Array).size() > 2 and e.out[2] is Dictionary:
		PathMask.warm(e.out[2])
	return e.out[0] if not (e.out as Array).is_empty() else null


func build() -> void :
	is_built = false
	is_decorated = false
	var old: = get_node_or_null("_Generated")
	if old:
		remove_child(old)
		old.free()
	_root = Node3D.new()
	_root.name = "_Generated"
	add_child(_root)
	_col_sinks.clear()
	var parsed = _take_prefetched(map_file)
	_held = _held_last
	_held_last = []
	if not parsed is Dictionary:
		parsed = JSON.parse_string(FileAccess.get_file_as_string(map_file))
	if not parsed is Dictionary:
		push_error("world_builder: cannot read %s" % map_file)
		return
	data = parsed
	_rng.seed = hash(map_file)
	var gl: = _on_gl() and frame_budget > 0
	_per_frame = GL_BUDGET if gl else frame_budget
	_paced = OS.has_feature("mobile") or "--mobile-build" in OS.get_cmdline_user_args() + OS.get_cmdline_args()
	var slice_ms: = MOBILE_FRAME_MS if _paced else frame_ms
	_limit_usec = int(minf(frame_ms, slice_ms) * 1000.0 * (0.5 if gl else 1.0))
	_new_frame()

	var _p1_tag: String = map_file.get_file().get_basename()
	var _p1_all: = Time.get_ticks_usec()
	var _p1_f0: = Engine.get_frames_drawn()
	var _p1_t: = Time.get_ticks_usec()
	var _p1_f: = Engine.get_frames_drawn()

	await _plateaus()
	P1Prof.step(_p1_tag, "plateaus", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _ledge_lines()
	P1Prof.step(_p1_tag, "ledges", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _paths()
	P1Prof.step(_p1_tag, "paths", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _paving()
	P1Prof.step(_p1_tag, "paving", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _raised()
	P1Prof.step(_p1_tag, "raised", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _courts()
	P1Prof.step(_p1_tag, "courts", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _pads()
	P1Prof.step(_p1_tag, "pads", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _water()
	P1Prof.step(_p1_tag, "water", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _bridges()
	P1Prof.step(_p1_tag, "bridges", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _buildings()
	P1Prof.step(_p1_tag, "buildings", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _fences()
	P1Prof.step(_p1_tag, "fences", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _props()
	P1Prof.step(_p1_tag, "props", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	_walls()
	P1Prof.step(_p1_tag, "walls", _p1_t, _p1_f)
	P1Prof.step(_p1_tag, "BUILD playable", _p1_all, _p1_f0)
	P1Prof.span("%s longest playable frame" % _p1_tag, _max_work)
	for spot in data.get("firefly_spots", []):
		var swarm: = preload("res://scripts/world/lamp_fireflies.gd").new()
		swarm.require_lamp = false
		swarm.radius = float(spot.get("radius", 1.8))
		swarm.count = int(spot.get("count", 12))
		swarm.zone_id = String(data.id)
		swarm.position = Vector3(spot.pos[0], float(spot.get("y", 0.7)), spot.pos[1])
		_root.add_child(swarm)
	for secret in data.get("secret_clearings", []):
		var room = load("res://scripts/world/secret_clearing.gd").new()
		room.config = secret
		_root.add_child(room)
	is_built = true
	built.emit()

	_max_work = 0
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _backdrop()
	P1Prof.step(_p1_tag, "backdrop", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _tree_lines()
	P1Prof.step(_p1_tag, "tree_lines", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _trees()
	P1Prof.step(_p1_tag, "trees", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _canopy()
	P1Prof.step(_p1_tag, "canopy", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _flowers()
	P1Prof.step(_p1_tag, "flowers", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _scatter()
	P1Prof.step(_p1_tag, "scatter", _p1_t, _p1_f)
	_p1_t = Time.get_ticks_usec();_p1_f = Engine.get_frames_drawn()
	await _sun_shafts()
	P1Prof.step(_p1_tag, "sun_shafts", _p1_t, _p1_f)
	_volcanoes()
	P1Prof.step(_p1_tag, "BUILD decorated", _p1_all, _p1_f0)
	P1Prof.span("%s longest visual frame" % _p1_tag, _max_work)
	_held = []
	is_decorated = true
	decorated.emit()



func _on_gl() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


func _new_frame() -> void :
	_budget = _per_frame
	_work_usec = Time.get_ticks_usec()
	_pace()








const FRAME_OK_USEC: = 17500
const SLICE_MIN: = 600
const SLICE_UP: = 120
static var _slice_usec: = 1500
static var _pace_frame: = -1
static var _pace_usec: = 0


var urgent: = false


func _pace() -> void :
	var f: = Engine.get_process_frames()
	if f == _pace_frame:
		return
	var now: = Time.get_ticks_usec()
	if f == _pace_frame + 1:
		if now - _pace_usec > FRAME_OK_USEC:
			_slice_usec = maxi(SLICE_MIN, int(_slice_usec * 0.6))
		else:
			_slice_usec = mini(_limit_usec, _slice_usec + SLICE_UP)
	_pace_frame = f
	_pace_usec = now



func _slice() -> int:
	if boosted or urgent or not _paced:
		return _limit_usec
	return mini(_limit_usec, _slice_usec)





func boost_build() -> void :
	if Engine.is_editor_hint() or frame_budget <= 0:
		return
	boosted = true
	_per_frame = maxi(_per_frame, 900)
	_limit_usec = maxi(_limit_usec, 40000)







func prewarm_programs() -> void :
	if not _on_gl() or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var parent: = get_viewport()
	if parent == null or parent.world_3d == null:
		return
	var r: Array = data.get("rect", [])
	if r.size() < 4:
		return
	var centre: = Vector3(float(r[0]) + float(r[2]) * 0.5, 0.0, float(r[1]) + float(r[3]) * 0.5)
	var reach: = maxf(float(r[2]), float(r[3])) + 40.0
	var sub: = SubViewport.new()
	sub.size = Vector2i(8, 8)
	sub.render_target_update_mode = SubViewport.UPDATE_ONCE
	sub.own_world_3d = false
	var cam: = Camera3D.new()
	cam.fov = 75.0
	cam.far = reach * 3.0
	cam.near = 0.05
	sub.add_child(cam)
	add_child(sub)
	cam.global_position = centre + Vector3(0.0, reach, 0.0)
	cam.look_at(centre, Vector3.FORWARD)
	await get_tree().process_frame
	if is_instance_valid(sub):
		sub.queue_free()











func _tick() -> bool:
	if Engine.is_editor_hint() or frame_budget <= 0:
		return true
	if not is_inside_tree():
		return false
	_budget -= 1
	var work: = Time.get_ticks_usec() - _work_usec
	var limit: = _slice()
	if work < limit and (_budget > 0 or work * 2 < limit):
		return true
	_max_work = maxi(_max_work, work)
	if work > limit * 2 and work > 8000:
		P1Prof.span("%s slice overrun (tick)" % map_file.get_file().get_basename(), work)
	await get_tree().process_frame
	_new_frame()
	return is_inside_tree()


func _group(n: String) -> Node3D:
	var g: = Node3D.new()
	g.name = n
	_root.add_child(g)
	return g




func height_at(x: float, z: float) -> float:
	return PathMask.height_at(data, x, z)


func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), height_at(float(a[0]), float(a[1])), float(a[1]))




func _ground_mat() -> ShaderMaterial:
	var gm: = ShaderMaterial.new()
	gm.shader = GROUND_SHADER
	gm.set_shader_parameter("albedo_tex", TEX_GRASS)
	_terrain_transition(gm)
	return gm


func _terrain_transition(mat: ShaderMaterial) -> void :
	var transition: Dictionary = data.get("look", {}).get("terrain_transition", {})
	mat.set_shader_parameter("biome_strength", float(transition.get("strength", 0.0)))



	var axis: = Vector2(0.0, 1.0)
	var se: = Vector2(float(transition.get("start_z", -350.0)), float(transition.get("end_z", -383.0)))
	if transition.has("start_x"):
		axis = Vector2(1.0, 0.0)
		se = Vector2(float(transition.start_x), float(transition.end_x))
	if se.x < se.y:
		axis = - axis
		se = - se
	mat.set_shader_parameter("biome_axis", axis)
	mat.set_shader_parameter("biome_z", se)



func _plateau_top(p: Dictionary) -> Material:
	if String(p.get("top", "")) != "rock":
		return _ground_mat()
	var rm: = StandardMaterial3D.new()
	rm.albedo_color = Color("#7d7566")
	rm.roughness = 0.95
	return rm


func _plane(parent: Node3D, center: Vector3, size: Vector2, mat: Material) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _box_mesh(parent: Node3D, center: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = center
	parent.add_child(mi)
	return mi






func _plateaus() -> void :
	var plist: Array = data.get("plateaus", [])
	if plist.is_empty():
		return
	var g: = _group("Terraces")
	for p in plist:
		var top: = _plateau_top(p)
		var r: Array = p.rect
		var h: = float(p.h)
		var c: = Vector3(r[0] + r[2] / 2.0, 0, r[1] + r[3] / 2.0)
		var block: = Node3D.new()
		block.name = String(p.id).to_pascal_case()
		g.add_child(block)
		if p.has("round_rim"):
			preload("res://scripts/world/terrain/round_rim.gd").place(block, p, top)
			continue

		if float(p.get("bevel", 0.0)) > 0.0:
			var built: Dictionary = Raised.build([r], h, float(p.bevel))
			var surface: = MeshInstance3D.new()
			surface.name = "GrassSlope"
			surface.mesh = built.mesh
			surface.material_override = top
			block.add_child(surface)
			var body: = StaticBody3D.new()
			body.collision_layer = GROUND_LAYERS
			var shape: = CollisionShape3D.new()
			shape.shape = built.shape
			body.add_child(shape)
			block.add_child(body)
			continue


		if _inset_ramps(p).is_empty():
			_plane(block, c + Vector3(0, h + 0.002, 0), Vector2(r[2], r[3]), top)
		else:
			for tr: Rect2 in _top_rects(p):
				_plane(block, Vector3(tr.get_center().x, h + 0.002, tr.get_center().y), tr.size, top)
		await _earth_walls(block, p, h)
		if _inset_ramps(p).is_empty():
			Props.wall(block, c + Vector3(0, h / 2.0, 0), Vector3(r[2], h, r[3])).collision_layer = GROUND_LAYERS
		else:
			for tr: Rect2 in _top_rects(p):
				Props.wall(block, Vector3(tr.get_center().x, h / 2.0, tr.get_center().y), 
					Vector3(tr.size.x, h, tr.size.y)).collision_layer = GROUND_LAYERS
		if not bool(p.get("low_rim", false)):

			block.set_meta("geoms", block.find_children("*", "GeometryInstance3D", true, false))
			block.set_meta("rect", Rect2(r[0], r[1], r[2], r[3]))
			block.set_meta("height", h + 1.5)
			block.set_meta("back_z", float(r[1]))
			block.add_to_group("fade_building")
			Props.register_fader(block, Rect2(r[0], r[1], r[2], r[3]))


		if not bool(p.get("no_edge_walls", false)):
			_edge_walls(block, p, h)
		for s in p.get("ramps", []):
			if bool(s.get("inset", false)):
				_inset_ramp(block, p, s)
			else:
				_ramp(block, p, s)
		for l in p.get("ledges", []):
			_ledge(block, p, l)
		if not await _tick():
			return


func _inset_ramps(p: Dictionary) -> Array:
	var out: Array = []
	for s in p.get("ramps", []):
		if bool(s.get("inset", false)):
			out.append(s)
	return out



func _rect_minus(rects: Array, hole: Rect2) -> Array:
	var out: Array = []
	for r: Rect2 in rects:
		if not r.intersects(hole):
			out.append(r)
			continue
		var ix0: = maxf(r.position.x, hole.position.x)
		var iz0: = maxf(r.position.y, hole.position.y)
		var ix1: = minf(r.end.x, hole.end.x)
		var iz1: = minf(r.end.y, hole.end.y)
		if iz0 > r.position.y:
			out.append(Rect2(r.position.x, r.position.y, r.size.x, iz0 - r.position.y))
		if iz1 < r.end.y:
			out.append(Rect2(r.position.x, iz1, r.size.x, r.end.y - iz1))
		if ix0 > r.position.x and iz1 > iz0:
			out.append(Rect2(r.position.x, iz0, ix0 - r.position.x, iz1 - iz0))
		if ix1 < r.end.x and iz1 > iz0:
			out.append(Rect2(ix1, iz0, r.end.x - ix1, iz1 - iz0))
	return out



func _top_rects(p: Dictionary) -> Array:
	var r: Array = p.rect
	var rects: Array = [Rect2(r[0], r[1], r[2], r[3])]
	for s in _inset_ramps(p):
		var probe: = PathMask.inset_probe(p, s)
		var base: = _height_excluding(probe.x, probe.y, p)
		rects = _rect_minus(rects, PathMask.inset_rect(p, s, base))

	return rects.filter( func(tr: Rect2) -> bool: return tr.size.x >= 0.01 and tr.size.y >= 0.01)



func _cuts(p: Dictionary) -> Dictionary:
	var cuts: = {}
	for s in p.get("ramps", []):
		if bool(s.get("inset", false)):
			var r: Array = p.rect
			var probe: = PathMask.inset_probe(p, s)
			var base: = _height_excluding(probe.x, probe.y, p)
			var strip: = PathMask.inset_rect(p, s, base)


			var side_range: Array = [strip.position.x, strip.end.x] if s.side in ["n", "s"] else [strip.position.y, strip.end.y]
			cuts[s.side] = cuts.get(s.side, []) + [side_range]
			var from: String = String(s.get("from", "w"))
			var from_range: Array = [strip.position.x, strip.end.x] if from in ["n", "s"] else [strip.position.y, strip.end.y]
			cuts[from] = cuts.get(from, []) + [from_range]
		elif s.has("at"):
			cuts[s.side] = cuts.get(s.side, []) + [[float(s.at) - float(s.width) / 2.0, float(s.at) + float(s.width) / 2.0]]
	for l in p.get("ledges", []):
		cuts[l.side] = cuts.get(l.side, []) + [[float(l.from), float(l.to)]]
	var r: Array = p.rect
	for side in p.get("open", []):
		var horizontal: bool = side == "n" or side == "s"
		var a: float = r[0] if horizontal else r[1]
		var b: float = r[0] + r[2] if horizontal else r[1] + r[3]
		cuts[side] = cuts.get(side, []) + [[a, b]]
	return cuts




var _cliff_mat_cache: ShaderMaterial


func _cliff_mat() -> ShaderMaterial:
	var pal: Dictionary = data.get("look", {}).get("cliff_palette", {})
	if pal.is_empty():
		return CliffWall.material()
	if _cliff_mat_cache == null:
		_cliff_mat_cache = CliffWall.material().duplicate() as ShaderMaterial
		for k in pal:
			_cliff_mat_cache.set_shader_parameter(String(k), Color(String(pal[k])))
	return _cliff_mat_cache



func _earth_walls(block: Node3D, p: Dictionary, h: float) -> void :
	if p.has("masonry"):
		preload("res://scripts/world/garden_wall.gd").build(block, {
			"id": String(p.id) + "_retaining", "segments": p.masonry, "height": h + 0.56, 
			"width": 0.3, "stone_length": 0.75, "courses": 10, "color": "#c6c7c7"}, 0.0)
		return
	var r: Array = p.rect
	var top_at: = func(_x: float, _z: float) -> float: return h
	var base_at: = func(x: float, z: float) -> float: return _height_excluding(x, z, p)
	var lines: Array = CliffWall.outline(Rect2(r[0], r[1], r[2], r[3]), _cuts(p), 0.25 if p.get("low_rim", false) else 0.8)




	var meshes: Array = []
	if _off_thread_ok():
		var id_hash: = hash(String(p.id))
		if not await _run_off_thread( func() -> void :
			for j in lines.size():
				meshes.append(CliffWall.build(lines[j].points, lines[j].normals, lines[j].closed, top_at, base_at, id_hash + j))):
			return
	var i: = 0
	for line in lines:
		var wall_seed: = hash(String(p.id)) + i
		var mi: = MeshInstance3D.new()
		mi.name = "Wall%d" % i
		mi.mesh = meshes[i] if i < meshes.size() else CliffWall.build(line.points, line.normals, line.closed, top_at, base_at, wall_seed)
		mi.material_override = _cliff_mat()
		block.add_child(mi)
		if data.get("look", {}).get("cliff_lip", true):
			block.add_child(GrassLip.build(line.points, line.normals, top_at, wall_seed + 100, 4.0 if p.get("low_rim", false) else 10.0))
		i += 1
		if not await _tick():
			return



func _edge_walls(parent: Node3D, p: Dictionary, h: float) -> void :
	var r: Array = p.rect
	for side in ["n", "s", "w", "e"]:
		var horizontal: bool = side == "n" or side == "s"
		var a: float = r[0] if horizontal else r[1]
		var b: float = r[0] + r[2] if horizontal else r[1] + r[3]
		var fixed: float = (r[1] if side == "n" else r[1] + r[3]) if horizontal else (r[0] if side == "w" else r[0] + r[2])
		var cuts: Array = _cuts(p).get(side, [])
		cuts.sort_custom( func(u, v): return u[0] < v[0])
		var segs: Array = []
		var cur: = a
		for cut in cuts:
			if cut[0] > cur:
				segs.append([cur, cut[0]])
			cur = maxf(cur, cut[1])
		if cur < b:
			segs.append([cur, b])
		for sg in segs:
			var mid: float = (sg[0] + sg[1]) / 2.0
			var len: float = sg[1] - sg[0]
			var center: = Vector3(mid, h + EDGE_WALL / 2.0, fixed) if horizontal else Vector3(fixed, h + EDGE_WALL / 2.0, mid)
			var size: = Vector3(len, EDGE_WALL, 0.2) if horizontal else Vector3(0.2, EDGE_WALL, len)
			Props.wall(parent, center, size)




func _ramp(parent: Node3D, p: Dictionary, s: Dictionary) -> void :
	var r: Array = p.rect
	var h: = float(p.h)
	var side: String = s.side
	var w: = float(s.width)
	var at: = float(s.at)
	var out: = {"n": Vector3(0, 0, -1), "s": Vector3(0, 0, 1), "w": Vector3(-1, 0, 0), "e": Vector3(1, 0, 0)}[side] as Vector3
	var edge: Vector3
	match side:
		"n": edge = Vector3(at, 0, r[1])
		"s": edge = Vector3(at, 0, r[1] + r[3])
		"w": edge = Vector3(r[0], 0, at)
		_: edge = Vector3(r[0] + r[2], 0, at)
	var probe: = edge + out * 0.5
	var base: = _height_excluding(probe.x, probe.z, p)
	var rise: = h - base
	var run: = rise * RAMP_SLOPE
	var lateral: = Vector3(absf(out.z), 0, absf(out.x))
	var top_a: = edge + lateral * (w / 2.0) + Vector3(0, h, 0)
	var top_b: = edge - lateral * (w / 2.0) + Vector3(0, h, 0)
	var foot_a: = top_a + out * run + Vector3(0, - rise, 0)
	var foot_b: = top_b + out * run + Vector3(0, - rise, 0)
	var under_a: = top_a + Vector3(0, - rise, 0)
	var under_b: = top_b + Vector3(0, - rise, 0)
	var surf: = MeshInstance3D.new()
	surf.name = "RampSurface"
	var grassy: = String(s.get("surface", "")) == "grass"
	if grassy:
		var terrain: = SurfaceTool.new()
		terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
		Raised._tri(terrain, top_a, top_b, foot_b, Vector3.UP)
		Raised._tri(terrain, top_a, foot_b, foot_a, Vector3.UP)
		surf.mesh = terrain.commit()
		surf.material_override = _ground_mat()
	else:
		surf.mesh = Steps.build(top_a, top_b, foot_a, foot_b)
		surf.material_override = Steps.material()
	parent.add_child(surf)

	for cheek_side in [[top_a, foot_a, lateral], [top_b, foot_b, - lateral]]:
		var t0: Vector3 = cheek_side[0]
		var t1: Vector3 = cheek_side[1]
		var nrm: = Vector2(cheek_side[2].x, cheek_side[2].z)
		var pts: = PackedVector2Array()
		var nrms: = PackedVector2Array()
		var steps: = maxi(int(ceil(run / 0.25)), 1)
		for k in steps + 1:
			var q: = t0.lerp(t1, float(k) / steps)
			pts.append(Vector2(q.x, q.z))
			nrms.append(nrm)
		var cheek_top: = func(x: float, z: float) -> float:
			var along: = Vector2(x - t0.x, z - t0.z).length()
			return h - rise * clampf(along / run, 0.0, 1.0) if grassy else Steps.height_at(rise, run, base, along)
		var cheek: = MeshInstance3D.new()
		cheek.name = "RampCheek"
		cheek.mesh = CliffWall.build(pts, nrms, false, cheek_top, func(_x: float, _z: float) -> float: return base, hash(String(p.id)) + 7)
		cheek.material_override = _cliff_mat()
		if p.has("masonry"):
			var stone: = StandardMaterial3D.new()
			stone.albedo_color = Color("#c6c7c7")
			stone.roughness = 1.0
			cheek.material_override = stone
		parent.add_child(cheek)

	var sb: = StaticBody3D.new()
	sb.collision_layer = GROUND_LAYERS
	var cs: = CollisionShape3D.new()
	var shape: = ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array([top_a, top_b, foot_a, foot_b, under_a, under_b])
	cs.shape = shape
	sb.add_child(cs)
	parent.add_child(sb)






	var wall_len: = 0.0 if grassy else run * clampf(1.0 - RAMP_WALL_MIN_DROP / maxf(rise, 0.001), 0.0, 1.0)
	if wall_len > 0.01:
		var wall_h: = rise + EDGE_WALL
		for cheek_off: Vector3 in [lateral * (w / 2.0), lateral * ( - w / 2.0)]:
			var center: Vector3 = edge + cheek_off + out * (wall_len / 2.0)
			center.y = base + wall_h / 2.0
			var size: = Vector3(wall_len, wall_h, 0.2) if absf(out.x) > 0.5 else Vector3(0.2, wall_h, wall_len)
			Props.wall(parent, center, size)






func _inset_ramp(parent: Node3D, p: Dictionary, s: Dictionary) -> void :
	var r: Array = p.rect
	var h: = float(p.h)
	var depth: = float(s.get("width", 3.0))
	var side: = String(s.side)
	var from: = String(s.get("from", "w"))
	var probe: = PathMask.inset_probe(p, s)
	var base: = _height_excluding(probe.x, probe.y, p)
	var rise: = h - base
	var run: = rise * RAMP_SLOPE
	if run <= 0.01:
		return
	var strip: = PathMask.inset_rect(p, s, base)
	var climb: Vector2
	var across: Vector2
	match side:
		"n":
			climb = Vector2(1 if from == "w" else -1, 0)
			across = Vector2(0, 1)
		"s":
			climb = Vector2(1 if from == "w" else -1, 0)
			across = Vector2(0, -1)
		"w":
			climb = Vector2(0, 1 if from == "n" else -1)
			across = Vector2(1, 0)
		_:
			climb = Vector2(0, 1 if from == "n" else -1)
			across = Vector2(-1, 0)
	var foot_c: Vector2
	if side == "n" or side == "s":
		var zc: = strip.position.y + strip.size.y / 2.0
		foot_c = Vector2(strip.position.x if from == "w" else strip.end.x, zc)
	else:
		var xc: = strip.position.x + strip.size.x / 2.0
		foot_c = Vector2(xc, strip.position.y if from == "n" else strip.end.y)
	var top_c: = foot_c + climb * run
	var half: = depth / 2.0
	var top_a: = Vector3(top_c.x + across.x * half, h, top_c.y + across.y * half)
	var top_b: = Vector3(top_c.x - across.x * half, h, top_c.y - across.y * half)
	var foot_a: = Vector3(foot_c.x + across.x * half, base, foot_c.y + across.y * half)
	var foot_b: = Vector3(foot_c.x - across.x * half, base, foot_c.y - across.y * half)
	var surf: = MeshInstance3D.new()
	surf.name = "InsetRampSurface"
	surf.mesh = Steps.build(top_a, top_b, foot_a, foot_b)
	surf.material_override = Steps.material()
	parent.add_child(surf)
	var along_at: = func(x: float, z: float) -> float:
		return Vector2(x - foot_c.x, z - foot_c.y).dot(climb)
	var stair_at: = func(x: float, z: float) -> float:
		return base + rise * clampf(float(along_at.call(x, z)) / run, 0.0, 1.0)
	var outer_nrm: Vector2 = {"n": Vector2(0, -1), "s": Vector2(0, 1), 
		"w": Vector2(-1, 0), "e": Vector2(1, 0)}[side]
	var steps: = maxi(int(ceil(run / 0.25)), 1)
	var outer_pts: = PackedVector2Array()
	var outer_nrms: = PackedVector2Array()
	var inner_pts: = PackedVector2Array()
	var inner_nrms: = PackedVector2Array()
	for k in steps + 1:
		var q: = foot_c.lerp(top_c, float(k) / steps)
		outer_pts.append(Vector2(q.x, r[1] + r[3]) if side == "s" else
			Vector2(q.x, r[1]) if side == "n" else
			Vector2(r[0] + r[2], q.y) if side == "e" else Vector2(r[0], q.y))
		outer_nrms.append(outer_nrm)
		inner_pts.append(Vector2(q.x, r[1] + r[3] - depth) if side == "s" else
			Vector2(q.x, r[1] + depth) if side == "n" else
			Vector2(r[0] + r[2] - depth, q.y) if side == "e" else Vector2(r[0] + depth, q.y))
		inner_nrms.append(outer_nrm)
	var outer_wall: = MeshInstance3D.new()
	outer_wall.name = "InsetRampOuter"
	outer_wall.mesh = CliffWall.build(outer_pts, outer_nrms, false, stair_at, 
		func(_x: float, _z: float) -> float: return base, hash(String(p.id)) + 21)
	outer_wall.material_override = _cliff_mat()
	parent.add_child(outer_wall)
	var inner_wall: = MeshInstance3D.new()
	inner_wall.name = "InsetRampInner"
	var inner_base: = func(x: float, z: float) -> float: return stair_at.call(x, z)
	inner_wall.mesh = CliffWall.build(inner_pts, inner_nrms, false, 
		func(_x: float, _z: float) -> float: return h, inner_base, hash(String(p.id)) + 22)
	inner_wall.material_override = _cliff_mat()
	parent.add_child(inner_wall)
	if data.get("look", {}).get("cliff_lip", true):
		parent.add_child(GrassLip.build(inner_pts, inner_nrms, 
			func(_x: float, _z: float) -> float: return h, hash(String(p.id)) + 122))

	var sb: = StaticBody3D.new()
	sb.collision_layer = GROUND_LAYERS
	var cs: = CollisionShape3D.new()
	var shape: = ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array([top_a, top_b, foot_a, foot_b, 
		top_a + Vector3(0, - rise, 0), top_b + Vector3(0, - rise, 0)])
	cs.shape = shape
	sb.add_child(cs)
	parent.add_child(sb)


	var nseg: = maxi(int(ceil(run)), 1)
	var seglen: = run / nseg
	for k in nseg:
		var tm: = (float(k) + 0.5) / nseg
		var y: = base + rise * tm
		var q: = foot_c.lerp(top_c, tm)




		var center: Vector3
		var size: Vector3
		if side == "n" or side == "s":
			center = Vector3(q.x, y + EDGE_WALL / 2.0, r[1] if side == "n" else r[1] + r[3])
			size = Vector3(seglen, EDGE_WALL, 0.2)
		else:
			center = Vector3(r[0] if side == "w" else r[0] + r[2], y + EDGE_WALL / 2.0, q.y)
			size = Vector3(0.2, EDGE_WALL, seglen)
		Props.wall(parent, center, size)




		var iq: Vector2 = Vector2(q.x, r[1] + r[3] - depth) if side == "s" else\
		Vector2(q.x, r[1] + depth) if side == "n" else\
		Vector2(r[0] + r[2] - depth, q.y) if side == "e" else Vector2(r[0] + depth, q.y)
		var isize: Vector3 = Vector3(seglen, EDGE_WALL, 0.2) if side == "n" or side == "s" else Vector3(0.2, EDGE_WALL, seglen)


		isize.y = h + EDGE_WALL - y
		Props.wall(parent, Vector3(iq.x, y + isize.y / 2.0, iq.y), isize)



func _ledge(parent: Node3D, p: Dictionary, l: Dictionary) -> void :
	var r: Array = p.rect
	var h: = float(p.h)
	var a: = float(l.from)
	var b: = float(l.to)
	var n: = Node3D.new()
	n.set_script(load(LEDGE_SCRIPT))
	n.set("length", b - a)
	var pos: Vector3
	var yaw: = 0.0
	match String(l.side):
		"s":
			pos = Vector3((a + b) / 2.0, h, r[1] + r[3])
		"n":
			pos = Vector3((a + b) / 2.0, h, r[1])
			yaw = PI
		"e":
			pos = Vector3(r[0] + r[2], h, (a + b) / 2.0)
			yaw = PI / 2.0
		_:
			pos = Vector3(r[0], h, (a + b) / 2.0)
			yaw = - PI / 2.0
	var probe: = pos + Basis(Vector3.UP, yaw).z * 0.6
	n.set("drop", h - _height_excluding(probe.x, probe.z, p))
	n.position = pos
	n.rotation.y = yaw
	n.set("merged_art", not ("--no-merged-colliders" in OS.get_cmdline_user_args()))
	n.set("wall_sink", _col_sink(parent, pos, 2))
	parent.add_child(n)





func _ledge_lines() -> void :
	var lines: Array = data.get("ledge_lines", [])
	if lines.is_empty():
		return
	var g: = _group("Ledges")
	for l in lines:
		var f: Array = l.from
		var t: Array = l.to
		var a: = Vector3(float(f[0]), height_at(float(f[0]), float(f[1])), float(f[1]))
		var b: = Vector3(float(t[0]), height_at(float(t[0]), float(t[1])), float(t[1]))
		var n: = Node3D.new()
		n.set_script(load(LEDGE_SCRIPT))
		n.set("flat", true)
		n.set("art", bool(l.get("art", true)))
		n.set("length", a.distance_to(b))
		n.position = (a + b) / 2.0
		n.position.y = height_at(n.position.x, n.position.z)
		n.rotation.y = {"s": 0.0, "n": PI, "e": PI / 2.0, "w": - PI / 2.0}[String(l.get("dir", "s"))]
		n.set("merged_art", not ("--no-merged-colliders" in OS.get_cmdline_user_args()))
		n.set("wall_sink", _col_sink(g, n.position, 3))
		g.add_child(n)
		if not await _tick():
			return


func _height_excluding(x: float, z: float, skip: Dictionary) -> float:
	var h: = 0.0
	for p in data.get("plateaus", []):
		if p == skip:
			continue
		if float(p.get("bevel", 0.0)) > 0.0:
			h = maxf(h, PathMask.beveled_height(p, x, z))
			continue
		var r: Array = p.rect
		if x >= r[0] and x <= r[0] + r[2] and z >= r[1] and z <= r[1] + r[3]:
			h = maxf(h, float(p.h))
	return h






func _paths() -> void :
	_lawn()
	var dirt: Array = PathMask.dirt_paths(data)
	if dirt.is_empty():
		return
	var g: = _group("Paths")
	var lv: = PathMask.levels(dirt, height_at)


	var look: Dictionary = data.get("look", {})
	var tint: = Color(String(look.get("path_tint", "#ffffff")))
	var mix: = float(look.get("path_mix", 0.0))
	var zid: = map_file.get_file().get_basename()
	var i: = 0
	for level in lv:
		var path: = PathMask.mask_file(zid, i, mask_dir)
		var img: = PathMask.load_mask(path)
		if img == null:
			push_error("world_builder: missing path mask %s — run tools/gen_masks.gd" % path)
		else:
			var r: Array = data.rect
			var clip: = Rect2(r[0], r[1], r[2], r[3]) if data.has("roadside") or data.get("look", {}).get("path_clip_to_zone", false) else Rect2()
			var overlay: = PathMask.overlay(lv[level], float(level), img, tint, mix, clip)
			var material: = overlay.material_override as ShaderMaterial
			_terrain_transition(material)
			material.set_shader_parameter("baked_contour", data.has("roadside"))
			material.set_shader_parameter("edge_depth", float(look.get("path_edge_depth", 0.0)))
			material.set_shader_parameter("edge_warp", float(look.get("path_edge_warp", 0.0)))
			var ends: Array = data.get("path_ends", [])
			var positions: = PackedVector4Array()
			var sizes: = PackedVector2Array()
			for end in ends.slice(0, 8):
				positions.append(Vector4(end.pos[0], end.pos[1], end.dir[0], end.dir[1]))
				sizes.append(Vector2(end.half_width, end.fade))
			material.set_shader_parameter("end_count", positions.size())
			positions.resize(8)
			sizes.resize(8)
			material.set_shader_parameter("path_ends", positions)
			material.set_shader_parameter("path_end_sizes", sizes)
			var joins: = PackedVector4Array()
			for join in data.get("path_joins", []).slice(0, 8):
				joins.append(Vector4(join[0], join[1], join[2], join[3]))
			material.set_shader_parameter("join_count", joins.size())
			joins.resize(8)
			material.set_shader_parameter("path_joins", joins)
			g.add_child(overlay)
		i += 1
		if not await _tick():
			return



func _lawn() -> void :
	var texture_path: = String(data.get("look", {}).get("ground_texture", ""))
	if texture_path.is_empty():
		return
	var mat: = _ground_mat()
	mat.set_shader_parameter("albedo_tex", load(texture_path))
	mat.set_shader_parameter("tiles_per_meter", float(data.get("look", {}).get("ground_tile_scale", 0.5)))
	mat.set_shader_parameter("patch_strength", float(data.get("look", {}).get("ground_patch_strength", 0.0)))
	var ground: Dictionary = data.get("look", {}).get("ground", {})
	for key in ["tint_a", "tint_b", "tint_c"]:
		if ground.has(key):
			mat.set_shader_parameter(key, Color.html(String(ground[key])))
	if ground.has("desaturate"):
		mat.set_shader_parameter("desaturate", float(ground.desaturate))

	var holes: Array = []
	for body in Water.bodies(data.water, str(data.get("id", ""))):
		holes.append_array(Water.body_holes(body))
	var lawn: = _group("Lawn")
	for r: Array in data.get("regions", [data.rect]):
		var parts: Array = [Rect2(r[0], r[1], r[2], r[3])]
		for h: Rect2 in holes:
			parts = preload("res://scripts/world/water_shore.gd").minus(parts, h)
		for p: Rect2 in parts:
			if p.size.x > 0.01 and p.size.y > 0.01:
				_plane(lawn, Vector3(p.get_center().x, 0.003, p.get_center().y), p.size, mat)


	var world_ground: Node = get_tree().get_first_node_in_group("ground_holes") if is_inside_tree() and not Engine.is_editor_hint() else null
	if world_ground != null:
		var cover: Array = []
		for r: Array in data.get("regions", [data.rect]):
			cover.append(Rect2(r[0], r[1], r[2], r[3]))
		var cover_id: = str(get_instance_id())
		world_ground.set_cover(cover_id, cover)
		lawn.tree_exiting.connect( func() -> void :
			if is_instance_valid(world_ground):
				world_ground.set_cover(cover_id, []))





const PAVE_LIFT: = 0.016
const PAVE_SHADER: = preload("res://shaders/paving.gdshader")

const PAVE_SCALE: = {"slabs": 1.25, "herringbone": 0.3125, "flagstone": 0.625, "asphalt": 0.625, "sand": 0.625, "pallet_brick": 0.625, "rail_track": 1.0 / 2.4}
const SAND_SHADER: = preload("res://shaders/sand_floor.gdshader")


func _paving() -> void :
	_garden_beds()
	var entries: Array = PathMask.paving_surfaces(data)


	var floor_entries: Array = []
	for f in data.get("floor", []):
		var fr: Array = f.rect
		var rect: = Rect2(fr[0], fr[1], fr[2], fr[3])
		floor_entries.append({"bounds": rect, "tex": String(f.get("tex", "slabs")), "lift": PAVE_LIFT * 0.5, 
			"height": height_at(rect.get_center().x, rect.get_center().y), "soft": float(f.get("soft", 0.0)), 
			"fade": f.get("fade", [1, 1, 1, 1])})
	entries = floor_entries + entries
	if entries.is_empty():
		return


	var look: Dictionary = data.get("look", {})
	var tint: = String(look.get("paving_tint", ""))
	var has_tint: = tint != "" and Color.html_is_valid(tint)
	var tint_color: = Color.html(tint) if has_tint else Color.WHITE
	var g: = _group("Paving")
	for e in entries:
		var r: Rect2 = e.bounds
		var id: = String(e.tex)
		var tex: Texture2D = load("res://assets/textures/paving/%s.png" % id)
		if tex == null:
			push_warning("[world_builder] missing paving texture %s" % id)
			continue
		var mat: = ShaderMaterial.new()
		if float(e.get("soft", 0.0)) > 0.0:

			mat.shader = SAND_SHADER
			mat.set_shader_parameter("albedo_tex", tex)
			mat.set_shader_parameter("tex_scale", float(PAVE_SCALE.get(id, 0.625)) * float(data.get("look", {}).get("paving_scale", 1.0)))
			mat.set_shader_parameter("rect_size", r.size)
			mat.set_shader_parameter("soft", float(e.soft))
			var fd: Array = e.get("fade", [1, 1, 1, 1])
			mat.set_shader_parameter("fade_sides", Vector4(float(fd[0]), float(fd[1]), float(fd[2]), float(fd[3])))
			var centre_s: = Vector3(r.get_center().x, float(e.height) + float(e.get("lift", PAVE_LIFT)), r.get_center().y)
			_plane(g, centre_s, r.size, mat)
			if not await _tick():
				return
			continue
		mat.shader = PAVE_SHADER
		mat.set_shader_parameter("paving_contrast", float(data.get("look", {}).get("paving_contrast", 1.0)))
		mat.set_shader_parameter("paving_brightness", float(data.get("look", {}).get("paving_brightness", 1.0)))
		mat.set_shader_parameter("round_radius", float(e.get("round_radius", 0.0)))
		var shape: Array = e.get("shape_rect", [r.position.x, r.position.y, r.size.x, r.size.y])
		mat.set_shader_parameter("shape_rect", Vector4(shape[0], shape[1], shape[2], shape[3]))
		mat.set_shader_parameter("albedo_tex", tex)
		mat.set_shader_parameter("tex_scale", float(PAVE_SCALE.get(id, 1.25)) * float(data.get("look", {}).get("paving_scale", 1.0)))

		mat.set_shader_parameter("use_paving_tint", has_tint and id not in ["asphalt", "rail_track"])
		mat.set_shader_parameter("paving_tint", tint_color)
		var centre: = Vector3(r.get_center().x, float(e.height) + float(e.get("lift", PAVE_LIFT)), r.get_center().y)
		_plane(g, centre, r.size, mat)
		if not await _tick():
			return



func _garden_beds() -> void :
	var beds: Array = data.get("garden_beds", [])
	if beds.is_empty() and data.get("garden_walls", []).is_empty() and data.get("garden_curbs", []).is_empty():
		return
	var g: = _group("GardenBeds")
	for bed in beds:
		var polygon: = PackedVector2Array()
		for point in bed.polygon:
			polygon.append(Vector2(point[0], point[1]))
		var indices: = Geometry2D.triangulate_polygon(polygon)
		var st: = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, indices.size(), 3):
			for j in [0, 1, 2]:
				var p: = polygon[indices[i + j]]
				st.add_vertex(Vector3(p.x, height_at(p.x, p.y) + float(bed.get("height", 0.095)), p.y))
		st.generate_normals()
		var surface: = MeshInstance3D.new()
		surface.mesh = st.commit()
		var mat: = StandardMaterial3D.new()
		mat.albedo_color = Color("537f30")
		mat.roughness = 1.0
		surface.material_override = mat
		g.add_child(surface)
		Props.pallet_decor(surface)
		if bed.get("rim", true):
			_garden_rim(g, polygon, true)
	for wall in data.get("garden_walls", []):
		var first: Array = wall.segments[0][0]
		preload("res://scripts/world/garden_wall.gd").build(g, wall, height_at(float(first[0]), float(first[1])))
		for bed in wall.get("beds", []):
			_plane(g, Vector3(float(bed[0]) + float(bed[2]) * 0.5, 0.13, float(bed[1]) + float(bed[3]) * 0.5), 
				Vector2(float(bed[2]), float(bed[3])), _ground_mat())
	for curb in data.get("garden_curbs", []):
		var points: = PackedVector2Array()
		for point in curb.points:
			points.append(Vector2(point[0], point[1]))
		_garden_rim(g, points, false)




func _garden_rim(parent: Node3D, points: PackedVector2Array, closed: bool) -> MeshInstance3D:
	var rings: Array[PackedVector3Array] = []
	var profile: = [Vector2(-0.08, 0), Vector2(-0.08, 0.11), Vector2(-0.055, 0.14), 
		Vector2(0.055, 0.14), Vector2(0.08, 0.11), Vector2(0.08, 0)]
	for i in points.size():
		var before: = (points[i] - points[(i - 1 + points.size()) % points.size()]).normalized()
		var after: = (points[(i + 1) % points.size()] - points[i]).normalized()
		if not closed:
			if i == 0:
				before = after
			elif i == points.size() - 1:
				after = before
		var normal: = Vector2( - after.y, after.x)
		var miter: = (Vector2( - before.y, before.x) + normal).normalized()
		miter /= maxf(miter.dot(normal), 0.35)
		var ring: = PackedVector3Array()
		for section in profile:
			var p: Vector2 = points[i] + miter * section.x
			ring.append(Vector3(p.x, height_at(p.x, p.y) + section.y, p.y))
		rings.append(ring)
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size() if closed else points.size() - 1:
		var a: = rings[i]
		var b: = rings[(i + 1) % rings.size()]
		for j in profile.size():
			var k: = (j + 1) % profile.size()
			for v in [a[j], b[k], a[k], a[j], b[j], b[k]]:
				st.add_vertex(v)
	if not closed:
		for end in [0, rings.size() - 1]:
			var ring: = rings[end]
			for j in range(1, profile.size() - 1):
				var vertices: = [ring[0], ring[j], ring[j + 1]] if end == 0 else [ring[0], ring[j + 1], ring[j]]
				for v in vertices:
					st.add_vertex(v)
	st.generate_normals()
	var rim: = MeshInstance3D.new()
	rim.name = "StoneRim"
	rim.mesh = st.commit()
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = Color("cabc99")
	mat.roughness = 1.0
	rim.material_override = mat
	parent.add_child(rim)
	Props.pallet_decor(rim)
	return rim





func _raised() -> void :
	var list: Array = data.get("raised", [])
	if list.is_empty():
		return
	var g: = _group("Raised")
	for e in list:
		var rects: Array = e.rects
		if rects.is_empty():
			continue
		var tex_id: = String(e.get("tex", "slabs"))
		var tex: Texture2D = load("res://assets/textures/paving/%s.png" % tex_id)
		var mat: = ShaderMaterial.new()
		mat.shader = PAVE_SHADER
		mat.set_shader_parameter("paving_contrast", float(data.get("look", {}).get("paving_contrast", 1.0)))
		mat.set_shader_parameter("paving_brightness", float(data.get("look", {}).get("paving_brightness", 1.0)))
		mat.set_shader_parameter("albedo_tex", tex)
		mat.set_shader_parameter("tex_scale", float(PAVE_SCALE.get(tex_id, 1.25)) * float(data.get("look", {}).get("paving_scale", 1.0)))
		var look: Dictionary = data.get("look", {})
		var tint: = String(look.get("paving_tint", ""))
		mat.set_shader_parameter("use_paving_tint", tint != "" and Color.html_is_valid(tint) and tex_id not in ["asphalt", "rail_track"])
		if tint != "" and Color.html_is_valid(tint):
			mat.set_shader_parameter("paving_tint", Color.html(tint))
		var edge: = StandardMaterial3D.new()
		edge.albedo_color = Color.html(String(e.get("stone_color", e.get("edge", "#9b978d"))))
		edge.roughness = 1.0
		var r0: Array = rects[0]
		var y0: = height_at(float(r0[0]) + float(r0[2]) / 2.0, float(r0[1]) + float(r0[3]) / 2.0)

		var geo: = {}
		var col_geo: = {}
		var make: = func() -> void :
			geo.merge(Raised.arrays(rects, float(e.get("h", 0.15)), float(e.get("bevel", 0.25)), y0))
			if e.has("collision_bevel"):
				col_geo.merge(Raised.arrays(rects, float(e.get("h", 0.15)), float(e.collision_bevel), y0))
		if _off_thread_ok():
			if not await _run_off_thread(make):
				return
		else:
			make.call()
		var built: Dictionary = Raised.finish(geo)
		var mi: = MeshInstance3D.new()
		mi.name = "Raised_" + String(e.get("id", tex_id))
		mi.mesh = built.mesh

		mi.set_surface_override_material(0, edge if e.has("stone_color") else mat)
		if mi.mesh.get_surface_count() > 1:
			mi.set_surface_override_material(1, edge)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)
		var sb: = StaticBody3D.new()
		sb.collision_layer = GROUND_LAYERS
		var cs: = CollisionShape3D.new()


		cs.shape = Raised.finish(col_geo).shape if e.has("collision_bevel") else built.shape
		sb.add_child(cs)
		g.add_child(sb)
		if not await _tick():
			return






const COURT_LIFT: = 0.02


func _courts() -> void :
	var list: Array = data.get("courts", [])
	if list.is_empty():
		return
	var g: = _group("Courts")
	for c in list:
		var r: Array = c.rect
		if r.size() < 4:
			continue
		var id: = String(c.get("tex", "court_clay"))
		var mat: = StandardMaterial3D.new()
		var tex: Texture2D = load("res://assets/textures/%s.png" % id)
		if tex != null:
			mat.albedo_texture = tex
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		else:
			mat.albedo_color = Color(0.62, 0.38, 0.26)
			push_warning("[world_builder] missing court texture %s" % id)
		mat.roughness = 1.0
		var centre: = Vector3(r[0] + r[2] / 2.0, height_at(r[0] + r[2] / 2.0, r[1] + r[3] / 2.0) + COURT_LIFT, 
			r[1] + r[3] / 2.0)
		_plane(g, centre, Vector2(r[2], r[3]), mat)
		if not await _tick():
			return






func _pads() -> void :
	var list: Array = data.get("pads", [])
	if list.is_empty():
		return
	var pad_script: Script = load("res://scripts/world/buoy.gd")
	var g: = _group("Pads")
	for i in list.size():
		var p: Dictionary = list[i]
		var pos: Array = p.get("pos", [0, 0])
		var b: AnimatableBody3D = pad_script.new()
		b.name = "Pad%d" % i
		b.radius = float(p.get("radius", 1.4))
		b.phase = float(p.get("phase", 0.0))
		b.water_y = float(p.get("water_y", 0.0))
		b.rock = bool(p.get("rock", false))
		if p.has("model"):
			b.model = "res://assets/models/%s.glb" % String(p.model)
		b.thickness = float(p.get("thickness", b.thickness))
		b.position = Vector3(float(pos[0]), float(p.get("y", 0.0)), float(pos[1]))
		g.add_child(b)
		if not await _tick():
			return







func _water() -> void :
	var g: = _group("Water")
	var mat: = WATER_MAT as ShaderMaterial
	mat.set_shader_parameter("shallow_width", Water.SHALLOW_WIDTH)
	var margin: = float(mat.get_shader_parameter("margin"))
	var bridges: = _bridge_rects()
	var water_sdf: Texture2D = null
	var sdf_bounds: = Vector4.ZERO
	if data.has("water_sdf"):
		var image: Image = PathMask.load_mask(String(data.water_sdf.path))
		if image != null:
			water_sdf = ImageTexture.create_from_image(image)
			var bounds: Array = data.water_sdf.bounds
			sdf_bounds = Vector4(bounds[0], bounds[1], bounds[2], bounds[3])



	for body in Water.bodies(data.water, str(data.get("id", ""))):
		var rects: Array = body.rects
		var shores: Array = body.shores
		var level: = float(body.level)
		var plateau: = false
		for rect: Rect2 in rects:
			if not is_zero_approx(height_at(rect.get_center().x, rect.get_center().y)):
				plateau = true
				break
		if plateau:
			push_warning("[world_builder] water body %s has level but sits on a plateau" % [rects])
			for rect: Rect2 in rects:
				_plain_water(g, rect, mat, margin)
				if not await _lilies(g, rect, 0.04):
					return
			continue

		WaterShore.bank_material = _cliff_mat() if data.get("look", {}).get("bank_palette", false) else null
		if rects.size() == 1:
			WaterShore.build(g, rects[0], level, shores[0], 0.0, Vector2.ZERO, false, bridges)
		else:
			WaterShore.build_body(g, rects, shores, level, 0.0, Vector2.ZERO, false, bridges, float(body.get("corner_radius", 0.8)), water_sdf, sdf_bounds)
		WaterShore.bank_material = null

		if data.get("roadside", {}).get("foliage_style", "") == "pallet_2d":


			for n in g.find_children("*", "MultiMeshInstance3D", true, false):
				if is_instance_valid(n) and n.has_meta("grass_lip"):
					n.free()

		var lily_budget: = int(data.get("look", {}).get("water_lily_count", -1))
		var area: = 0.0
		for rect: Rect2 in rects: area += rect.get_area()
		var covered: = 0.0
		var emitted: = 0
		for rect: Rect2 in rects:
			covered += rect.get_area()
			var target: = roundi(covered / area * lily_budget) if lily_budget >= 0 else emitted + 10
			if not await _lilies(g, rect, level, target - emitted):
				return
			emitted = target

	for w in data.water:
		if w is Dictionary and (w as Dictionary).has("level"):
			continue
		var r: Array = w.rect
		var rect: = Rect2(r[0], r[1], r[2], r[3])
		_plain_water(g, rect, mat, margin)
		if not await _lilies(g, rect, 0.04):
			return



func _plain_water(g: Node3D, rect: Rect2, mat: ShaderMaterial, margin: float) -> void :
	var c: = rect.get_center()
	var mi: = _plane(g, Vector3(c.x, 0.04, c.y), 
		Vector2(rect.size.x + margin * 2.0, rect.size.y + margin * 2.0), mat)
	mi.set_instance_shader_parameter("centre", c)
	mi.set_instance_shader_parameter("half_size", rect.size * 0.5)



func _lilies(g: Node3D, rect: Rect2, level: float, count: = 10) -> bool:
	var c: = rect.get_center()
	var decks: = _bridge_rects()
	for k in count:
		var p: = c + Vector2(_rng.randf_range( - rect.size.x, rect.size.x) * 0.5, 
			_rng.randf_range( - rect.size.y, rect.size.y) * 0.5)

		if decks.any( func(d: Rect2) -> bool: return d.grow(1.0).has_point(p)):
			continue
		Props.place(g, "nature/lily_large" if k % 2 == 0 else "nature/lily_small", 
			Vector3(p.x, level + 0.08, p.y), 
			{"scale": 2.0, "rot": _rng.randi_range(0, 359), "shadow": false})
		if not await _tick():
			return false
	return true



func _bridge_rects() -> Array:
	var out: Array = []
	for b in data.get("bridges", []):
		var r: Array = b.get("rect", [])
		if r.size() >= 4:
			out.append(Rect2(r[0], r[1], r[2], r[3]))
	return out









const PLANK_MODEL: = "town/planks"
const POST_MODEL: = "town/pillar-wood"
const RAIL_MODEL: = "nature/fence_simpleCenter"
const DECK_LIFT: = -0.06
const DECK_EDGE: = -0.22
const POST_BASE: = -0.55
const EDGE_INSET: = 0.12


func _bridges() -> void :
	var list: Array = data.get("bridges", [])
	if list.is_empty():
		return
	var g: = _group("Bridges")
	for b in list:
		var r: Array = b.get("rect", [])
		if r.size() < 4:
			continue
		var rect: = Rect2(r[0], r[1], r[2], r[3])
		var ns: = String(b.get("dir", "ns")) != "ew"
		var body: = StaticBody3D.new()
		body.collision_layer = GROUND_LAYERS
		body.collision_mask = 0
		var cs: = CollisionShape3D.new()
		var bs: = BoxShape3D.new()
		bs.size = Vector3(rect.size.x, 0.5, rect.size.y)
		cs.shape = bs
		body.add_child(cs)
		body.position = Vector3(rect.get_center().x, -0.25, rect.get_center().y)
		g.add_child(body)
		_deck_art(g, rect, ns)



		if b.has("rails"):
			_bridge_rails_segments(g, b.get("rails", []))
		else:
			_bridge_rails(g, rect, ns)
		if not await _tick():
			return




func _deck_art(g: Node3D, rect: Rect2, ns: bool) -> void :
	var slab: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = Vector3(rect.size.x, DECK_LIFT - DECK_EDGE, rect.size.y)
	slab.mesh = bm
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.29, 0.2)
	mat.roughness = 0.95
	slab.material_override = mat
	slab.position = Vector3(rect.get_center().x, (DECK_LIFT + DECK_EDGE) * 0.5, rect.get_center().y)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	g.add_child(slab)


	var xf: Array = []
	var x: = rect.position.x + 0.5
	while x < rect.end.x:
		var z: = rect.position.y + 0.5
		while z < rect.end.y:
			xf.append(Transform3D(Basis(Vector3.UP, deg_to_rad(90.0 if ns else 0.0)), 
				Vector3(x, DECK_LIFT, z)))
			z += 1.0
		x += 1.0
	_deck_tiles(g, PLANK_MODEL, xf, "Planks")








func _deck_tiles(g: Node3D, id: String, xf: Array, name: String, lateral: = "", petal_color: = "", origin: = Vector3.ZERO) -> void :
	if xf.is_empty():
		return
	var tmp: Node3D = Props.place(g, id, Vector3(0, -999.0, 0), {"shadow": false})


	var mi: MeshInstance3D = (tmp.get_meta("geoms") as Array)[0]
	var mesh_transform: = tmp.global_transform.affine_inverse() * mi.global_transform
	var centre: = Vector3.ZERO
	if lateral != "":
		centre = Props.bounds(tmp).get_center() - Vector3(0, -999.0, 0)
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		var t: Transform3D = xf[i]
		if lateral != "":
			var off: float = (t.basis * centre)[0] if lateral == "x" else (t.basis * centre)[2]
			t.origin[0 if lateral == "x" else 2] -= off
		t.origin -= origin
		mm.set_instance_transform(i, t * mesh_transform)
	var node: = MultiMeshInstance3D.new()
	node.name = name
	node.position = origin
	node.multimesh = mm
	node.material_override = mi.get_active_material(0)
	if not petal_color.is_empty():
		var mat: ShaderMaterial = mi.get_active_material(0).duplicate()
		mat.set_shader_parameter("petal_color", Color(petal_color))
		mat.set_shader_parameter("recolor_petals", true)
		node.material_override = mat
	g.add_child(node)
	if id.begins_with("pallet_kit/"):
		Props.pallet_decor(node, id.begins_with("pallet_kit/grass_") or id.begins_with("pallet_kit/flowers_"))
	if id.begins_with("pallet_kit/grass_") or id.begins_with("pallet_kit/flowers_"):
		node.extra_cull_margin = 0.15
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shadows: = MultiMesh.new()
		shadows.transform_format = MultiMesh.TRANSFORM_3D
		var plane: = PlaneMesh.new()
		plane.size = Vector2(1.15, 1.15)
		shadows.mesh = plane
		shadows.instance_count = xf.size()
		for i in xf.size():
			var at: Transform3D = xf[i]
			at.origin -= origin
			at.origin.y += 0.025
			shadows.set_instance_transform(i, at)
		var contact: = MultiMeshInstance3D.new()
		contact.name = name + "ContactShadows"
		contact.position = origin
		contact.multimesh = shadows
		contact.material_override = Props.contact_shadow_material()
		contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(contact)
		Props.pallet_decor(contact, true)
		contact.add_to_group("pallet_contacts")
	tmp.queue_free()




func _bridge_rails(g: Node3D, rect: Rect2, ns: bool) -> void :
	var t: = 0.2
	var h: = 1.5
	var edges: Array = [rect.position.x + EDGE_INSET, rect.end.x - EDGE_INSET] if ns\
	else [rect.position.y + EDGE_INSET, rect.end.y - EDGE_INSET]
	var span_a: = rect.position.y if ns else rect.position.x
	var span_b: = rect.end.y if ns else rect.end.x
	var posts: Array = []
	var rails: Array = []
	for e: float in edges:
		var along: = span_a
		while along <= span_b + 0.001:
			var p: = Vector3(e, POST_BASE, along) if ns else Vector3(along, POST_BASE, e)
			posts.append(Transform3D(Basis(), p))
			along += 3.0
		var mid: = span_a + 1.0
		while mid < span_b - 0.5:
			var q: = Vector3(e, 0.0, mid) if ns else Vector3(mid, 0.0, e)
			rails.append(Transform3D(Basis(Vector3.UP, deg_to_rad(90.0 if ns else 0.0)), q))
			mid += 1.0
	_deck_tiles(g, POST_MODEL, posts, "Posts")
	_deck_tiles(g, RAIL_MODEL, rails, "Rails", "x" if ns else "z")

	for o: float in edges:
		var c: = Vector3(o, h * 0.5, rect.get_center().y) if ns\
		else Vector3(rect.get_center().x, h * 0.5, o)
		var size: = Vector3(t, h, rect.size.y) if ns else Vector3(rect.size.x, h, t)
		Props.wall(g, c, size).collision_layer = WATER_LAYER




func _bridge_rails_segments(g: Node3D, segs: Array) -> void :
	var t: = 0.2
	var h: = 1.5
	var posts: Array = []
	var rails: Array = []
	for sg in segs:
		var x0: = minf(float(sg[0]), float(sg[2]))
		var x1: = maxf(float(sg[0]), float(sg[2]))
		var z0: = minf(float(sg[1]), float(sg[3]))
		var z1: = maxf(float(sg[1]), float(sg[3]))
		var ns: = (x1 - x0) < (z1 - z0)
		var a: = z0 if ns else x0
		var b: = z1 if ns else x1
		var fixed: = x0 if ns else z0
		var along: = a
		while along <= b + 0.001:
			posts.append(Transform3D(Basis(), Vector3(fixed, POST_BASE, along) if ns else Vector3(along, POST_BASE, fixed)))
			along += 3.0
		var mid: = a + 1.0
		while mid < b - 0.5:
			rails.append(Transform3D(Basis(Vector3.UP, deg_to_rad(90.0 if ns else 0.0)), 
				Vector3(fixed, 0.0, mid) if ns else Vector3(mid, 0.0, fixed)))
			mid += 1.0
		var c: = Vector3(fixed, h * 0.5, (a + b) * 0.5) if ns else Vector3((a + b) * 0.5, h * 0.5, fixed)
		var size: = Vector3(t, h, b - a) if ns else Vector3(b - a, h, t)
		Props.wall(g, c, size).collision_layer = WATER_LAYER
	_deck_tiles(g, POST_MODEL, posts, "Posts")


	var rn: Array = []
	var re: Array = []
	for r: Transform3D in rails:
		if absf(r.basis.x.x) < 0.5:
			rn.append(r)
		else:
			re.append(r)
	_deck_tiles(g, RAIL_MODEL, rn, "RailsNS", "x")
	_deck_tiles(g, RAIL_MODEL, re, "RailsEW", "z")






const AsyncAssetsScript: = preload("res://scripts/async_assets.gd")




static func backdrop_material(tex: Texture2D) -> StandardMaterial3D:
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _backdrop() -> void :
	var b: Variant = data.get("backdrop", null)
	if not (b is Dictionary):
		return
	var tex_path: = String(b.get("texture", ""))
	if tex_path == "" or not ResourceLoader.exists(tex_path):
		push_warning("world_builder: backdrop texture missing: %s" % tex_path)
		return
	var pos: Array = b.get("pos", [0, 0])
	var h: = float(b.get("height", 0.0))
	var w: = float(b.get("width", 0.0))
	if h <= 0.0 or w <= 0.0:
		return
	var x: = float(pos[0])
	var z: = float(pos[1])
	var base_y: Variant = b.get("base_y", null)

	var tex: Texture2D
	if _off_thread_ok():
		tex = await AsyncAssetsScript.resource(tex_path)
		if not is_inside_tree():
			return
		_new_frame()
	else:
		tex = load(tex_path)
	var mat: = backdrop_material(tex)


	var qm: = QuadMesh.new()
	qm.size = Vector2(w, h)
	var mi: = MeshInstance3D.new()
	mi.name = "Backdrop"
	mi.mesh = qm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(x, (float(base_y) if base_y != null else height_at(x, z)) + h * 0.5, z)
	mi.add_to_group("backdrops")


	var tint: = Color.WHITE
	var tod: = get_tree().get_first_node_in_group("time_of_day") if is_inside_tree() else null
	if tod and tod.has_method("backdrop_tint"):
		tint = tod.backdrop_tint()
	mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.0)
	backdrop = mi
	_group("Backdrops").add_child(mi)




func _buildings() -> void :
	var g: = _group("Buildings")
	for b in data.buildings:


		var tex: Texture2D = null
		if b.has("tex"):
			tex = load(String(b["tex"]))
		elif b.has("roof") and ROOFS.has(b.roof):
			tex = load(ROOFS[b.roof])
		var inst: = Props.place(g, b.model, _v(b.pos) + Vector3(0, float(b.get("dy", 0.0)), 0), {"scale": b.get("scale", 5.0), "texture": tex, 
			"rot": b.get("rot", 0.0), "collide": "box", "fade": "building", "windows": true})
		inst.name = String(b.id).to_pascal_case()
		if b.has("board"):
			_board(g, inst, b)
		if b.has("decor"):
			_decor(inst, b.decor)



		if String(b.model).begins_with("hgss/") and String(b.model).get_file().begins_with("house"):
			_close_back(inst)
		if not await _tick():
			return





static var _back_cache: Dictionary = {}

func _close_back(inst: Node3D) -> void :
	var geoms: Array = inst.get_meta("geoms", [])
	for mi in Props.meshes(inst):
		var src: = mi.mesh as ArrayMesh
		if src == null:
			continue
		var key: = src.get_rid()
		var back: ArrayMesh = _back_cache.get(key)
		if back == null:
			back = _mirror_back(src, mi.get_aabb().get_center().z)
			_back_cache[key] = back
		var bmi: = MeshInstance3D.new()
		bmi.name = String(mi.name) + "Back"
		bmi.mesh = back
		for s in back.get_surface_count():
			bmi.set_surface_override_material(s, mi.get_active_material(s))
		mi.add_child(bmi)
		geoms.append(bmi)
	inst.set_meta("geoms", geoms)


func _mirror_back(src: ArrayMesh, zc: float) -> ArrayMesh:
	var out: = ArrayMesh.new()
	for s in src.get_surface_count():
		var a: = src.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var has_uv: bool = a[Mesh.ARRAY_TEX_UV] != null
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if has_uv else PackedVector2Array()
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx.resize(v.size())
			for i in v.size():
				idx[i] = i
		var nv: = PackedVector3Array()
		var nn: = PackedVector3Array()
		var nuv: = PackedVector2Array()
		for t in range(0, idx.size() - 2, 3):
			var ia: = idx[t]
			var ib: = idx[t + 1]
			var ic: = idx[t + 2]
			if (nr[ia].z + nr[ib].z + nr[ic].z) / 3.0 <= 0.3:
				continue
			for j in [ic, ib, ia]:
				var p: = v[j]
				nv.append(Vector3(p.x, p.y, 2.0 * zc - p.z))
				nn.append(Vector3(nr[j].x, nr[j].y, - nr[j].z))
				if has_uv:
					nuv.append(uv[j])
		if nv.is_empty():
			continue
		var arrays: = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = nv
		arrays[Mesh.ARRAY_NORMAL] = nn
		if has_uv:
			arrays[Mesh.ARRAY_TEX_UV] = nuv
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
	return out





func _decor(inst: Node3D, items: Array) -> void :
	for d in items:
		var at: = Vector3(float(d.at[0]), float(d.at[1]), float(d.at[2]))
		if d.has("sprite"):
			var tex: Texture2D = load(String(d.sprite))
			if tex == null:
				push_warning("[world_builder] missing decor sprite %s" % d.sprite)
				continue
			var spr: = Sprite3D.new()
			spr.texture = tex
			spr.pixel_size = float(d.get("size", 0.2)) / maxf(1.0, float(tex.get_width()))
			spr.shaded = true
			spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spr.position = at
			inst.add_child(spr)
			_decor_fades(inst, spr)
		elif d.has("text"):
			var label: = Label3D.new()
			label.text = String(d.text)
			label.font_size = int(d.get("font_size", 64))
			label.pixel_size = float(d.get("size", 0.001))
			label.modulate = Color(String(d.get("color", "#2b2a6b")))
			label.outline_size = int(d.get("outline", 0))
			label.shaded = true
			label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			label.position = at
			inst.add_child(label)
			_decor_fades(inst, label)



func _decor_fades(inst: Node3D, g: GeometryInstance3D) -> void :
	if inst.has_meta("geoms"):
		var geoms: Array = inst.get_meta("geoms")
		geoms.append(g)
		inst.set_meta("geoms", geoms)











const BOARD_SCALE_HGSS: = 0.6

func _board(parent: Node3D, inst: Node3D, b: Dictionary) -> void :
	var bd: Dictionary = b.board
	var bs: = float(bd.get("scale", BOARD_SCALE_HGSS if String(b.model).begins_with("hgss/") else 1.0))
	var r: Rect2 = inst.get_meta("rect")
	var col: = Color(String(bd.get("color", "#d84a3a")))
	var ground: = _v(b.pos).y


	var rot: = float(b.get("rot", 0.0))
	var quarter: = absi(int(rot) % 180) == 90
	var sd: = r.size.x if quarter else r.size.y
	var origin: = Vector2(float(b.pos[0]), float(b.pos[1]))
	var a: = deg_to_rad(rot)

	var to_world: = func(v: Vector2) -> Vector2:
		return Vector2(origin.x + v.x * cos(a) + v.y * sin(a), origin.y - v.x * sin(a) + v.y * cos(a))
	var door: = Vector2(float(b.get("door_dx", 0.0)), sd / 2.0)
	var parts: Array = []

	var step: Vector2 = to_world.call(door + Vector2(0.0, 0.6 * bs))
	parts.append(_slab(parent, Vector3(step.x, ground + 0.03 * bs, step.y), Vector3(2.8, 0.06, 1.2) * bs, col.lightened(0.55), rot))
	parts.append(_slab(parent, Vector3(step.x, ground + 0.05 * bs, step.y), Vector3(2.4, 0.06, 0.9) * bs, col, rot))
	if bool(bd.get("doorstep_only", false)):
		var g0: Array = inst.get_meta("geoms", [])
		g0.append_array(parts)
		inst.set_meta("geoms", g0)
		return

	var text: = String(bd.text)
	var ball: = bool(bd.get("ball", false))
	var lines: = text.split("\n")
	var letter: = float(bd.get("letter", 0.42)) * bs



	var label: = Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = letter / 64.0 * 1.35
	var font: Font = label.font if label.font != null else ThemeDB.fallback_font
	var text_w: = 0.0
	for l in lines:
		text_w = maxf(text_w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size)
	var ball_w: = 0.7 * bs
	var gap: = 0.25 * bs
	var pad: = 0.3 * bs
	var block_w: = text_w + (ball_w + gap if ball else 0.0)
	var w: = block_w + 2.0 * pad
	var hgt: = lines.size() * letter * 1.25 + 0.35 * bs


	var label_dx: = 0.0
	if ball:
		label_dx = - block_w / 2.0 + ball_w + gap + text_w / 2.0
	var side: = float(bd.get("side", 1.0))
	var sign: Vector2 = to_world.call(door + Vector2(side * (1.9 * bs + w / 2.0), 0.7 * bs))
	var at: = Vector3(sign.x, ground + 0.55 * bs + hgt / 2.0, sign.y)
	parts.append(_slab(parent, at, Vector3(w, hgt, 0.14 * bs), col, rot))
	parts.append(_slab(parent, at + Vector3(0, hgt / 2.0 + 0.04 * bs, 0), Vector3(w + 0.12 * bs, 0.08 * bs, 0.2 * bs), col.lightened(0.55), rot))
	for px in [ - w / 2.0 + 0.25 * bs, w / 2.0 - 0.25 * bs]:
		var post: Vector2 = to_world.call(door + Vector2(side * (1.9 * bs + w / 2.0) + px, 0.7 * bs))
		parts.append(_slab(parent, Vector3(post.x, ground + 0.3 * bs, post.y), Vector3(0.12, 0.6, 0.12) * bs, Color(0.35, 0.33, 0.32), rot))

	Props.wall(parent, Vector3(at.x, ground + 0.6 * bs, at.z), Vector3(0.3 * bs, 1.2 * bs, w) if quarter else Vector3(w, 1.2 * bs, 0.3 * bs))
	label.outline_size = 10
	label.outline_modulate = Color(0, 0, 0, 0.5)
	label.modulate = Color.WHITE
	label.shaded = false
	label.rotation_degrees.y = rot
	parent.add_child(label)
	var lp: Vector2 = to_world.call(door + Vector2(side * (1.9 * bs + w / 2.0) + label_dx, 0.7 * bs + 0.08 * bs))
	label.global_position = Vector3(lp.x, ground + 0.55 * bs + hgt / 2.0, lp.y)
	parts.append(label)
	if ball:
		var spr: = Sprite3D.new()
		spr.texture = _ball_texture()
		spr.pixel_size = ball_w / 64.0
		spr.shaded = false
		spr.rotation_degrees.y = rot
		parent.add_child(spr)
		var ball_dx: = - block_w / 2.0 + ball_w / 2.0
		var bp: Vector2 = to_world.call(door + Vector2(side * (1.9 * bs + w / 2.0) + ball_dx, 0.7 * bs + 0.09 * bs))
		spr.global_position = Vector3(bp.x, ground + 0.55 * bs + hgt / 2.0, bp.y)
		parts.append(spr)
	var geoms: Array = inst.get_meta("geoms", [])
	geoms.append_array(parts)
	inst.set_meta("geoms", geoms)


func _slab(parent: Node3D, center: Vector3, size: Vector3, col: Color, rot_deg: = 0.0) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = size
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.7
	bm.material = mat
	mi.mesh = bm
	parent.add_child(mi)
	mi.global_position = center
	mi.rotation_degrees.y = rot_deg
	return mi


static var _ball_tex: Texture2D

static func _ball_texture() -> Texture2D:
	if _ball_tex:
		return _ball_tex
	var img: = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var c: = Vector2(31.5, 31.5)
	for y in 64:
		for x in 64:
			var d: = Vector2(x, y).distance_to(c)
			var col: = Color(0, 0, 0, 0)
			if d <= 30.0:
				col = Color(0.88, 0.16, 0.16) if y < 29 else Color(0.97, 0.97, 0.95)
				if d > 27.5 or absf(y - 31.5) < 3.0:
					col = Color(0.08, 0.08, 0.1)
				if d < 9.0:
					col = Color(0.08, 0.08, 0.1)
				if d < 6.0:
					col = Color(0.97, 0.97, 0.95)
			img.set_pixel(x, y, col)
	_ball_tex = ImageTexture.create_from_image(img)
	return _ball_tex




const HGSS_TREE_TINT: = Color(0.74, 0.86, 0.72)



const HGSS_SCALE: = 0.8
const KENNEY_TREE_SCALE: = 3.2

const HGSS_TREE: = "hgss/common/tree"
const HGSS_BUSH: = "hgss/common/bush"

const HGSS_BOULDER: = "hgss/common/boulder"


func _col_sink(g: Node3D, pos: Vector3, layer: = 1) -> StaticBody3D:
	if "--no-merged-colliders" in OS.get_cmdline_user_args():
		return null
	var key: = "%s:%d:%d:%d" % [g.name, floori(pos.x / COLLIDER_CELL), floori(pos.z / COLLIDER_CELL), layer]
	var sb: StaticBody3D = _col_sinks.get(key, null)
	if sb == null or not is_instance_valid(sb):
		sb = StaticBody3D.new()
		if layer != 1:
			sb.collision_layer = layer
			sb.collision_mask = 0
		sb.name = "Colliders_" + key.replace(":", "_").replace("-", "m")
		g.add_child(sb)
		_col_sinks[key] = sb
	return sb


func _tree(parent: Node3D, p: Vector3, models: Array, scale: = 0.0, collide: = true, ordered: = false) -> void :
	var id: String = models[_rng.randi() % models.size()]



	var hgss: = id.begins_with("hgss/")
	if scale == 0.0:
		scale = HGSS_SCALE if hgss else KENNEY_TREE_SCALE
	var opts: = {"scale": scale * _rng.randf_range(0.9, 1.15), "rot": _rng.randi_range(0, 359), 
		"collide": "trunk" if collide else "", "fade": "occluder", "vis_range": tree_view_range}
	if ordered:
		opts["scale"] = scale
		opts["rot"] = 0.0
	if collide:
		opts["collide_into"] = _col_sink(parent, p)
	if hgss:


		opts["billboard"] = true
		opts["tint"] = HGSS_TREE_TINT
		var hinst: = Props.place(parent, id, p, opts)
		hinst.add_to_group("leaf_source")
		return
	var pal: = _palette(data.get("look", {}).get("tree_palette", {}))
	if not pal.is_empty():
		opts["palette"] = pal
	var inst: = Props.place(parent, id, p, opts)
	inst.add_to_group("leaf_source")

	var w: = _rng.randf_range(1.2, 1.4)
	inst.scale *= Vector3(w, 1.0, w)



func _model_width(id: String, scale: float) -> float:
	var probe: = Props.place(self, id, Vector3.ZERO, {"scale": scale})
	var w: = Props.bounds(probe).size.x
	probe.free()
	return w


func _tree_lines() -> void :
	var g: = _group("TreeLines")
	for t in data.tree_lines:
		var a: = Vector3(t.from[0], 0, t.from[1])
		var b: = Vector3(t.to[0], 0, t.to[1])
		var out: = Vector3(t.get("out", [0, 0])[0], 0, t.get("out", [0, 0])[1])



		var step: = 2.3
		var row_off: = 2.1
		var stagger: = 1.15
		if String(t.models[0]).begins_with("hgss/"):
			var w: = _model_width(String(t.models[0]), HGSS_SCALE)
			step = w * 0.85
			row_off = w * 0.85
			stagger = w * 0.5
		var n: = maxi(int(a.distance_to(b) / step), 1)
		for row in int(t.get("rows", 2)):
			var off: = out * (row * row_off) + (Vector3.ZERO if row % 2 == 0 else (b - a).normalized() * stagger)
			for i in n + 1:
				var p: = a.lerp(b, float(i) / n) + off
				var jitter: = Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4))
				p += Vector3.ZERO if bool(t.get("ordered", false)) else jitter
				p.y = height_at(p.x, p.z)
				_tree(g, p, t.models, 0.0, true, bool(t.get("ordered", false)))
				if not await _tick():
					return


func _trees() -> void :
	var g: = _group("Trees")
	for t in data.trees:
		if t.has("tree_card"):
			preload("res://scripts/world/tree_cards.gd").place(g, _v(t.pos), t, _col_sink(g, _v(t.pos)))
		else:
			_tree(g, _v(t.pos), [t.model], 0.0, not bool(t.get("cover", false)), bool(t.get("ordered", false)))
		if not await _tick():
			return








func _canopy() -> void :
	var cfg: Variant = data.get("look", {}).get("canopy", null)
	if not (cfg is Dictionary):
		return
	var r: Array = data.rect
	var step: = maxf(float(cfg.get("step", 1.6)), 0.5)
	var base_scale: = float(cfg.get("scale", HGSS_SCALE))
	var ids: Array = cfg.get("models", [HGSS_TREE])
	var g: = _group("Canopy")
	canopy = g


	var rng: = RandomNumberGenerator.new()
	rng.seed = hash(map_file + ":canopy")
	var lists: = {}
	for id in ids:
		lists[id] = []
	var nx: = int(float(r[2]) / step) + 1
	var nz: = int(float(r[3]) / step) + 1
	for j in nz:
		for i in nx:
			var x: = float(r[0]) + (i + 0.5 + rng.randf_range(-0.28, 0.28)) * step
			var z: = float(r[1]) + (j + 0.5 + rng.randf_range(-0.28, 0.28)) * step
			lists[ids[rng.randi() % ids.size()]].append([x, z])
	for id in lists:
		await _canopy_mesh(g, id, lists[id], base_scale)


func _canopy_mesh(parent: Node3D, id: String, xs: Array, base_scale: float) -> void :
	if xs.is_empty():
		return
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash(map_file + ":canopy:" + id)
	var src: Node3D
	var mesh: Mesh
	if id.begins_with("vf_"):
		src = Node3D.new()
		parent.add_child(src)
		var card: = preload("res://scripts/world/tree_cards.gd").place(src, Vector3.ZERO, {"tree_card": id, "height_m": 1.0, "cover": true})
		var mi: = card.get_node("TreeCard") as MeshInstance3D
		mesh = mi.mesh.duplicate()
		mesh.material = mi.material_override
	else:
		src = load(Props.HGSS_ROOT + id + ".glb").instantiate()
		var mi: MeshInstance3D = Props.meshes(src)[0]
		mesh = mi.mesh.duplicate()
		for s in mesh.get_surface_count():
			mesh.surface_set_material(s, Props._hgss_material(mi.get_active_material(s), true, HGSS_TREE_TINT))
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		var x: float = xs[i][0]
		var z: float = xs[i][1]
		var p: = Vector3(x, height_at(x, z), z)
		var s: = base_scale * rng.randf_range(0.9, 1.15)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s, s)), p))
		if not await _tick():
			return
	var mmi: = MultiMeshInstance3D.new()
	mmi.name = "Canopy_" + id.get_file()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	src.free()




func _fences() -> void :
	var g: = _group("Fences")
	for f in data.fences:
		var a: = _v(f.from)
		var b: = _v(f.to)
		var dir: = b - a
		dir.y = 0.0
		var model: = String(f.get("model", "nature/fence_simple"))
		var s: = float(f.get("scale", 2.0))



		var native: = maxf(_model_width(model, s), 0.01)
		var n: = maxi(int(round(dir.length() / native)), 1)
		var yaw: = rad_to_deg(atan2( - dir.z, dir.x))
		for i in n:


			var at: = a.lerp(b, (i + 0.5) / n)



			at.y = height_at(at.x, at.z)
			var piece: = Props.place(g, model, at, {"scale": s})
			piece.scale.x *= dir.length() / n / native
			piece.rotation_degrees.y = yaw


			var c: = Props.bounds(piece).get_center()
			piece.global_position += Vector3(at.x - c.x, 0.0, at.z - c.z)
			if not await _tick():
				return
		var wc: = (a + b) / 2.0 + Vector3(0, 0.6, 0)
		Props.wall(g, wc, Vector3(absf(dir.x) + 0.3, 1.2, absf(dir.z) + 0.3), _col_sink(g, wc))


func _flowers() -> void :
	var g: = _group("Flowers")
	var kinds: = ["nature/flower_redA", "nature/flower_redB", "nature/flower_yellowA", "nature/flower_yellowB", 
		"nature/flower_purpleA", "nature/flower_purpleB"]
	for bed in data.flower_beds:
		var c: = _v(bed.center)
		if bed.get("tile", false):
			await _flower_tiles(g, c, float(bed.radius))
			continue
		for i in int(bed.count):
			var r: = sqrt(_rng.randf()) * float(bed.radius)
			var a: = _rng.randf() * TAU
			Props.place(g, kinds[_rng.randi() % kinds.size()], c + Vector3(cos(a), 0, sin(a)) * r, 
				{"scale": 2.0, "rot": _rng.randi_range(0, 359), "shadow": false, "vis_range": 50.0})
			if not await _tick():
				return
	_flush_flower_tiles(g)





const HGSS_FLOWER_Y: = 0.03
const HGSS_FLOWER_FRAMES: = "res://assets/models/hgss/common/flower%02d_%d.png"
const HGSS_FLOWER_SECONDS: = 0.25

var _flower_mats: = {}
var _flower_spots: = [[], []]


func _flower_material(kind: int) -> StandardMaterial3D:
	if _flower_mats.has(kind):
		return _flower_mats[kind]


	var frames: = AnimatedTexture.new()
	frames.frames = 3
	for f in 3:
		frames.set_frame_texture(f, load(HGSS_FLOWER_FRAMES % [kind, f + 1]))
		frames.set_frame_duration(f, HGSS_FLOWER_SECONDS)
	var m: = StandardMaterial3D.new()
	m.albedo_texture = frames
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.roughness = 1.0
	_flower_mats[kind] = m
	return m


func _flower_tiles(g: Node3D, c: Vector3, radius: float) -> void :
	var quad: = PlaneMesh.new()
	quad.size = Vector2.ONE
	var mats: = [_flower_material(1), _flower_material(2)]
	var reach: = int(ceil(radius))
	var merged: = not ("--no-merged-colliders" in OS.get_cmdline_user_args())
	for i in range( - reach, reach + 1):
		for j in range( - reach, reach + 1):
			if Vector2(i, j).length() > radius:
				continue
			var k: = _rng.randi() % 2
			var at: = Vector3(c.x + i, c.y + HGSS_FLOWER_Y, c.z + j)
			if merged:
				_flower_spots[k].append(at)
			else:
				var mi: = MeshInstance3D.new()
				mi.mesh = quad
				mi.material_override = mats[k]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				g.add_child(mi)
				mi.global_position = at
			if not await _tick():
				return



func _flush_flower_tiles(g: Node3D) -> void :
	var quad: = PlaneMesh.new()
	quad.size = Vector2.ONE
	for k in 2:
		var spots: Array = _flower_spots[k]
		if spots.is_empty():
			continue
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		mm.instance_count = spots.size()
		for n in spots.size():
			mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, spots[n]))
		var mmi: = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _flower_material(k + 1)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mmi)
	_flower_spots = [[], []]




func _palette(d: Dictionary) -> Dictionary:
	var out: = {}
	for k in d:
		out[k] = Color(String(d[k]))
	return out

func _rock_model(id: String) -> bool:
	return id.begins_with("nature/rock") or id.begins_with("nature/cliff")






func _cave_mouth(parent: Node3D, p: Dictionary) -> void :
	var size: Array = p.get("size", [2.4, 1.9])
	var grad: = Gradient.new()
	grad.set_color(0, Color(String(p.get("base", "#242428"))))
	grad.set_color(1, Color(String(p.get("top", "#060608"))))
	var gt: = GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 1)
	gt.fill_to = Vector2(0, 0)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = gt
	mat.disable_receive_shadows = true
	var qm: = QuadMesh.new()
	qm.size = Vector2(float(size[0]), float(size[1]))
	var mi: = MeshInstance3D.new()
	mi.name = "CaveMouth"
	mi.mesh = qm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = _v(p.pos) + Vector3(0, float(size[1]) / 2.0, 0)

	mi.rotation_degrees.y = float(p.get("rot", 0.0))
	if p.get("arch", false):
		_rock_arch(parent, p)





func _rock_arch(parent: Node3D, p: Dictionary) -> void :
	var size: Array = p.get("size", [2.4, 1.9])
	var span: = float(size[0])
	var op_h: = float(size[1])
	var jw: = 1.0
	var back: = -0.8
	var front: = 0.7
	var top: = op_h + 1.3
	var arch: = Node3D.new()
	arch.name = "RockArch"
	arch.position = _v(p.pos)
	arch.rotation_degrees.y = float(p.get("rot", 0.0))
	parent.add_child(arch)
	var seed: = hash(str(p.pos))
	_rock_block(arch, Rect2( - span / 2.0 - jw, back, jw, front - back), 0.0, top, seed)
	_rock_block(arch, Rect2(span / 2.0, back, jw, front - back), 0.0, top, seed + 1)
	_rock_block(arch, Rect2( - span / 2.0 - jw, back, span + 2.0 * jw, front - back), 
		op_h - 0.1, top, seed + 2)

	var sb: = StaticBody3D.new()
	var cs: = CollisionShape3D.new()
	var sh: = BoxShape3D.new()
	sh.size = Vector3(span + 2.0 * jw, top - (op_h - 0.1), front - back)
	cs.shape = sh
	sb.add_child(cs)
	arch.add_child(sb)
	sb.position = Vector3(0, (op_h - 0.1 + top) / 2.0, (back + front) / 2.0)



func _rock_block(parent: Node3D, rect: Rect2, base: float, top: float, seed: int) -> void :
	var top_at: = func(_x: float, _z: float) -> float: return top
	var base_at: = func(_x: float, _z: float) -> float: return base
	for line in CliffWall.outline(rect, {}, 0.3):
		var mi: = MeshInstance3D.new()
		mi.mesh = CliffWall.build(line.points, line.normals, line.closed, top_at, base_at, seed)
		mi.material_override = _cliff_mat()
		parent.add_child(mi)
	_cap(parent, rect, top, false)
	_cap(parent, rect, base, true)



func _cap(parent: Node3D, rect: Rect2, y: float, down: bool) -> void :
	var c: = rect.get_center()
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = rect.size
	mi.mesh = pm
	mi.material_override = _cliff_mat()
	mi.position = Vector3(c.x, y, c.y)
	if down:
		mi.rotation_degrees.x = 180.0
	parent.add_child(mi)


func _props() -> void :
	var g: = _group("Props")
	var batches: = {}
	var sprite_foliage: bool = data.get("roadside", {}).get("foliage_style", "") == "pallet_2d" or data.has("foliage_atlas")
	var rock_pal: = _palette(data.get("look", {}).get("rock_palette", {}))
	var tree_pal: = _palette(data.get("look", {}).get("tree_palette", {}))



	var game: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Game")
	for p in data.props:
		if sprite_foliage and (p.get("roadside", false) or p.has("flower_patch") or p.get("rim_foliage", false) or p.get("wall_cover", false)):
			continue


		if bool(p.get("batch", false)):
			var id: = String(p.model)
			var color: = String(p.get("petal_color", ""))
			var key: = id + color
			var origin: = Vector3.ZERO
			if p.get("roadside", false) or p.has("flower_patch"):
				var size: = float(data.get("roadside", {}).get("chunk_size", 8.0))
				var cx: = floori(float(p.pos[0]) / size)
				var cz: = floori(float(p.pos[1]) / size)
				key += "_%d_%d" % [cx, cz]
				origin = Vector3((cx + 0.5) * size, 0, (cz + 0.5) * size)
			if not batches.has(key):
				batches[key] = {"model": id, "color": color, "origin": origin, "transforms": []}
			var basis: = Basis(Vector3.UP, deg_to_rad(float(p.get("rot", 0.0)))).scaled(Vector3.ONE * float(p.get("scale", 1.0)))
			batches[key].transforms.append(Transform3D(basis, _v(p.pos) + Vector3(0, float(p.get("dy", 0.0)), 0)))
			continue


		var retire: String = String(p.get("hidden_by_flag", ""))
		if retire != "" and game != null and bool(game.flags.get(retire, false)):
			continue
		if p.get("cave", false):
			_cave_mouth(g, p)
			continue
		if p.get("sprite", ""):

			_sprite_prop(g, p)
			if not await _tick():
				return
			continue
		var opts: = {"scale": p.get("scale", 2.0), "rot": p.get("rot", 0), "collide": p.get("collide", ""), 
			"light": p.get("light", false), 
			"lamp_fireflies": preload("res://scripts/world/fireflies.gd").at_lamps(data)}
		for k in ["collide_layer", "collide_radius", "collide_height", "root", "stock", "town_colour", "fade"]:
			if p.has(k):
				opts[k] = p[k]


		if p.has("arena_wall"):
			opts["collide"] = "round"
			opts["collide_layer"] = 8
			opts["collide_radius"] = float(p["arena_wall"])
		if p.get("small", false):
			opts["shadow"] = false
			opts["vis_range"] = 50.0
		var mid: = String(p.model)
		if String(opts.get("collide", "")) == "" and mid in BENCH_MODELS:
			opts["collide"] = "box"


		if not ResourceLoader.exists((String(p.get("root", "res://assets/models/")) if p.has("root") or mid.begins_with("hgss/") or mid.begins_with("pallet_kit/") or mid.begins_with("viridian_kit/") or mid.begins_with("pewter_kit/") or mid.begins_with("cerulean_kit/") or mid.begins_with("rock_kit/") or mid.begins_with("forest_kit/") or mid.begins_with("indigo_kit/") else "res://assets/models/kenney/") + mid + ".glb"):
			push_warning("[world_builder] missing prop model %s (skipped)" % mid)
			continue
		if mid == HGSS_TREE or mid == HGSS_BUSH:


			opts["billboard"] = true
			opts["tint"] = HGSS_TREE_TINT



			opts["fade"] = "occluder"
		elif mid == HGSS_BOULDER:


			opts["billboard"] = true
			opts["sway"] = 0.0
		if not rock_pal.is_empty() and _rock_model(mid):
			opts["palette"] = rock_pal
		elif not tree_pal.is_empty() and mid.begins_with("nature/"):
			opts["palette"] = tree_pal


		if String(opts.get("collide", "")) != "" and not opts.has("collide_layer"):
			opts["collide_into"] = _col_sink(g, _v(p.pos))
		var node: = Props.place(g, p.model, _v(p.pos) + Vector3(0, float(p.get("dy", 0.0)), 0), opts)
		if node != null and p.has("decor"):
			_decor(node, p.decor)
		if node != null and p.get("rest", false):

			var seat: Node3D = load("res://scripts/world/bench_seat.gd").new()
			seat.rot = float(p.get("rot", 0.0))
			g.add_child(seat)
			seat.global_position = node.global_position
		if p.has("foam_y"):
			_foam_ring(g, Vector3(p.pos[0], float(p["foam_y"]), p.pos[1]), float(p.get("foam_r", 1.4)))


		if node != null and p.get("group", ""):
			node.add_to_group(String(p["group"]))
		if not await _tick():
			return
	for key in batches:
		var batch: Dictionary = batches[key]
		_deck_tiles(g, batch.model, batch.transforms, String(key).get_file(), "", batch.color, batch.origin)
	if sprite_foliage:
		var cards: Node3D = load("res://scripts/world/foliage_cards.gd").new()
		cards.name = "_FoliageCards"
		g.add_child(cards)
		await cards.build(g, data, _tick, _run_off_thread if _off_thread_ok() else Callable())



func _foam_ring(parent: Node3D, at: Vector3, r: float) -> void :
	var m: = MeshInstance3D.new()
	var q: = QuadMesh.new()
	q.size = Vector2(r * 2.0, r * 2.0)
	q.orientation = PlaneMesh.FACE_Y
	m.mesh = q
	var mat: = ShaderMaterial.new()
	mat.shader = load("res://shaders/rock_foam.gdshader")
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at + Vector3(0, 0.03, 0)
	parent.add_child(m)






func _sprite_prop(parent: Node3D, p: Dictionary) -> void :
	var id: = String(p.sprite)
	var tex: Texture2D = load("res://assets/sprites/%s.png" % id)
	if tex == null:
		push_warning("[world_builder] missing prop sprite %s" % id)
		return
	var h: = float(p.get("height", 1.3))
	var spr: = Sprite3D.new()
	spr.name = id
	spr.add_to_group("sprite_prop")
	spr.set_meta("sprite", id)
	spr.texture = tex
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.shaded = true
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	spr.pixel_size = h / maxf(1.0, float(tex.get_height()))
	parent.add_child(spr)
	spr.global_position = _v(p.pos) + Vector3(0, h / 2.0, 0)
	if String(p.get("collide", "")) != "":
		var w: = h * float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
		Props.wall(parent, spr.global_position, Vector3(w, h, 0.4))






const SCATTER_CELL: = 16.0
const SCATTER_RANGE: = 90.0


func _scatter() -> void :
	for layer in data.get("scatter", []):
		var per_model: Dictionary
		if _off_thread_ok():
			per_model = await _layer_transforms_threaded(layer)
		else:
			per_model = await _layer_transforms(layer)
		for id in per_model:
			await _scatter_mesh(layer, id, per_model[id])






func _off_thread_ok() -> bool:
	return OS.has_feature("threads") and frame_budget > 0 and not Engine.is_editor_hint() and is_inside_tree()


func _layer_transforms_threaded(layer: Dictionary) -> Dictionary:
	var rng: = RandomNumberGenerator.new()
	rng.seed = _rng.seed
	rng.state = _rng.state
	var out: = {}
	await _run_off_thread( func() -> void :
		out.merge(_layer_transforms_pure(layer, rng)))
	_rng.state = rng.state
	return out





var _tasks: Array[int] = []


func _run_off_thread(fn: Callable) -> bool:
	var work: = Time.get_ticks_usec() - _work_usec
	_max_work = maxi(_max_work, work)
	if work > _limit_usec * 2 and work > 8000:
		P1Prof.span("%s slice overrun (before off-thread)" % map_file.get_file().get_basename(), work)
	var task: = WorkerThreadPool.add_task(fn)
	_tasks.append(task)
	var tree: = Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_tasks.erase(task)
	_new_frame()
	return is_inside_tree()


func _notification(what: int) -> void :
	if what == NOTIFICATION_PREDELETE:
		for t in _tasks:
			WorkerThreadPool.wait_for_task_completion(t)
		_tasks.clear()




func _layer_transforms_pure(layer: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var out: = {}
	for id in layer.models:
		out[id] = []
	var noise: = FastNoiseLite.new()
	noise.seed = hash(String(layer.get("name", "")) + map_file)
	noise.frequency = 0.15
	var clump: = float(layer.get("clump", 0.0))
	var sc: Array = layer.get("scale", [1.4, 2.4])
	for a in layer.areas:
		for i in int(float(a[2]) * float(a[3]) * float(layer.density)):
			var p: = Vector3(rng.randf_range(a[0], a[0] + a[2]), 0, rng.randf_range(a[1], a[1] + a[3]))
			if clump > 0.0 and noise.get_noise_2d(p.x, p.z) * 0.5 + 0.5 < clump:
				continue
			if _blocked(p):
				continue
			p.y = height_at(p.x, p.z)
			var b: = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(float(sc[0]), float(sc[1])))
			out[layer.models[rng.randi() % layer.models.size()]].append(Transform3D(b, p))
	return out


func _layer_transforms(layer: Dictionary) -> Dictionary:
	var out: = {}
	for id in layer.models:
		out[id] = []
	var noise: = FastNoiseLite.new()
	noise.seed = hash(String(layer.get("name", "")) + map_file)
	noise.frequency = 0.15
	var clump: = float(layer.get("clump", 0.0))
	var sc: Array = layer.get("scale", [1.4, 2.4])
	for a in layer.areas:
		for i in int(float(a[2]) * float(a[3]) * float(layer.density)):
			if not await _tick():
				return out
			var p: = Vector3(_rng.randf_range(a[0], a[0] + a[2]), 0, _rng.randf_range(a[1], a[1] + a[3]))
			if clump > 0.0 and noise.get_noise_2d(p.x, p.z) * 0.5 + 0.5 < clump:
				continue
			if _blocked(p):
				continue
			p.y = height_at(p.x, p.z)
			var b: = Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(float(sc[0]), float(sc[1])))
			out[layer.models[_rng.randi() % layer.models.size()]].append(Transform3D(b, p))
	return out


func _scatter_mesh(layer: Dictionary, id: String, xs: Array) -> void :
	if xs.is_empty():
		return
	var src: Node3D = load(Props.ROOT + id + ".glb").instantiate()
	var mi: MeshInstance3D = Props.meshes(src)[0]
	var mesh: Mesh = mi.mesh.duplicate()
	var glow: = float(layer.get("glow", 0.0))
	var pal: = _palette(layer.get("palette", {}))
	for s in mesh.get_surface_count():
		var m: Material = Props._remap(mi.get_active_material(s), null, pal)
		if m is StandardMaterial3D:
			var sm: StandardMaterial3D = m.duplicate()
			sm.vertex_color_use_as_albedo = true
			if glow > 0.0 and String(sm.resource_name).begins_with("color"):
				sm.emission_enabled = true
				sm.emission = sm.albedo_color
				sm.emission_energy_multiplier = glow
			m = sm
		mesh.surface_set_material(s, m)



	var cells: = {}
	for t: Transform3D in xs:
		var key: = Vector2i(floori(t.origin.x / SCATTER_CELL), floori(t.origin.z / SCATTER_CELL))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(t)
	var base: = "%s_%s" % [String(layer.get("name", "Scatter")), id.get_file()]
	for key in cells:
		var cell: Array = cells[key]
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = cell.size()
		for i in cell.size():
			mm.set_instance_transform(i, cell[i])
			var v: = _rng.randf_range(0.88, 1.08)
			mm.set_instance_color(i, Color(v, v, v * 0.97))
		if not await _tick():
			return
		var mmi: = MultiMeshInstance3D.new()
		mmi.name = "%s_%d_%d" % [base, key.x, key.y]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = SCATTER_RANGE
		_root.add_child(mmi)
	src.free()




func _sun_shafts() -> void :
	var list: Array = data.get("sun_shafts", [])
	if list.is_empty():
		return
	var g: = _group("SunShafts")
	for s in list:
		var n: = Node3D.new()
		n.set_script(SUN_SHAFT)
		n.position = _v(s.pos)
		n.set("radius", float(s.get("radius", 2.2)))
		n.set("height", float(s.get("height", 9.0)))
		n.set("tilt_deg", float(s.get("tilt", 10.0)))
		n.set("opacity", float(s.get("opacity", 0.2)))
		n.set("mote_count", int(s.get("motes", 14)))
		n.set("shaft_seed", int(s.get("seed", 0)))
		g.add_child(n)
		if not await _tick():
			return



func _volcanoes() -> void :
	var list: Array = data.get("volcanoes", [])
	if list.is_empty():
		return
	var g: = _group("Volcanoes")
	for v in list:
		var n: = Node3D.new()
		n.set_script(VOLCANO)
		n.position = _v(v.pos) + Vector3(0, float(v.get("y", 0.0)), 0)
		n.set("radius", float(v.get("radius", 7.0)))
		n.set("height", float(v.get("height", 11.0)))
		n.set("crater", float(v.get("crater", 2.2)))
		n.set("volcano_seed", int(v.get("seed", 0)))
		g.add_child(n)


func _blocked(p: Vector3) -> bool:
	for r in data.paths:
		if p.x > r[0] - 0.4 and p.x < r[0] + r[2] + 0.4 and p.z > r[1] - 0.4 and p.z < r[1] + r[3] + 0.4:
			return true
	for w in data.water:
		var r: Array = w.rect
		if p.x > r[0] - 1.0 and p.x < r[0] + r[2] + 1.0 and p.z > r[1] - 1.0 and p.z < r[1] + r[3] + 1.0:
			return true
	for b in data.buildings:
		if absf(p.x - b.pos[0]) < 6.0 and absf(p.z - b.pos[1]) < 5.5:
			return true
	for g in data.get("tall_grass", []):
		var gp: Array = g.pos
		var gs: Array = g.size
		if absf(p.x - gp[0]) < gs[0] / 2.0 + 0.5 and absf(p.z - gp[1]) < gs[1] / 2.0 + 0.5:
			return true
	for pl in data.get("plateaus", []):
		var r: Array = pl.rect
		var near_x: = absf(p.x - r[0]) < 0.6 or absf(p.x - (r[0] + r[2])) < 0.6
		var near_z: = absf(p.z - r[1]) < 0.6 or absf(p.z - (r[1] + r[3])) < 0.6
		var in_x: bool = p.x > r[0] - 0.6 and p.x < r[0] + r[2] + 0.6
		var in_z: bool = p.z > r[1] - 0.6 and p.z < r[1] + r[3] + 0.6
		if (near_x and in_z) or (near_z and in_x):
			return true
		for s in pl.get("ramps", []):
			if s.get("inset", false):

				var probe: = PathMask.inset_probe(pl, s)
				var strip: = PathMask.inset_rect(pl, s, _height_excluding(probe.x, probe.y, pl))
				if strip.grow(0.6).has_point(Vector2(p.x, p.z)):
					return true
				continue
			var run: = float(pl.h) * RAMP_SLOPE + 0.5
			var half: = float(s.width) / 2.0 + 0.6
			match String(s.side):
				"e":
					if p.x > r[0] + r[2] - 0.5 and p.x < r[0] + r[2] + run and absf(p.z - s.at) < half:
						return true
				"w":
					if p.x < r[0] + 0.5 and p.x > r[0] - run and absf(p.z - s.at) < half:
						return true
				"n":
					if p.z < r[1] + 0.5 and p.z > r[1] - run and absf(p.x - s.at) < half:
						return true
				"s":
					if p.z > r[1] + r[3] - 0.5 and p.z < r[1] + r[3] + run and absf(p.x - s.at) < half:
						return true
	return false


func _walls() -> void :
	var g: = _group("Walls")



	var water: Array = []
	for wt in data.water:
		water.append(wt.rect)
	var bridges: = _bridge_rects()
	for r in data.walls:

		var wh: = float(r[4]) if r.size() > 4 else 6.0
		var rect: = Rect2(r[0], r[1], r[2], r[3])
		var water_wall: = false
		for wr in water:
			if absf(float(wr[0]) - r[0]) < 0.01 and absf(float(wr[1]) - r[1]) < 0.01\
			and absf(float(wr[2]) - r[2]) < 0.01 and absf(float(wr[3]) - r[3]) < 0.01:
				water_wall = true
				break

		var strips: Array = [rect]
		if water_wall:
			for br in bridges:
				strips = WaterShore.minus(strips, br)
		for s: Rect2 in strips:
			if s.size.x <= 0.01 or s.size.y <= 0.01:
				continue
			var sb: = Props.wall(g, Vector3(s.get_center().x, wh / 2.0, s.get_center().y), Vector3(s.size.x, wh, s.size.y))
			if water_wall:
				sb.collision_layer = WATER_LAYER
