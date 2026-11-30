extends Node
# Checks of the five Seafoam floors (feature seafoam-floors). Each case reads data or instantiates a scene with chosen
# story flags. Prints "SEA ok <case>" or "SEA FAIL <case>: <why>".
# usage: godot --headless --path . res://tools/checks/seafoam_harness.tscn
const CaptureRules := preload("res://scripts/stats/capture.gd")
var failed := 0
var _scene_root: Node


func _ok(cond: bool, what: String, why: String = "") -> void:
	if cond:
		print("SEA ok ", what)
	else:
		print("SEA FAIL ", what, ": ", why)
		failed += 1


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


# Instantiates `scene` with exactly `flags` set; returns the root (kept in _scene_root until _drop()).
func _load(scene: String, flags: Dictionary) -> Node:
	Game.flags.clear()
	for k in flags:
		Game.flags[k] = flags[k]
	_scene_root = (load(scene) as PackedScene).instantiate()
	add_child(_scene_root)
	await _wait(12)
	for i in 20:                                      # let the colliders the rooms build at runtime settle in the physics server
		await get_tree().physics_frame
	return _scene_root


func _drop() -> void:
	if is_instance_valid(_scene_root):
		_scene_root.queue_free()
	await _wait(3)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://seafoam_harness"))
	SaveGame._platform_done = true
	SaveGame.legacy_path = ""
	SaveGame.path = "user://seafoam_harness/save.json"
	await _wait(5)
	_manifest()
	_new_floors()
	await _lake()
	await _stairs()
	await _b4f()
	await _current()
	await _b3f()
	await _items_and_b4f_water()
	await _flags_and_stairs()
	await _b2f_visuals()
	_scatter_installed()
	await _b2f_ring()
	await _b2f_kit_walls()
	await _b2f_manifest_and_stairs()
	await _b2f_chambers()
	await _b2f_whole_puzzle()
	await _b2f_wall_variety()
	await _b2f_decor()
	await _b2f_atmosphere()
	print("SEA done failed=", failed)
	get_tree().quit(1 if failed > 0 else 0)


const MANIFEST := "res://data/interiors/seafoam.json"
const ROOMS := ["SeafoamEast", "SeafoamLake", "SeafoamWest", "SeafoamB2F", "SeafoamB3F", "SeafoamB4F"]


# Six rooms for the five floors, in order, each with its scene path; the old spawns are still listed.
func _manifest() -> void:
	var m = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var rooms: Array = m.get("rooms", []) if m is Dictionary else []
	var names := []
	var spawns := {}
	var paths_ok := true
	for r in rooms:
		names.append(r.get("node", ""))
		spawns[r.get("node", "")] = r.get("spawns", [])
		paths_ok = paths_ok and String(r.get("scene", "")) == "res://scenes/interiors/seafoam/%s.tscn" % r.get("node", "")
	var old_ok: bool = (spawns.get("SeafoamEast", []) as Array).has("sf_east_in") and (spawns.get("SeafoamEast", []) as Array).has("sf_east_up") \
		and (spawns.get("SeafoamWest", []) as Array).has("sf_west_in") and (spawns.get("SeafoamWest", []) as Array).has("sf_west_up")
	var lake: Array = spawns.get("SeafoamLake", [])
	var lake_ok: bool = lake.has("sf_east_stair") and lake.has("sf_west_stair") and lake.has("sf_b1f_down")
	_ok(names == ROOMS and paths_ok and old_ok and lake_ok, "seafoam_manifest_floors", "rooms=%s scene paths ok=%s old spawns ok=%s lake ok=%s" % [names, paths_ok, old_ok, lake_ok])


const SEAFOAM_SET := "res://scenes/interiors/seafoam_interiors.tscn"
const SEAFOAM_DIR := "res://scenes/interiors/seafoam/"
const SEAFOAM_TABLE := "res://data/encounters/seafoam.json"
# room -> [marker names], and "room/door" -> destination spawn
const NEW_MARKERS := {"SeafoamB2F": ["sf_b2f_up", "sf_b2f_down"], "SeafoamB3F": ["sf_b3f_up", "sf_b3f_down"], "SeafoamB4F": ["sf_b4f_up"]}
const NEW_DOORS := {"SeafoamB2F/SfStairUp": "sf_b1f_down", "SeafoamB2F/SfStairDown": "sf_b3f_up", "SeafoamB3F/SfStairUp": "sf_b2f_down", "SeafoamB3F/SfStairDown": "sf_b4f_up", "SeafoamB4F/SfStairUp": "sf_b3f_down"}


func _walk(n: Node, out: Array) -> void:
	out.append(n)
	for c in n.get_children():
		_walk(c, out)


# The three new floors load with the markers and stair doors of the design, no trainers, a wild zone on the Seafoam table.
func _new_floors() -> void:
	var problems := []
	var zones := 0
	for room in NEW_MARKERS:
		var ps := load(SEAFOAM_DIR + room + ".tscn") as PackedScene
		if ps == null:
			problems.append(room + " does not load")
			continue
		var root: Node = ps.instantiate()
		var all := []
		_walk(root, all)
		var markers := []
		var doors := {}
		var has_zone := false
		for n in all:
			if n is Marker3D:
				markers.append(String(n.name))
			if "target_spawn" in n and "target_scene" in n and String(n.target_scene) == SEAFOAM_SET:
				doors["%s/%s" % [room, n.name]] = String(n.target_spawn)
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).ends_with("/trainer.gd"):
				problems.append(room + " has a trainer")
			if sc != null and String(sc.resource_path).ends_with("/spawn_zone.gd") and String(n.get("encounter_table")) == SEAFOAM_TABLE:
				has_zone = true
		for mk in NEW_MARKERS[room]:
			if not markers.has(mk):
				problems.append("%s misses marker %s" % [room, mk])
		for key in NEW_DOORS:
			if key.begins_with(room + "/") and doors.get(key, "") != NEW_DOORS[key]:
				problems.append("%s door lands on %s, expected %s" % [key, doors.get(key, "none"), NEW_DOORS[key]])
		if has_zone:
			zones += 1
		root.free()
	_ok(problems.is_empty(), "seafoam_new_floors_load", str(problems))
	var lake_root: Node = (load(SEAFOAM_DIR + "SeafoamLake.tscn") as PackedScene).instantiate()
	var lake_all := []
	_walk(lake_root, lake_all)
	for n in lake_all:
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).ends_with("/spawn_zone.gd") and String(n.get("encounter_table")).begins_with("res://data/encounters/seafoam"):
			zones += 1
			break
	lake_root.free()
	_ok(zones == 4, "seafoam_floors_have_wild_zones", "%d of 4 floors (B1F to B4F) have a SpawnZone on a Seafoam table" % zones)


const CELL := 0.5
const SOLID := 1
const WATER := 8


