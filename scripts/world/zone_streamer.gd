extends Node











const AsyncAssets: = preload("res://scripts/async_assets.gd")
const WorldBuilderScript: = preload("res://scripts/world/world_builder.gd")
const PokemonSprites: = preload("res://scripts/pokemon_sprites.gd")

signal zone_changed(zone_id: String, zone_name: String)

@export_file("*.json") var world_file: = "res://data/world.json"


@export var neighbor_range: = 40.0


@export var unload_margin: = 14.0

const URGENT_RANGE: = 14.0

@export var announce: = true

var _place_card: Control

var atlas: = {}
var zones: = {}
var loaded: = {}
var _loading: = {}
var _last_instantiated_frame: = -1
var _sprites_loading: = {}
var _pending: = {}
var active: = ""
var _booted: = false
var _preparing: = ""
var _prep_keep: Array = []

var debug_goto: = ""


var _threads: = OS.has_feature("threads")


func _exit_tree() -> void :
	AsyncAssets.abandon(_loading.values())
	_loading.clear()
	WorldBuilderScript.drain_prefetch()


func _ready() -> void :
	add_to_group("zone_streamer")
	var title_layer: = CanvasLayer.new()
	title_layer.layer = 5
	add_child(title_layer)
	_place_card = preload("res://scripts/ui/place_name_card.gd").new()
	title_layer.add_child(_place_card)
	atlas = JSON.parse_string(FileAccess.get_file_as_string(world_file))
	for z in atlas.zones:
		zones[z.id] = z

	for id in zones:
		for n in zones[id].neighbors:
			if not zones.has(n):
				push_warning("zones: %s lists neighbour %s, which no zone defines (yet)" % [id, n])
	P1Prof.note("streamer: %d zones in atlas" % zones.size())
	_boot.call_deferred()




func _boot() -> void :
	if Transitions.busy():
		return
	var p: Node3D = Game.get_player()
	if p:
		p.set_physics_process(false)
	var spawn: String = await prepare(Transitions.pending_spawn)
	Transitions.pending_spawn = spawn
	if p:
		Transitions.place_player(p)
		p.set_physics_process(true)




func prepare(spawn: String) -> String:
	_reap_all()
	var _p1_t0: = Time.get_ticks_usec()
	var zid: = ""
	for z in atlas.zones:
		if spawn != "" and z.spawns.has(spawn):
			zid = z.id
	if zid == "":
		zid = atlas.start.zone
		spawn = atlas.start.spawn
	_preparing = zid
	if not loaded.has(zid):
		var _p1_load: = Time.get_ticks_usec()
		var packed: PackedScene
		if _threads:
			packed = await AsyncAssets.resource(zones[zid].scene)
		else:
			packed = load(zones[zid].scene)
		if packed == null:
			_preparing = ""
			push_error("zones: cannot load arrival %s" % zid)
			return spawn
		await _add_zone(zid, packed)
		P1Prof.span("zone prepare %s load+instantiate" % zid, Time.get_ticks_usec() - _p1_load)





	if not loaded[zid].is_built or not loaded[zid].is_decorated:
		var _p1_build: = Time.get_ticks_usec()
		var _p1_f: = Engine.get_frames_drawn()
		var w: Node = loaded[zid].get_node_or_null("World")
		if w and w.has_method("boost_build"):
			w.boost_build()
		if not loaded[zid].is_built:
			await loaded[zid].built
		if not loaded[zid].is_decorated:
			await loaded[zid].decorated
		P1Prof.step("zone", "%s await built+decorated" % zid, _p1_build, _p1_f)



	await _prepare_neighbours(zid, spawn)
	preload("res://scripts/world/spawn_queue.gd").flush()

	var pw: Node = loaded[zid].get_node_or_null("World")
	if pw != null and pw.has_method("prewarm_programs"):
		var _p1_pw: = Time.get_ticks_usec()
		await pw.prewarm_programs()
		P1Prof.span("zone prepare %s prewarm" % zid, Time.get_ticks_usec() - _p1_pw)
	_preparing = ""
	_set_active(zid, false)
	_prep_keep.clear()
	_booted = true
	P1Prof.span("zone prepare %s TOTAL" % zid, Time.get_ticks_usec() - _p1_t0)
	P1Prof.snapshot("zone %s ready" % zid)
	return spawn