# Walks the room on a 0.5 m grid with the player's capsule: true when `to` can be reached from `from` (global points).
# `rect` is the room's local rectangle (x, z, w, h) around `origin`; `with_water` lets the walker cross water bodies.
func _reach(from: Vector3, to: Vector3, origin: Vector3, rect: Rect2, with_water: bool, step: float = CELL) -> bool:
	var space := get_viewport().world_3d.direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collide_with_areas = false
	q.collision_mask = SOLID if with_water else (SOLID | WATER)
	var w := int(ceil(rect.size.x / step))
	var h := int(ceil(rect.size.y / step))
	var x0 := origin.x + rect.position.x
	var z0 := origin.z + rect.position.y
	var cell_of := func(p: Vector3) -> Vector2i:
		return Vector2i(clampi(int((p.x - x0) / step), 0, w - 1), clampi(int((p.z - z0) / step), 0, h - 1))
	var free := func(c: Vector2i) -> bool:
		q.transform = Transform3D(Basis(), Vector3(x0 + (c.x + 0.5) * step, 1.3, z0 + (c.y + 0.5) * step))
		return space.intersect_shape(q, 1).is_empty()
	var raw_goal := Vector2i(int(floor((to.x - x0) / step)), int(floor((to.z - z0) / step)))
	if raw_goal.x < 0 or raw_goal.y < 0 or raw_goal.x >= w or raw_goal.y >= h:
		return false                                   # a goal outside the room is never reached
	var start: Vector2i = cell_of.call(from)
	var goal: Vector2i = raw_goal
	if not free.call(goal):
		return false                                   # the goal cell itself must be walkable
	var seen := {start: true}
	var queue := [start]
	var i := 0
	while i < queue.size():
		var c: Vector2i = queue[i]
		i += 1
		if c == goal:
			return true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or seen.has(n):
				continue
			seen[n] = true
			if free.call(n):
				queue.append(n)
	return false

const LAKE := "res://scenes/interiors/seafoam/SeafoamLake.tscn"
const LAKE_RECT := Rect2(-23.4, -15.3, 46.8, 30.6)


# The Lake is the B1F: the stair down sits on the south nook that only the water reaches, and Articuno is gone from it.
func _lake() -> void:
	await _load(LAKE, {"silph_finale_won": true})
	await _wait(60)
	var r: Node3D = _scene_root
	var every := []
	_walk(r, every)
	for n in every:                                    # a wild Pokémon standing on a marker made this case flaky
		var sc = n.get_script()
		if is_instance_valid(n) and sc != null and String(sc.resource_path).ends_with("/spawn_zone.gd"):
			n.free()
	await _wait(5)
	var down: Node3D = r.find_child("sf_b1f_down", true, false)
	var down_door: Node3D = r.find_child("SfStairDown", true, false)
	var east: Node3D = r.find_child("sf_east_stair", true, false)
	var west: Node3D = r.find_child("sf_west_stair", true, false)
	_ok(r.find_child("Static_sf_articuno", true, false) == null, "articuno_not_in_lake", "Articuno is still in the Lake room")
	var ok := down != null and down_door != null and east != null and west != null
	var walk_e := true
	var walk_w := true
	var swim_e := false
	var swim_w := false
	for attempt in 3:                                  # the first physics frames after a cold start can miss the water bodies: measure again
		if ok:
			walk_e = _reach(east.global_position, down.global_position, r.global_position, LAKE_RECT, false) or _reach(east.global_position, down_door.global_position, r.global_position, LAKE_RECT, false)
			walk_w = _reach(west.global_position, down.global_position, r.global_position, LAKE_RECT, false) or _reach(west.global_position, down_door.global_position, r.global_position, LAKE_RECT, false)
			swim_e = _reach(east.global_position, down.global_position, r.global_position, LAKE_RECT, true) and _reach(east.global_position, down_door.global_position, r.global_position, LAKE_RECT, true)
			swim_w = _reach(west.global_position, down.global_position, r.global_position, LAKE_RECT, true) and _reach(west.global_position, down_door.global_position, r.global_position, LAKE_RECT, true)
		if not ok or (not walk_e and not walk_w and swim_e and swim_w):
			break
		for i in 30:
			await get_tree().physics_frame
	_ok(ok and not walk_e and not walk_w and swim_e and swim_w, "b1f_south_stair_needs_water",
		"markers ok=%s; on foot from east=%s west=%s (must be false); through water east=%s west=%s (must be true)" % [ok, walk_e, walk_w, swim_e, swim_w])
	await _drop()


# Every stair lands on its exact marker, in the right floor and next to the stair that comes back; the manifest agrees with the
# scenes (spawns, links, rects); the old spawns and the Route 19 and Route 20 doors are unchanged.
func _stairs() -> void:
	var markers := {}                # marker name -> room
	var marker_pos := {}             # marker name -> local position
	var doors := []                  # [room, door name, target spawn, local position]
	var room_pos := {}               # room -> root position
	var room_size := {}
	var room_markers := {}           # room -> [marker names]
	for room in ["SeafoamEast", "SeafoamLake", "SeafoamWest", "SeafoamB2F", "SeafoamB3F", "SeafoamB4F"]:
		var root: Node3D = (load(SEAFOAM_DIR + room + ".tscn") as PackedScene).instantiate()
		var all := []
		_walk(root, all)
		room_pos[room] = root.position
		room_markers[room] = []
		for n in all:
			if n is Marker3D:
				markers[String(n.name)] = room
				marker_pos[String(n.name)] = n.position
				room_markers[room].append(String(n.name))
			if n.name == "Room" and "size" in n:
				room_size[room] = n.size
			if "target_spawn" in n and "target_scene" in n and String(n.target_scene) == SEAFOAM_SET:
				doors.append([room, String(n.name), String(n.target_spawn), n.position])
		root.free()
	var expected := {"SeafoamLake/SfStairDown": ["sf_b2f_up", "SeafoamB2F"], "SeafoamB2F/SfStairUp": ["sf_b1f_down", "SeafoamLake"], "SeafoamB2F/SfStairDown": ["sf_b3f_up", "SeafoamB3F"],
		"SeafoamB3F/SfStairUp": ["sf_b2f_down", "SeafoamB2F"], "SeafoamB3F/SfStairDown": ["sf_b4f_up", "SeafoamB4F"], "SeafoamB4F/SfStairUp": ["sf_b3f_down", "SeafoamB3F"]}
	var found := {}
	var wrong := []
	for d in doors:
		var key: String = "%s/%s" % [d[0], d[1]]
		found[key] = d
		if not expected.has(key):
			continue
		var want: Array = expected[key]
		if d[2] != want[0]:
			wrong.append("%s -> %s, expected %s" % [key, d[2], want[0]])
		elif markers.get(want[0], "") != want[1]:
			wrong.append("%s lands on %s which belongs to %s, expected %s" % [key, want[0], markers.get(want[0], "no floor"), want[1]])
		else:
			# the landing must be next to the stair that goes back to this floor
			var back_ok := false
			for e in doors:
				if e[0] == want[1] and markers.get(e[2], "") == d[0]:
					var dist: float = (marker_pos[want[0]] as Vector3).distance_to(e[3] as Vector3)
					if dist <= 3.2:
						back_ok = true
			if not back_ok:
				wrong.append("%s lands on %s, which is not within 3.2 m of the stair back" % [key, want[0]])
	var missing := []
	for key in expected:
		if not found.has(key):
			missing.append(key)
	# the manifest agrees with the scenes
	var m = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var manifest_wrong := []
	for r in m.get("rooms", []):
		var node: String = r.get("node", "")
		for sp in r.get("spawns", []):
			if markers.get(sp, "") != node:
				manifest_wrong.append("%s lists spawn %s that is not a marker of that room" % [node, sp])
		if ["SeafoamB2F", "SeafoamB3F", "SeafoamB4F"].has(node):
			for mk in room_markers[node]:
				if not (r.get("spawns", []) as Array).has(mk):
					manifest_wrong.append("%s marker %s is missing from the manifest spawns" % [node, mk])
		var rect: Array = r.get("rect", [0, 0, 0, 0])
		var pos: Vector3 = room_pos.get(node, Vector3.ZERO)
		var size: Vector2 = room_size.get(node, Vector2.ZERO)
		if not (is_equal_approx(float(rect[0]) + float(rect[2]) * 0.5, pos.x) and is_equal_approx(float(rect[2]), size.x) and is_equal_approx(float(rect[3]), size.y)):
			manifest_wrong.append("%s rect %s does not match the room (x %s, size %s)" % [node, rect, pos.x, size])
		var links := []
		for d in doors:
			if d[0] == node and markers.has(d[2]) and not links.has(markers[d[2]]):
				links.append(markers[d[2]])
		for nx in r.get("next", []):
			if ["SeafoamB2F", "SeafoamB3F", "SeafoamB4F", "SeafoamLake"].has(node) and not links.has(nx):
				manifest_wrong.append("%s next %s has no stair to it" % [node, nx])
	_ok(wrong.is_empty() and missing.is_empty() and manifest_wrong.is_empty(), "seafoam_stairs_connect", "missing=%s wrong=%s manifest=%s" % [missing, wrong, manifest_wrong])
	var old_ok: bool = markers.get("sf_east_in", "") == "SeafoamEast" and markers.get("sf_west_in", "") == "SeafoamWest" and markers.get("sf_east_stair", "") == "SeafoamLake" and markers.get("sf_west_stair", "") == "SeafoamLake" 		and markers.get("sf_east_up", "") == "SeafoamEast" and markers.get("sf_west_up", "") == "SeafoamWest"
	var r20 = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/route_20.json"))
	var targets := {}
	for dd in r20.get("doors", []):
		if String(dd.get("id", "")).begins_with("seafoam"):
			targets[String(dd["id"])] = String(dd.get("target_spawn", ""))
	_ok(old_ok and targets.get("seafoam_east", "") == "sf_east_in" and targets.get("seafoam_west", "") == "sf_west_in", "seafoam_old_spawns_kept", "old markers ok=%s route 20 door targets=%s" % [old_ok, targets])


const B4F := "res://scenes/interiors/seafoam/SeafoamB4F.tscn"


func _rect_of(n: Node3D, size_x: float, size_z: float) -> Rect2:
	var g: Vector3 = n.global_position
	return Rect2(g.x - size_x * 0.5, g.z - size_z * 0.5, size_x, size_z)


# The Articuno arena is big (22 x 20 m), lies on the platform, the platform lies inside the room and the stair, the Ultra Ball
# and the wild zone are outside the arena.
func _b4f() -> void:
	await _load(B4F, {"silph_finale_won": true})
	await _wait(30)
	var r: Node3D = _scene_root
	var art = r.find_child("Static_sf_articuno", true, false)
	var platform = r.find_child("Platform", true, false)
	var room = r.find_child("Room", true, false)
	var stair: Node3D = r.find_child("SfStairUp", true, false)
	var zone = r.find_child("WildZone", true, false)
	var ball = r.find_child("Item_UltraBall", true, false)
	var why := []
	if art == null or platform == null or room == null or stair == null or zone == null:
		why.append("a node is missing (articuno=%s platform=%s room=%s stair=%s zone=%s)" % [art != null, platform != null, room != null, stair != null, zone != null])
	else:
		var arena := Rect2(r.to_global(art.arena_center).x - art.arena_size.x * 0.5, r.to_global(art.arena_center).z - art.arena_size.y * 0.5, art.arena_size.x, art.arena_size.y)
		var plat := _rect_of(platform, platform.size.x, platform.size.z)
		var walls := _rect_of(room, room.size.x, room.size.y)
		if arena.size.x < 22.0 or arena.size.y < 20.0:
			why.append("arena %s is smaller than 22 x 20" % [arena.size])
		if not plat.encloses(arena):
			why.append("arena not inside the platform")
		if not walls.encloses(plat):
			why.append("platform not inside the room walls")
		if arena.has_point(Vector2(stair.global_position.x, stair.global_position.z)):
			why.append("the stair up is inside the arena")
		var zc: Vector3 = zone.global_position
		var reach: float = float(zone.roam_radius)
		if Rect2(zc.x - zone.size.x * 0.5 - reach, zc.z - zone.size.y * 0.5 - reach, zone.size.x + 2.0 * reach, zone.size.y + 2.0 * reach).intersects(arena):
			why.append("the wild zone reaches the arena")
		if ball == null:
			why.append("the Ultra Ball (uid sf_b4f_ultra_ball, node Item_UltraBall) is missing")
		elif arena.has_point(Vector2(ball.global_position.x, ball.global_position.z)):
			why.append("the Ultra Ball is inside the arena")
	var arena_rect := Rect2()
	if art != null:
		arena_rect = Rect2(r.to_global(art.arena_center).x - art.arena_size.x * 0.5, r.to_global(art.arena_center).z - art.arena_size.y * 0.5, art.arena_size.x, art.arena_size.y)
	await _drop()
	# floor checks without the boss (a creature has a body of its own)
	await _load(B4F, {})
	await _wait(30)
	r = _scene_root
	var arena := arena_rect
	if art != null:
		var space := get_viewport().world_3d.direct_space_state
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3
		cap.height = 1.4
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.collision_mask = SOLID | WATER
		var blocked := 0
		var yy := arena.position.y + 0.5
		while yy < arena.end.y:
			var xx := arena.position.x + 0.5
			while xx < arena.end.x:
				q.transform = Transform3D(Basis(), Vector3(xx, 1.3, yy))
				if not space.intersect_shape(q, 1).is_empty():
					blocked += 1
				xx += 1.0
			yy += 1.0
		if blocked > 0:
			why.append("%d one-metre samples of the arena are blocked or water" % blocked)
		var up_m: Node3D = r.find_child("sf_b4f_up", true, false)
		var centre := Vector3(arena.get_center().x, 0.0, arena.get_center().y)
		if up_m == null or not _reach(up_m.global_position, centre, r.global_position, Rect2(-19.0, -14.0, 38.0, 28.0), false):
			why.append("the arena centre is not reachable on foot from sf_b4f_up")
	_ok(why.is_empty(), "b4f_arena_large_and_inside", str(why))
	await _drop()


const B2F := "res://scenes/interiors/seafoam/SeafoamB2F.tscn"
# the probe grid is aligned so that a cell centre falls in the middle of the 0.9 m gate (z 0.45)
const B2F_RECT := Rect2(-18.0, -12.3, 36.0, 24.6)
const B2F_STEP := 0.3                              # 0.9 m cells: a 0.3 m probe grid centres a probe on every cell and every gate


func _puzzles(root: Node) -> Array:
	var out := []
	var all := []
	_walk(root, all)
	for n in all:
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).ends_with("/strength_puzzle.gd"):
			out.append(n)
	return out


func _tile_of_local(p: Node3D, local: Vector3, puzzle: Node) -> Vector2i:
	return Vector2i(floori((local.x - puzzle.origin.x) / puzzle.tile), floori((local.z - puzzle.origin.y) / puzzle.tile))