func _prepare_neighbours(zid: String, spawn: String) -> void :
	var at: = Vector3.INF
	if Transitions.pending_point.is_finite():
		at = Transitions.pending_point
	else:
		for sp in get_tree().get_nodes_in_group("spawn_point"):
			if sp.name == spawn and loaded.has(zid) and loaded[zid].is_ancestor_of(sp):
				at = sp.global_position
				break
	if not at.is_finite():
		return
	for n: String in zones[zid].neighbors:
		if not zones.has(n) or _rect_dist(n, at) > neighbor_range:
			continue
		_prep_keep.append(n)
		if not loaded.has(n):
			var waited: = 0
			while _in_flight(n) and waited < 90:
				await get_tree().process_frame
				waited += 1
				if loaded.has(n):
					break
			if not loaded.has(n):
				var packed: PackedScene = await AsyncAssets.resource(zones[n].scene) if _threads else load(zones[n].scene)
				if packed == null:
					continue
				await _add_zone(n, packed)
		if not loaded.has(n):
			continue
		var z: Node = loaded[n]
		var w: Node = z.get_node_or_null("World")
		if w != null and w.has_method("boost_build"):
			w.boost_build()
		while is_instance_valid(z) and not z.is_decorated:
			await get_tree().process_frame



func teleport(spawn: String) -> void :
	var p: Node3D = Game.get_player()
	if p == null:
		return
	p.set_physics_process(false)
	Transitions.pending_spawn = await prepare(spawn)
	Transitions.place_player(p)
	p.set_physics_process(true)


func _process(_d: float) -> void :
	if not _doomed.is_empty():
		_reap.call_deferred(REAP_MS)
	if debug_goto != "" and _booted:
		var target: = debug_goto
		debug_goto = ""
		teleport(target)
	_poll_loading()
	if not _booted:
		return
	var p: Node3D = Game.get_player()
	if p == null:
		return
	var here: = _zone_at(p.global_position)
	if here != "" and here != active:
		_set_active(here, announce)
	_request_nearby(p.global_position)
	_unload_far(p.global_position)


	for id in loaded:
		var z: Node = loaded[id]
		if not z.is_built:
			var w: Node = z.get_node_or_null("World")
			if w != null and "urgent" in w:
				w.urgent = _rect_dist(id, p.global_position) < URGENT_RANGE


func _rect(id: String) -> Rect2:
	var r: Array = zones[id].rect
	return Rect2(r[0], r[1], r[2], r[3])




func _regions(id: String) -> Array:
	return zones[id].get("regions", [zones[id].rect])


func _contains(id: String, pt: Vector2, margin: = 0.0) -> bool:
	for r: Array in _regions(id):
		if Rect2(r[0], r[1], r[2], r[3]).grow(margin).has_point(pt):
			return true
	return false


func _rect_dist(id: String, pos: Vector3) -> float:
	var p: = Vector2(pos.x, pos.z)
	var best: = INF
	for r: Array in _regions(id):
		var bounds: = Rect2(r[0], r[1], r[2], r[3])
		best = minf(best, p.distance_to(Vector2(clampf(p.x, bounds.position.x, bounds.end.x), clampf(p.y, bounds.position.y, bounds.end.y))))
	return best


func _zone_at(pos: Vector3) -> String:
	var pt: = Vector2(pos.x, pos.z)

	if active != "" and _contains(active, pt, 1.0):
		return active
	for id in zones:
		if _contains(id, pt):
			return id
	return ""





const DEFAULT_ENV: = "res://resources/look/overworld_env.tres"
const GROUND_TINTS: = {"tint_a": Color(1, 1, 0.92), "tint_b": Color(0.78, 0.9, 0.78), "tint_c": Color(1.06, 1.02, 0.8)}
const GROUND_DESATURATE: = 0.0