const CURRENT_SCRIPT := "res://scripts/interiors/sea_current.gd"
const CURRENT_FLAGS := ["sf_current_1", "sf_current_2"]


func _make_current(flags: Dictionary) -> Node3D:
	Game.flags.clear()
	for k in flags:
		Game.flags[k] = flags[k]
	_scene_root = Node3D.new()
	add_child(_scene_root)
	var c := Node3D.new()
	c.set_script(load(CURRENT_SCRIPT))
	c.flags = PackedStringArray(CURRENT_FLAGS)
	c.size = Vector2(7, 14)
	_scene_root.add_child(c)
	await _wait(4)
	c.refresh()
	return c


# The sea current: active until both flags are set; then the water stops, the river blockers leave a 3 m gap and a bridge shows.
func _current() -> void:
	var c := await _make_current({})
	var none_active: bool = c.active and c.blocker_mode == "full" and c.water_flow > 0.0
	Game.flags["sf_current_1"] = true
	c.refresh()
	var one_active: bool = c.active and c.blocker_mode == "full" and c.water_flow > 0.0
	Game.flags["sf_current_2"] = true
	c.refresh()
	var both_calm: bool = (not c.active) and c.blocker_mode == "gap" and is_zero_approx(c.water_flow)
	Game.flags.erase("sf_current_2")
	c.refresh()
	var back_on: bool = c.active and c.blocker_mode == "full"
	_ok(none_active and one_active and both_calm and back_on, "current_follows_flags", "none active=%s one flag active=%s both calm=%s clearing one turns it back on=%s" % [none_active, one_active, both_calm, back_on])
	await _drop()
	# blockers and bridge, read from the real collision shapes
	c = await _make_current({})
	var full_ok: bool = c.blocked_length() >= 13.9 and not c.bridge_visible()
	await _drop()
	c = await _make_current({"sf_current_1": true, "sf_current_2": true})
	var gap_ok: bool = absf(c.gap_length() - 3.0) < 0.01 and c.bridge_visible() and c.blocked_length() <= 11.1 and c.blocked_length() >= 10.9
	_ok(full_ok and gap_ok, "current_blocker_and_bridge", "active: blocked %.1f m, bridge %s; calm: gap %.2f m, bridge %s, blocked %.1f m" % [c.blocked_length(), c.bridge_visible(), c.gap_length(), c.bridge_visible(), c.blocked_length()])
	await _drop()
	# the warning
	c = await _make_current({})
	# the real warning area: a body of the player group walks into it
	c = await _make_current({})
	var stub := CharacterBody3D.new()
	stub.add_to_group("player")
	stub.collision_layer = 1
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.4
	shape.shape = cap
	stub.add_child(shape)
	_scene_root.add_child(stub)
	stub.global_position = c.global_position + Vector3(-9.0, 1.0, 0.0)
	await _wait(5)
	stub.global_position = c.global_position + Vector3(-4.4, 1.0, 0.0)
	await _wait(10)
	var entered: int = c.warn_count
	stub.global_position = c.global_position + Vector3(-9.0, 1.0, 0.0)
	await _wait(5)
	stub.global_position = c.global_position + Vector3(-4.4, 1.0, 0.0)
	await _wait(10)
	var reentered: int = c.warn_count
	_ok(entered == 1 and reentered == 1, "current_warning_area_triggers", "warnings after walking into the edge=%d, after walking in again at once=%d (both must be 1)" % [entered, reentered])
	await _drop()
	c = await _make_current({})
	var first_w: bool = c.try_warn()
	var again_w: bool = c.try_warn()
	c._last_warn_ms -= 10000
	var later_w: bool = c.try_warn()
	Game.flags["sf_current_1"] = true
	Game.flags["sf_current_2"] = true
	c.refresh()
	c._last_warn_ms -= 10000
	var calm_w: bool = c.try_warn()
	_ok(first_w and not again_w and later_w and not calm_w, "current_warns_once_in_a_while", "first=%s repeat at once=%s after the cooldown=%s while calm=%s" % [first_w, again_w, later_w, calm_w])
	await _drop()


const B3F := "res://scenes/interiors/seafoam/SeafoamB3F.tscn"
const B3F_RECT := Rect2(-11.0, -7.0, 22.0, 14.0)


# The B3F river: from the stair up the stair down is out of reach until both flags are set, then the ice bridge opens the way.
func _b3f() -> void:
	var results := {}
	var flows := {}
	for key in ["none", "one", "both"]:
		var flags := {}
		if key == "one":
			flags = {"sf_current_1": true}
		elif key == "both":
			flags = {"sf_current_1": true, "sf_current_2": true}
		await _load(B3F, flags)
		await _wait(40)
		var r: Node3D = _scene_root
		var up_m: Node3D = r.find_child("sf_b3f_up", true, false)
		var down_m: Node3D = r.find_child("sf_b3f_down", true, false)
		var cur = r.find_child("SeaCurrent", true, false)
		results[key] = up_m != null and down_m != null and _reach(up_m.global_position, down_m.global_position, r.global_position, B3F_RECT, false)
		flows[key] = cur.water_flow if cur != null else -1.0
		await _drop()
	_ok(not results["none"] and not results["one"] and results["both"], "b3f_river_blocked_then_bridge", "reach with no flag=%s, one flag=%s (both must be false), both flags=%s (must be true)" % [results["none"], results["one"], results["both"]])
	_ok(flows["none"] > 0.0 and flows["one"] > 0.0 and is_zero_approx(flows["both"]), "b3f_current_water_follows_flags", "water flow with no flag=%s, one flag=%s, both flags=%s" % [flows["none"], flows["one"], flows["both"]])


func _item_of(root: Node, uid: String) -> Node:
	var all := []
	_walk(root, all)
	for n in all:
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).ends_with("/item_pickup.gd") and String(n.get("uid")) == uid:
			return n
	return null


# The Ultra Ball is hidden on the B4F shore, the Water Stone stays in the Lake room, and the lake water of the B4F follows the flags.
func _items_and_b4f_water() -> void:
	var flows := {}
	var balls := []
	for key in ["none", "one", "both"]:
		await _load(B4F, {} if key == "none" else ({"sf_current_1": true} if key == "one" else {"sf_current_1": true, "sf_current_2": true}))
		await _wait(30)
		var currents := []
		var all := []
		_walk(_scene_root, all)
		for n in all:
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).ends_with("/sea_current.gd"):
				currents.append(n)
		var moving := 0
		for c in currents:
			if c.water_flow > 0.0:
				moving += 1
		flows[key] = [currents.size(), moving]
		if key == "none":
			balls.append(_item_of(_scene_root, "sf_b4f_ultra_ball"))
			var ball = balls[0]
			var uniq: bool = ball != null and ball.item_id == "ultra_ball" and ball.hidden
			var count := 0
			for n in all:
				var sc2 = n.get_script()
				if sc2 != null and String(sc2.resource_path).ends_with("/item_pickup.gd"):
					count += 1
			_ok(uniq and count == 1, "b4f_hidden_ultra_ball", "ball=%s hidden item_id ok=%s item nodes on the B4F=%d" % [ball != null, uniq, count])
		await _drop()
	_ok(flows["none"][0] >= 5 and flows["none"][1] == flows["none"][0] and flows["one"][1] == flows["one"][0] and flows["both"][1] == 0, "b4f_current_water_follows_flags",
		"currents and moving ones with no flag=%s, one flag=%s, both flags=%s" % [flows["none"], flows["one"], flows["both"]])
	await _load(LAKE, {})
	await _wait(20)
	var stone = _item_of(_scene_root, "sf_water_stone")
	_ok(stone != null and stone.item_id == "water_stone", "lake_has_water_stone", "the Water Stone is not in the Lake room")
	var west_m: Node3D = _scene_root.find_child("sf_west_stair", true, false)
	_ok(stone != null and west_m != null and _reach(west_m.global_position, stone.global_position, _scene_root.global_position, LAKE_RECT, false), "lake_water_stone_reachable_on_foot", "the Water Stone cannot be reached on foot from the west stair landing")
	await _drop()


# The puzzle flags survive a save and load, and the stair up of the B4F touches no flag.
func _flags_and_stairs() -> void:
	Game.flags.clear()
	Game.flags["sf_b2f_switch_1"] = true
	Game.flags["sf_current_1"] = true
	var text := JSON.stringify(Game.state.to_dict())
	Game.flags.clear()
	Game.state.from_dict(JSON.parse_string(text))
	_ok(Game.flags.get("sf_b2f_switch_1", false) == true and Game.flags.get("sf_current_1", false) == true and not Game.flags.get("sf_current_2", false), "puzzle_flags_survive_save", "flags after a save round trip: %s" % [Game.flags])
	await _load(B4F, {"sf_current_1": true})
	await _wait(30)
	var stair = _scene_root.find_child("SfStairUp", true, false)
	var before := Game.flags.duplicate()
	await _wait(40)
	var untouched: bool = Game.flags == before
	var plain: bool = stair != null and String(stair.pass_flag) == "" and String(stair.requires_flag) == "" and String(stair.requires_item) == ""
	_ok(untouched and plain, "stair_up_keeps_flags", "the stair up has pass/requires settings or flags changed while on the B4F (plain=%s untouched=%s)" % [plain, untouched])
	await _drop()


# B2F looks: the floor is one continuous material (the dark floor band that outlined the room is gone).
func _b2f_visuals() -> void:
	await _load(B2F, {})
	var room = _scene_root.find_child("Room", true, false)
	_ok(room != null and room.floor_band_texture == null, "b2f_floor_has_no_band", "the Room still draws the dark floor band texture (cave_band_*)")
	await _drop()


# ProtonScatter is installed with its license, enabled in the project, and its scripts load.
func _scatter_installed() -> void:
	var dir := "res://addons/proton_scatter/"
	var cfg_ok := FileAccess.file_exists(dir + "plugin.cfg")
	var license_ok := FileAccess.file_exists(dir + "LICENSE") and FileAccess.get_file_as_string(dir + "LICENSE").findn("Permission is hereby granted") >= 0
	var enabled := String(FileAccess.get_file_as_string("res://project.godot")).find("res://addons/proton_scatter/plugin.cfg") >= 0
	var loads := ResourceLoader.exists(dir + "src/scatter.gd") and load(dir + "src/scatter.gd") != null and load(dir + "src/scatter_item.gd") != null and load(dir + "src/scatter_shape.gd") != null
	_ok(cfg_ok and license_ok and enabled and loads, "proton_scatter_installed", "plugin.cfg=%s license=%s enabled in project.godot=%s scripts load=%s" % [cfg_ok, license_ok, enabled, loads])


const B2F_TILE := 0.9
const B2F_COLS := 36
const B2F_ROWS := 24


func _is_kit_wall(model: String) -> bool:
	return model.begins_with("hgss/seafoam/wall_env") or model.begins_with("hgss/seafoam/wall_tier") or model == "hgss/seafoam/rock_fill"


# The wall ring: two cells thick, on every cell just outside the room rectangle, one kit piece per cell, none inside.
func _b2f_ring() -> void:
	await _load(B2F, {})
	var ring = _scene_root.find_child("WallRing", true, false)
	var why := []
	if ring == null:
		why.append("no WallRing node")
	else:
		var seen := {}
		for n in ring.get_children():
			var model := String(n.get("model")) if "model" in n else ""
			var p: Vector3 = n.position
			var c := int(floor((p.x + B2F_COLS * B2F_TILE * 0.5) / B2F_TILE))
			var r := int(floor((p.z + B2F_ROWS * B2F_TILE * 0.5) / B2F_TILE))
			if not _is_kit_wall(model):
				why.append("%s is not a kit wall piece (%s)" % [n.name, model])
			if c >= 0 and c < B2F_COLS and r >= 0 and r < B2F_ROWS:
				why.append("%s lies inside the room rectangle" % n.name)
			var key := Vector2i(c, r)
			if seen.has(key):
				why.append("two pieces on cell %s" % [key])
			seen[key] = true
		var missing := 0
		for c in range(-2, B2F_COLS + 2):
			for r in range(-2, B2F_ROWS + 2):
				if c >= 0 and c < B2F_COLS and r >= 0 and r < B2F_ROWS:
					continue
				if not seen.has(Vector2i(c, r)):
					missing += 1
		if missing > 0:
			why.append("%d ring cells have no piece" % missing)
	_ok(why.is_empty(), "b2f_size_and_ring", str(why.slice(0, 6)))
	# the ring is scenery: the invisible blocks at the old edge keep the player on the original floor
	var up_m: Node3D = _scene_root.find_child("sf_b2f_up", true, false)
	var edge_ok := up_m != null
	if edge_ok:
		for off in [Vector3(-16.2 - 0.45, 0, 0.45), Vector3(16.2 + 0.45, 0, 0.45), Vector3(0.45, 0, -10.8 - 0.45), Vector3(0.45, 0, 10.8 + 0.45)]:
			if _reach(up_m.global_position, _scene_root.global_position + off, _scene_root.global_position, B2F_RECT, false, B2F_STEP):
				edge_ok = false
	_ok(edge_ok, "b2f_ring_not_walkable", "a ring cell next to the old room edge can be reached on foot")
	await _drop()


func _b2f_cell_centre(c: int, r: int) -> Vector3:
	return Vector3(-B2F_COLS * B2F_TILE * 0.5 + (c + 0.5) * B2F_TILE, 0.0, -B2F_ROWS * B2F_TILE * 0.5 + (r + 0.5) * B2F_TILE)


# No visible flat prop box is left in the room.
func _b2f_kit_walls() -> void:
	await _load(B2F, {})
	var boxes := []
	var all := []
	_walk(_scene_root, all)
	for n in all:
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).ends_with("/prop.gd") and int(n.get("shape")) == 0 and n.is_visible_in_tree():
			boxes.append(String(n.name))
	_ok(boxes.is_empty(), "b2f_no_flat_boxes", "visible flat boxes: %s" % [boxes.slice(0, 6)])
	await _drop()