func _apply_look(id: String) -> void :
	var look: Dictionary = zones[id].get("look", {})
	var ow: = get_parent()
	var env: = ow.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env:
		var path: = String(look.get("env", ""))
		var next_env: Environment = load(path if path != "" and ResourceLoader.exists(path) else DEFAULT_ENV)
		if env.environment != next_env:
			env.environment = next_env



		var fd: = float(look.get("fog_density", -1.0))
		var fs: = float(look.get("fog_scale", 1.0))
		if env.environment and fd >= 0.0:
			env.environment.fog_density = fd
		var tod: = get_tree().get_first_node_in_group("time_of_day")
		if tod and tod.has_method("set_zone_fog"):
			tod.set_zone_fog(fd, fs)
	var ground: = ow.get_node_or_null("Ground") as MeshInstance3D
	if ground and ground.mesh and ground.mesh.get_surface_count() > 0:
		var gm: = ground.mesh.surface_get_material(0)
		if gm is ShaderMaterial:
			var g: Dictionary = look.get("ground", {})
			for key in GROUND_TINTS:
				var c: Variant = g.get(key, null)
				gm.set_shader_parameter(key, Color(String(c)) if c != null else GROUND_TINTS[key])
			gm.set_shader_parameter("desaturate", float(g.get("desaturate", GROUND_DESATURATE)))
	var sun: = ow.get_node_or_null("Sun")
	if sun and "base_energy" in sun:
		sun.base_energy = float(look.get("sun_energy", 1.6))

	var rig: = get_tree().get_first_node_in_group("camera_rig")
	if rig and rig.has_method("set_zone_distance"):
		rig.set_zone_distance(float(look.get("camera_distance", 0.0)))

	if rig and rig.has_method("set_zone_camera"):
		rig.set_zone_camera(float(look.get("camera_yaw", 0.0)), float(look.get("camera_pitch", 0.0)))


	if rig and rig.has_method("set_zone_camera_near"):
		var rc: Array = look.get("camera_pitch_range", [])
		var near_rect: = Rect2(float(rc[0]), float(rc[1]), float(rc[2]), float(rc[3])) if rc.size() == 4 else Rect2()
		rig.set_zone_camera_near(float(look.get("camera_pitch_near", 0.0)), near_rect)

	if rig and rig.has_method("set_zone_far"):
		rig.set_zone_far(float(look.get("camera_far", 0.0)))


	if env and env.environment:
		Settings.apply_quality_env(env.environment)



func active_look() -> Dictionary:
	return zones.get(active, {}).get("look", {})



func active_field() -> String:
	return String(zones.get(active, {}).get("field", ""))



func active_name() -> String:
	return String(zones.get(active, {}).get("name", ""))


func _set_active(id: String, _show_name: bool) -> void :
	SpikeLog.mark("zone_border:%s" % id)
	var _p1_look: = Time.get_ticks_usec()
	_apply_look(id)
	P1Prof.span("streamer _set_active %s _apply_look" % id, Time.get_ticks_usec() - _p1_look)
	active = id
	Game.flags["visited_" + id] = true

	if id == "viridian_forest":
		AnalyticsBeats.beat_once("forest_entered")
	elif id == "pewter_city":
		AnalyticsBeats.beat_once("pewter_reached")
	zone_changed.emit(id, zones[id].name)
	if announce:
		_place_card.request(id, zones[id].name)
	_apply_canopies()
	_apply_backdrops()
	print("[zones] active: %s (loaded: %s)" % [id, ", ".join(loaded.keys())])





func _request_nearby(pos: Vector3) -> void :
	if active == "":
		return
	for n in [active] + Array(zones[active].neighbors):
		if not zones.has(n) or loaded.has(n) or _in_flight(n):
			continue
		if n != active and _rect_dist(n, pos) > neighbor_range:
			continue
		_start_load(n)
		break





func _apply_canopies() -> void :
	for zid in loaded:
		var z: Node = loaded[zid]
		if z.has_method("set_canopy_visible"):
			z.set_canopy_visible(zid != active)




func _apply_backdrops() -> void :
	for zid in loaded:
		var z: Node = loaded[zid]
		if z.has_method("set_backdrop_visible"):
			z.set_backdrop_visible(zid == active)


func _start_load(id: String) -> void :
	_loading[id] = zones[id].scene
	if _threads:
		ResourceLoader.load_threaded_request(zones[id].scene)
		WorldBuilderScript.prefetch("res://data/maps/%s.json" % id)
	else:


		_loading.erase(id)
		_pending[id] = ResourceLoader.load(zones[id].scene)


func _poll_loading() -> void :
	var p: Node3D = Game.get_player()
	var pos: = p.global_position if p else Vector3.INF


	for id in _pending.keys():
		if not _in_range(id, pos):
			continue
		var scene: PackedScene = _pending[id]
		_pending.erase(id)
		if not loaded.has(id) and scene != null:
			_add_zone(id, scene)
		return
	for id in _loading.keys():
		var path: String = _loading[id]
		var st: = ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			if not _in_range(id, pos):
				continue
			if not WorldBuilderScript.prefetch_done("res://data/maps/%s.json" % id):
				continue
			_loading.erase(id)
			if not loaded.has(id):
				var _p1_get: = Time.get_ticks_usec()
				var _p1_scene: PackedScene = ResourceLoader.load_threaded_get(path)
				P1Prof.span("streamer threaded_get %s" % id, Time.get_ticks_usec() - _p1_get)
				_add_zone(id, _p1_scene)
				return
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_loading.erase(id)
			push_error("zones: failed to load %s" % path)