# The manifest rectangle of the B2F is the room (36 x 24 cells plus the ring side) and overlaps no other Seafoam room; the stairs
# sit on the sides: up stair west of the room centre, down stair east of it.
func _b2f_manifest_and_stairs() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var rects := {}
	for room in data.get("rooms", []):
		var rc: Array = room.get("rect", [])
		rects[String(room.get("node", ""))] = Rect2(rc[0], rc[1], rc[2], rc[3])
	var me: Rect2 = rects.get("SeafoamB2F", Rect2())
	var want := Rect2(168.0 - B2F_COLS * B2F_TILE * 0.5 - 1.8, -B2F_ROWS * B2F_TILE * 0.5 - 1.8, B2F_COLS * B2F_TILE + 3.6, B2F_ROWS * B2F_TILE + 3.6)
	var overlap := []
	for k in rects:
		if k != "SeafoamB2F" and me.intersects(rects[k]):
			overlap.append(k)
	_ok(me.position.is_equal_approx(want.position) and me.size.is_equal_approx(want.size) and overlap.is_empty(), "b2f_manifest_rect_no_overlap", "rect %s, want %s, overlaps %s" % [me, want, overlap])
	await _load(B2F, {})
	var up_m: Node3D = _scene_root.find_child("sf_b2f_up", true, false)
	var down_m: Node3D = _scene_root.find_child("sf_b2f_down", true, false)
	var up_d: Node3D = _scene_root.find_child("SfStairUp", true, false)
	var down_d: Node3D = _scene_root.find_child("SfStairDown", true, false)
	var ok: bool = up_m != null and down_m != null and up_d != null and down_d != null and up_d.position.x < -10.0 and down_d.position.x > 10.0 and up_m.position.x < -10.0 and down_m.position.x > 10.0
	_ok(ok, "b2f_stairs_sides", "the up stair must be west and the down stair east of the room centre (door x %s / %s)" % [up_d.position.x if up_d != null else "?", down_d.position.x if down_d != null else "?"])
	await _drop()


const DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


# Cells the player can walk to from `start` with the boulders in `bs` (a dictionary cell -> true) and the gate open or closed.
func _flood(pz: Node, start: Vector2i, bs: Dictionary, hole: Vector2i, gate: Vector2i, open_gate: bool) -> Dictionary:
	var seen := {start: true}
	var queue := [start]
	var i := 0
	while i < queue.size():
		var p: Vector2i = queue[i]
		i += 1
		for d in DIRS4:
			var n: Vector2i = p + d
			if seen.has(n) or bs.has(n) or n == hole:
				continue
			if n == gate:
				if not open_gate:
					continue
			elif pz.level(n) != "3":
				continue
			seen[n] = true
			queue.append(n)
	return seen


func _state_key(bs: Dictionary, reg: Dictionary, sw: bool, hh: bool) -> String:
	var cells := []
	for c in bs:
		cells.append(c.x * 100 + c.y)
	cells.sort()
	var low := 1000000
	for c in reg:
		low = mini(low, c.x * 100 + c.y)
	return "%s|%d|%d%d" % [cells, low, int(sw), int(hh)]


# Breadth-first push search over one chamber node, the player starting at `entry` with the gate closed. The goal is the switch
# held down by a boulder, another boulder dropped in the hole and the gate reachable on foot afterwards. Returns {pushes, dirs} or {} when unsolvable.
func _solve(pz: Node, entry: Vector2i, limit: int = 250000) -> Dictionary:
	var gate := Vector2i(pz.barriers[0])
	var sw := Vector2i(pz.switches[0])
	var hole := Vector2i(pz.hole)
	var bs0 := {}
	for b in pz.boulders:
		bs0[Vector2i(b)] = true
	var reg0 := _flood(pz, entry, bs0, hole, gate, false)
	var seen := {_state_key(bs0, reg0, false, false): true}
	var queue := [[bs0, reg0, false, false, 0, 0]]
	var i := 0
	while i < queue.size() and seen.size() < limit:
		var st: Array = queue[i]
		i += 1
		var bs: Dictionary = st[0]
		var reg: Dictionary = st[1]
		if st[2] and st[3] and bs.has(sw) and reg.has(gate):          # the switch is still held by a boulder, so two boulders are needed
			var n := 0
			for k in 4:
				if (int(st[5]) >> k) & 1 == 1:
					n += 1
			return {"pushes": int(st[4]), "dirs": n}
		for b in bs.keys():
			for k in 4:
				var d: Vector2i = DIRS4[k]
				if not reg.has(b - d):
					continue
				var to: Vector2i = b + d
				var nb := bs.duplicate()
				nb.erase(b)
				var nsw: bool = st[2]
				var nhh: bool = st[3]
				if to == hole:
					nhh = true
				else:
					if pz.level(to) != "3" or bs.has(to):
						continue
					nb[to] = true
					if to == sw:
						nsw = true
				var nreg := _flood(pz, b, nb, hole, gate, nsw)
				var key := _state_key(nb, nreg, nsw, nhh)
				if seen.has(key):
					continue
				seen[key] = true
				queue.append([nb, nreg, nsw, nhh, int(st[4]) + 1, int(st[5]) | (1 << k)])
	return {}


func _chamber_nodes(root: Node) -> Array:
	var out := _puzzles(root)
	out.sort_custom(func(a, b): return String(a.name) < String(b.name))
	return out


var solved_pushes := []                              # pushes of each chamber, in order, kept for the whole-room cases
var solved_dirs := []


# Chambers: each one is solvable by a push search, and its gate keeps the next chamber shut until its switch flag is set.
# B2F for the reach cases: a wild Pokémon wandering onto a chokepoint would make them flaky, so the wild zone is left out.
func _load_b2f(flags: Dictionary) -> void:
	await _load(B2F, flags)
	var wz = _scene_root.find_child("WildZone", true, false)
	if wz != null:
		wz.free()
	for n in get_tree().get_nodes_in_group("wild_mon"):
		n.free()
	await _wait(40)                                    # gates opened by a flag finish moving, boulders settle
	for i in 30:
		await get_tree().physics_frame


func _b2f_chambers() -> void:
	await _load_b2f({})
	var up_m: Node3D = _scene_root.find_child("sf_b2f_up", true, false)
	var chambers := _chamber_nodes(_scene_root)
	solved_pushes.clear()
	solved_dirs.clear()
	for i in chambers.size():
		var pz = chambers[i]
		var entry: Vector2i = pz.tile_of(up_m.global_position) if i == 0 else Vector2i(chambers[i - 1].barriers[0]) + Vector2i(1, 0)
		var res := _solve(pz, entry)
		solved_pushes.append(int(res.get("pushes", 0)))
		solved_dirs.append(int(res.get("dirs", 0)))
		_ok(not res.is_empty() and (i > 0 or int(res["dirs"]) >= 2), "b2f_chamber_%d_solvable" % (i + 1), "no solution by push search (or chamber 1 needs fewer than two push directions): %s" % [res])
	var info := []                                     # per chamber: switch flag, the record of its first boulder on the switch, hole flag
	for pz in chambers:
		var f := String(pz.switch_flags[0])
		info.append([f, "%s_b%d_%d" % [f, int(pz.boulders[0].x), int(pz.boulders[0].y)], String(pz.hole_flag)])
	var count := chambers.size()
	await _drop()
	# gates: closed until the switch flag, open after it
	for i in count:
		var flags := {}
		for j in i:
			flags[info[j][0]] = true
			flags[info[j][1]] = true
			flags[info[j][2]] = true
		await _load_b2f(flags)
		var r: Node3D = _scene_root
		var cs := _chamber_nodes(r)
		var pz = cs[i]
		var um: Node3D = r.find_child("sf_b2f_up", true, false)
		var beyond: Vector3 = pz.to_global(pz.tile_pos(Vector2i(pz.barriers[0]) + Vector2i(1, 0)))
		var closed_reach := _reach(um.global_position, beyond, r.global_position, B2F_RECT, false, B2F_STEP)
		await _drop()
		flags[info[i][0]] = true
		flags[info[i][1]] = true
		flags[info[i][2]] = true
		await _load_b2f(flags)
		r = _scene_root
		cs = _chamber_nodes(r)
		pz = cs[i]
		um = r.find_child("sf_b2f_up", true, false)
		beyond = pz.to_global(pz.tile_pos(Vector2i(pz.barriers[0]) + Vector2i(1, 0)))
		var open_reach := _reach(um.global_position, beyond, r.global_position, B2F_RECT, false, B2F_STEP)
		_ok(not closed_reach and open_reach, "b2f_gate_%d_blocks_until_switch" % (i + 1), "beyond gate %d: reach while closed=%s (must be false), with its switch flag set=%s (must be true)" % [i + 1, closed_reach, open_reach])
		await _drop()


# The whole puzzle: three gates with their own switch flags, enough pushes, the stair down closed until all gates are open, and the
# boulders back on their start tiles when the room is entered again (opened gates stay open).
func _b2f_whole_puzzle() -> void:
	await _load_b2f({})
	var chambers := _chamber_nodes(_scene_root)
	var flags_seen := {}
	var gates_ok: bool = chambers.size() == 3
	var info := []
	for pz in chambers:
		gates_ok = gates_ok and pz.barriers.size() == 1 and pz.switches.size() == 1
		flags_seen[String(pz.switch_flags[0])] = true
		var f := String(pz.switch_flags[0])
		info.append([f, "%s_b%d_%d" % [f, int(pz.boulders[0].x), int(pz.boulders[0].y)], String(pz.hole_flag)])
	_ok(gates_ok and flags_seen.size() == 3, "b2f_three_gates", "chambers=%d, distinct switch flags=%d" % [chambers.size(), flags_seen.size()])
	var total := 0
	var two_dirs := false
	for k in solved_pushes.size():
		total += int(solved_pushes[k])
		two_dirs = two_dirs or int(solved_dirs[k]) >= 2
	_ok(total >= 8 and two_dirs and solved_pushes.size() == 3, "b2f_push_count", "minimum pushes per chamber %s (total %d, needs 8), directions %s" % [solved_pushes, total, solved_dirs])
	var up_m: Node3D = _scene_root.find_child("sf_b2f_up", true, false)
	var down_m: Node3D = _scene_root.find_child("sf_b2f_down", true, false)
	var closed := _reach(up_m.global_position, down_m.global_position, _scene_root.global_position, B2F_RECT, false, B2F_STEP)
	await _drop()
	var all_open := {}
	for row in info:
		for f in row:
			all_open[f] = true
	await _load_b2f(all_open)
	up_m = _scene_root.find_child("sf_b2f_up", true, false)
	down_m = _scene_root.find_child("sf_b2f_down", true, false)
	var opened := _reach(up_m.global_position, down_m.global_position, _scene_root.global_position, B2F_RECT, false, B2F_STEP)
	_ok(not closed and opened, "b2f_down_stair_closed_until_all", "stair down reachable with every gate closed=%s (must be false), with all three switch flags=%s (must be true)" % [closed, opened])
	# one gate missing still closes the way
	var two_open := all_open.duplicate()
	for f in info[2]:
		two_open.erase(f)
	await _drop()
	await _load_b2f(two_open)
	up_m = _scene_root.find_child("sf_b2f_up", true, false)
	down_m = _scene_root.find_child("sf_b2f_down", true, false)
	var still_closed := not _reach(up_m.global_position, down_m.global_position, _scene_root.global_position, B2F_RECT, false, B2F_STEP)
	_ok(still_closed, "b2f_last_gate_still_closes_the_way", "the stair down is reachable with the first two gates open and the third closed")
	await _drop()
	# re-entry: push a boulder into a dead end, leave, enter again: it is back; a stuck boulder never blocks the stair up
	await _load_b2f({})
	var pz1 = _chamber_nodes(_scene_root)[0]
	var start1 := Vector2i(pz1.boulders[0])
	var cur := start1
	for i in 6:
		await pz1.push(cur, Vector2i(0, -1))
		cur += Vector2i(0, -1)
	await _wait(10)
	var moved: bool = pz1.has_boulder(cur) and not pz1.has_boulder(start1)
	up_m = _scene_root.find_child("sf_b2f_up", true, false)
	var door_up: Node3D = _scene_root.find_child("SfStairUp", true, false)
	var trapped_at: Vector3 = pz1.to_global(pz1.tile_pos(cur + Vector2i(0, 1)))      # where the player stands after the last push
	var stair_ok := _reach(trapped_at, door_up.global_position + Vector3(0.9, 0, 0), _scene_root.global_position, B2F_RECT, false, B2F_STEP)
	await _drop()
	await _load_b2f({})
	pz1 = _chamber_nodes(_scene_root)[0]
	var back: bool = pz1.has_boulder(start1) and not pz1.has_boulder(cur)
	var open_stays := {}
	for f in info[0]:
		open_stays[f] = true
	await _drop()
	await _load_b2f(open_stays)
	var gate_open: bool = _chamber_nodes(_scene_root)[0]._barrier[0].open
	_ok(moved and stair_ok and back and gate_open, "b2f_reentry_resets_boulders", "boulder moved=%s, stair up reachable with it stuck=%s, back on its start tile after re-entry=%s, gate stays open with its flag=%s" % [moved, stair_ok, back, gate_open])
	await _drop()


# Wall variety: at least four distinct kit models across the ring and the inner walls, and no straight run of more than three
# identical neighbouring pieces (rows of the ring along x, columns of the ring and of the inner walls along z).
func _b2f_wall_variety() -> void:
	await _load(B2F, {})
	var models := {}
	var lines := {}                                    # line id -> {position along the line: model}
	for group_name in ["WallRing", "IceWall"]:
		var group = _scene_root.find_child(group_name, true, false)
		if group == null:
			continue
		for n in group.get_children():
			var model := String(n.get("model"))
			models[model] = true
			var c := int(floor((n.position.x + B2F_COLS * B2F_TILE * 0.5) / B2F_TILE))
			var r := int(floor((n.position.z + B2F_ROWS * B2F_TILE * 0.5) / B2F_TILE))
			var horizontal: bool = group_name == "WallRing" and (r < 0 or r >= B2F_ROWS)
			var vertical_line := "%s v%d" % [group_name, c]
			var horizontal_line := "%s h%d" % [group_name, r]
			if group_name == "IceWall":                  # inner walls run both ways: count along rows and along columns
				for pair in [[vertical_line, r], [horizontal_line, c]]:
					if not lines.has(pair[0]):
						lines[pair[0]] = {}
					lines[pair[0]][pair[1]] = model
				continue
			var line := horizontal_line if horizontal else vertical_line
			if not lines.has(line):
				lines[line] = {}
			lines[line][c if horizontal else r] = model
	var worst := 0
	var worst_line := ""
	for line in lines:
		var keys: Array = lines[line].keys()
		keys.sort()
		var run := 0
		var prev := ""
		var last := -100
		for k in keys:
			var m: String = lines[line][k]
			run = run + 1 if (m == prev and k == last + 1) else 1
			prev = m
			last = k
			if run > worst:
				worst = run
				worst_line = line
	_ok(models.size() >= 4 and worst <= 3, "b2f_wall_variety", "%d distinct models (needs 4); longest run of identical pieces is %d on %s (max 3)" % [models.size(), worst, worst_line])
	await _drop()