func _in_flight(id: String) -> bool:
	return _loading.has(id) or _pending.has(id) or _sprites_loading.has(id)


func _in_range(id: String, pos: Vector3) -> bool:
	return id == active or not pos.is_finite() or _rect_dist(id, pos) <= neighbor_range


func _add_zone(id: String, scene: PackedScene) -> void :
	while _sprites_loading.has(id):
		await get_tree().process_frame
	if loaded.has(id):
		return
	_sprites_loading[id] = true
	await Encounters.prepare_scene(scene, "zone:" + id)
	if not is_inside_tree():
		_sprites_loading.erase(id)
		return
	while _last_instantiated_frame == Engine.get_process_frames():
		await get_tree().process_frame
	_last_instantiated_frame = Engine.get_process_frames()
	_sprites_loading.erase(id)
	var _p1_i: = Time.get_ticks_usec()
	SpikeLog.mark("zone_add:%s" % id)
	if _doomed_ids.has(id):
		_reap_all()
	var z: Node3D = scene.instantiate()
	P1Prof.span("streamer _add_zone %s instantiate" % id, Time.get_ticks_usec() - _p1_i)
	loaded[id] = z



	if z.has_signal("decorated"):
		z.decorated.connect( func() -> void :
			if loaded.get(id) == z and z.has_method("set_canopy_visible"):
				z.set_canopy_visible(id != active)
			if loaded.get(id) == z and z.has_method("set_backdrop_visible"):
				z.set_backdrop_visible(id == active))



	if id == "route_1" and z.has_signal("built"):
		z.built.connect( func() -> void :
			await get_tree().physics_frame
			if loaded.get(id) == z and is_instance_valid(z):
				Game.spawn_tutorial_wounded_in(z), CONNECT_ONE_SHOT)
	if get_parent().is_node_ready():
		var _p1_a: = Time.get_ticks_usec()
		get_parent().add_child(z)
		P1Prof.span("streamer _add_zone %s add_child" % id, Time.get_ticks_usec() - _p1_a)
	else:
		get_parent().add_child.call_deferred(z)






func _unload_far(pos: Vector3) -> void :
	if active == "":
		return
	var keep: = [active] + Array(zones[active].neighbors)
	if _preparing != "":
		keep.append(_preparing)
	keep.append_array(_prep_keep)
	var free_at: = neighbor_range + unload_margin
	for id in loaded.keys():
		if keep.has(id) or not loaded[id].is_decorated:
			continue
		if _rect_dist(id, pos) <= free_at:
			continue
		print("[zones] unload %s" % id)
		SpikeLog.mark("zone_unload:%s" % id)
		_doom(id, loaded[id])
		loaded.erase(id)







const REAP_MS: = 2.0
var _doomed: Array = []
var _doomed_ids: = {}


func _doom(id: String, z: Node) -> void :
	_doomed_ids[id] = z
	_doomed.append([z, false])


	var gone: = PokemonSprites.release("zone:" + id, PokemonSprites.party_keys(Game.party))
	print("[zones] %s: released %d species sprites" % [id, gone])





func _reap_descends(n: Node) -> bool:
	if n.get_child_count() == 0:
		return false
	return n.get_class() == "Node3D" and (n.get_script() == null or n.name == "World" or _doomed_ids.values().has(n))



func _reap(budget_ms: float) -> void :
	SpikeLog.mark("zone_reap")
	var t0: = Time.get_ticks_usec()
	while not _doomed.is_empty() and (Time.get_ticks_usec() - t0) / 1000.0 < budget_ms:
		var e: Array = _doomed.pop_back()
		var n = e[0]
		if not is_instance_valid(n):
			continue
		if e[1] or not _reap_descends(n):



			var parent: Node = n.get_parent()
			if parent != null and parent.get_node_or_null(NodePath(String(n.name))) != n:
				continue
			n.free()
			continue
		_doomed.append([n, true])
		var kids: Array = n.get_children()
		for i in range(kids.size() - 1, -1, -1):
			_doomed.append([kids[i], false])
	if _doomed.is_empty():
		_doomed_ids.clear()



func _reap_all() -> void :
	_reap(INF)