func _model_min_y(path: String) -> float:
	var m: Node = (load(path) as PackedScene).instantiate()
	var low := 0.0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = mi.transform
		var q = mi.get_parent()
		while q != m and q is Node3D:
			xf = q.transform * xf
			q = q.get_parent()
		low = minf(low, (xf * mi.get_aabb()).position.y)
	m.free()
	return low


# Scattered decoration: at least 12 instances, none on a puzzle cell, and the room works without the Decor node.
func _b2f_decor() -> void:
	await _load(B2F, {})
	var decor = _scene_root.find_child("Decor", true, false)
	for i in 200:                                      # ProtonScatter builds after the first frames
		if decor != null and decor.transform_count() > 0:
			break
		await get_tree().process_frame
	var n: int = decor.transform_count() if decor != null else 0
	_ok(n >= 12, "b2f_scatter_count", "only %d instances scattered" % n)
	# no instance on a puzzle cell: the cell must not be walkable puzzle floor of any chamber, nor hold a boulder start, switch, gate or hole,
	# and the stair landings stay clear (the cells are read from the chamber nodes themselves)
	var bad := []
	if n > 0:
		var chambers := _chamber_nodes(_scene_root)
		var up_m: Node3D = _scene_root.find_child("sf_b2f_up", true, false)
		var down_m: Node3D = _scene_root.find_child("sf_b2f_down", true, false)
		for t in decor.scatter.transforms.list:
			var p: Vector3 = decor.scatter.global_transform * t.origin
			var cell: Vector2i = chambers[0].tile_of(p)
			var special := false
			for pz in chambers:
				var lv: String = pz.level(cell)
				if lv == "3":                              # walkable floor is allowed only on a dead corner (blocked side on both axes)
					var vert: bool = pz.level(cell + Vector2i(0, -1)) != "3" or pz.level(cell + Vector2i(0, 1)) != "3"
					var horiz: bool = pz.level(cell + Vector2i(-1, 0)) != "3" or pz.level(cell + Vector2i(1, 0)) != "3"
					special = special or not (vert and horiz)
				elif lv != "#":
					special = true
				var keys := [Vector2i(pz.switches[0]), Vector2i(pz.barriers[0]), Vector2i(pz.hole)]
				for bt in pz.boulders:
					keys.append(Vector2i(bt))
				for k in keys:                              # never within one cell of a boulder start, switch, gate or hole
					special = special or maxi(absi(k.x - cell.x), absi(k.y - cell.y)) <= 1
			for m in [up_m, down_m]:
				if m != null and Vector2(p.x, p.z).distance_to(Vector2(m.global_position.x, m.global_position.z)) < 2.0:
					special = true
			if special:
				bad.append(cell)
	# grounded: the lowest vertex of each instance (both source models have their base at y=0) sits on the floor
	var floating := []
	if n > 0:
		var base_y := 0.0                              # lowest point of the source models above their own origin, measured from the .glb files
		for path in ["res://assets/models/cave_kit/cave-crystals.glb", "res://assets/models/cave_kit/cave-rocks.glb"]:
			base_y = minf(base_y, _model_min_y(path))
		for tr in decor.scatter.transforms.list:
			var xf: Transform3D = decor.scatter.global_transform * tr
			var low: float = xf.origin.y + base_y * xf.basis.get_scale().y - _scene_root.global_position.y
			if absf(low) > 0.05:
				floating.append(snappedf(low, 0.01))
	_ok(n > 0 and floating.is_empty(), "b2f_decor_grounded", "instances off the floor by (m): %s" % [floating.slice(0, 8)])
	_ok(n >= 80 and bad.is_empty(), "b2f_decor_80_outside_puzzle", "%d instances (needs 80); on puzzle cells: %s" % [n, bad.slice(0, 6)])
	var bare = load("res://scripts/interiors/b2f_decor.gd").new()
	bare.addon_path = "res://addons/proton_scatter/missing.gd"
	_scene_root.add_child(bare)
	await _wait(10)
	_ok(bare.scatter == null and bare.transform_count() == 0, "b2f_decor_skips_without_addon", "Decor built a scatter although the add-on path is missing")
	bare.queue_free()
	if decor != null:
		decor.queue_free()
	await _wait(3)
	var up2: Node3D = _scene_root.find_child("sf_b2f_up", true, false)
	var pz1 = _chamber_nodes(_scene_root)[0]
	var still: bool = up2 != null and _scene_root.find_child("SfStairDown", true, false) != null and pz1 != null
	var before_gate: Vector3 = pz1.to_global(pz1.tile_pos(Vector2i(pz1.barriers[0]) - Vector2i(1, 0)))
	var reach_ok: bool = still and _reach(up2.global_position, before_gate, _scene_root.global_position, B2F_RECT, false, B2F_STEP)
	_ok(still and reach_ok, "b2f_works_without_decor", "stairs or chamber 1 missing, or the tile before gate 1 is unreachable without Decor")
	await _drop()


# Atmosphere under Decor, and its frame cost against the same room with Decor removed (headless, 120 process frames).
func _b2f_atmosphere() -> void:
	await _load(B2F, {})
	var decor = _scene_root.find_child("Decor", true, false)
	var mist := 0
	var blue := 0
	var glow := 0
	var drips := 0
	if decor != null:
		for n in decor.get_children():
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("floor_mist.gd"):
				mist += 1
			elif n is OmniLight3D and n.light_color.b > n.light_color.r + 0.2:
				blue += 1
			elif n is CPUParticles3D:
				drips += 1
			elif n is MeshInstance3D and n.material_override is StandardMaterial3D and n.material_override.emission_enabled:
				glow += 1
	_ok(mist == 1 and blue >= 2 and glow >= 3 and drips >= 4, "b2f_atmosphere_nodes", "mist=%d blue lights=%d glowing crystals=%d drips=%d" % [mist, blue, glow, drips])
	await _wait(10)
	var lights := 0
	var blue_lights := 0
	var all := []
	_walk(decor, all)
	for n in all:
		if n is Light3D:
			lights += 1
			if n.light_color.b > n.light_color.r + 0.2:
				blue_lights += 1
	var shadows := 0
	for n in all:
		if n is Light3D and n.shadow_enabled:
			shadows += 1
	var with_decor := Time.get_ticks_usec()
	await _wait(120)
	with_decor = Time.get_ticks_usec() - with_decor
	var nodes: int = all.size()
	decor.queue_free()
	await _wait(10)
	var without := Time.get_ticks_usec()
	await _wait(120)
	without = Time.get_ticks_usec() - without
	# headless draws nothing, so the render cost is bounded by structure too: few lights, none casting shadows, a few hundred nodes
	_ok(float(with_decor) <= float(without) * 1.3 + 50000.0 and blue_lights >= 8 and lights <= 12 and shadows == 0 and nodes <= 400, "b2f_lights_and_budget", "120 frames: %d us with Decor, %d us without; lights=%d (blue %d) shadows=%d nodes=%d" % [with_decor, without, lights, blue_lights, shadows, nodes])
	await _drop()
