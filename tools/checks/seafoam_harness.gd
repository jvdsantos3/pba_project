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
	await _b2f()
	await _current()
	await _b3f()
	await _items_and_b4f_water()
	await _flags_and_stairs()
	await _b2f_visuals()
	_scatter_installed()
	await _b2f_ring()
	await _b2f_kit_walls()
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
func _reach(from: Vector3, to: Vector3, origin: Vector3, rect: Rect2, with_water: bool) -> bool:
	var space := get_viewport().world_3d.direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collide_with_areas = false
	q.collision_mask = SOLID if with_water else (SOLID | WATER)
	var w := int(ceil(rect.size.x / CELL))
	var h := int(ceil(rect.size.y / CELL))
	var x0 := origin.x + rect.position.x
	var z0 := origin.z + rect.position.y
	var cell_of := func(p: Vector3) -> Vector2i:
		return Vector2i(clampi(int((p.x - x0) / CELL), 0, w - 1), clampi(int((p.z - z0) / CELL), 0, h - 1))
	var free := func(c: Vector2i) -> bool:
		q.transform = Transform3D(Basis(), Vector3(x0 + (c.x + 0.5) * CELL, 1.3, z0 + (c.y + 0.5) * CELL))
		return space.intersect_shape(q, 1).is_empty()
	var raw_goal := Vector2i(int(floor((to.x - x0) / CELL)), int(floor((to.z - z0) / CELL)))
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
	if ok:
		walk_e = _reach(east.global_position, down.global_position, r.global_position, LAKE_RECT, false) or _reach(east.global_position, down_door.global_position, r.global_position, LAKE_RECT, false)
		walk_w = _reach(west.global_position, down.global_position, r.global_position, LAKE_RECT, false) or _reach(west.global_position, down_door.global_position, r.global_position, LAKE_RECT, false)
		swim_e = _reach(east.global_position, down.global_position, r.global_position, LAKE_RECT, true) and _reach(east.global_position, down_door.global_position, r.global_position, LAKE_RECT, true)
		swim_w = _reach(west.global_position, down.global_position, r.global_position, LAKE_RECT, true) and _reach(west.global_position, down_door.global_position, r.global_position, LAKE_RECT, true)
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
const B2F_RECT := Rect2(-12.6, -9.2, 25.2, 18.4)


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


# The Boulder Hall: the puzzle nodes, the closed gate (the only gap of the ice wall), and the boulders that can be pushed.
func _b2f() -> void:
	await _load(B2F, {})
	await _wait(40)
	var r: Node3D = _scene_root
	var puz := _puzzles(r)
	var a = null
	var b = null
	for pz in puz:
		if String(pz.hole_flag) == "sf_current_1":
			a = pz
		elif String(pz.hole_flag) == "sf_current_2":
			b = pz
	var shape_ok: bool = puz.size() == 2 and a != null and b != null and a.boulders.size() == 2 and a.switches.size() == 1 and a.barriers.size() == 1 and b.boulders.size() == 1 and b.switches.size() == 0 		and a.hole != Vector2(-1, -1) and b.hole != Vector2(-1, -1) and a.hole != b.hole
	var gap_ok := false
	if shape_ok:
		var col := 11
		var gaps := []
		for row in a.levels.size():
			if a.level(Vector2i(col, row)) != "#":
				gaps.append(row)
		gap_ok = gaps.size() == 1 and Vector2i(a.barriers[0]) == Vector2i(col, gaps[0])
	_ok(shape_ok and gap_ok, "b2f_puzzle_shape", "puzzles=%d shape ok=%s wall gap is the barrier tile=%s" % [puz.size(), shape_ok, gap_ok])
	# solvable by pushes: every push has a free tile behind the boulder for the player and a free tile ahead
	var solvable := false
	var why := ""
	if shape_ok:
		solvable = true
		var plans := [[a, Vector2i(a.boulders[0]), [Vector2i(1, 0)], Vector2i(a.switches[0])],
			[a, Vector2i(a.boulders[1]), [Vector2i(0, 1), Vector2i(1, 0)], Vector2i(a.hole)],
			[b, Vector2i(b.boulders[0]), [Vector2i(0, -1), Vector2i(1, 0)], Vector2i(b.hole)]]
		for plan in plans:
			var pz = plan[0]
			var at: Vector2i = plan[1]
			var goal: Vector2i = plan[3]
			var steps := 0
			for ax in plan[2]:
				while steps < 60 and at != goal:
					var behind: Vector2i = at - ax
					if not pz.can_move(at, ax) or pz.level(behind) == "#":
						break
					at += ax
					steps += 1
					if at == goal or (ax.y != 0 and (at.y == goal.y)):
						break
			if at != goal:
				solvable = false
				why += " boulder from %s stops at %s (goal %s);" % [plan[1], at, goal]
		var gate_side_free: bool = a.level(Vector2i(10, 7)) != "#" and a.level(Vector2i(10, 9)) != "#"
		if not gate_side_free:
			solvable = false
			why += " the switch side of the gate is closed;"
	_ok(solvable, "b2f_boulders_solvable", why)
	# the routes of the two puzzle nodes never touch the other node's boulders (they cannot see each other)
	var routes_ok := shape_ok
	if shape_ok:
		var tiles_a := []
		var tiles_b := []
		for t in range(4, 10):
			tiles_a.append(Vector2i(t, 8))
		for t in range(14, 22):
			tiles_a.append(Vector2i(t, 4))
		tiles_a.append(Vector2i(14, 3))
		tiles_a.append(Vector2i(14, 2))
		tiles_a.append(Vector2i(13, 4))
		for t in range(14, 22):
			tiles_b.append(Vector2i(t, 11))
		tiles_b.append(Vector2i(14, 12))
		tiles_b.append(Vector2i(14, 13))
		tiles_b.append(Vector2i(13, 11))
		for t in tiles_a:
			if tiles_b.has(t):
				routes_ok = false
		for bt in a.boulders:
			if tiles_b.has(Vector2i(bt)):
				routes_ok = false
		for bt in b.boulders:
			if tiles_a.has(Vector2i(bt)):
				routes_ok = false
	_ok(routes_ok, "b2f_routes_do_not_cross", "a route or a start tile of one puzzle node overlaps the other node")
	# the gate: from the stair up the stair down cannot be reached on foot until the switch flag opens the gate
	var up_m: Node3D = r.find_child("sf_b2f_up", true, false)
	var down_m: Node3D = r.find_child("sf_b2f_down", true, false)
	var closed_reach := true
	if up_m != null and down_m != null:
		closed_reach = _reach(up_m.global_position, down_m.global_position, r.global_position, B2F_RECT, false)
	await _drop()
	# the holes stay filled: with both hole flags set the two dropped boulders do not come back
	await _load(B2F, {"sf_current_1": true, "sf_current_2": true, "sf_b2f_switch_1": true, "sf_b2f_switch_1_b4_8": true})
	await _wait(40)
	var pa = null
	var pb = null
	for pz in _puzzles(_scene_root):
		if String(pz.hole_flag) == "sf_current_1":
			pa = pz
		elif String(pz.hole_flag) == "sf_current_2":
			pb = pz
	_ok(pa != null and pb != null and pa.boulder_tiles() == [Vector2i(9, 8)] and pb.boulder_tiles().is_empty(), "b2f_filled_holes_stay_gone",
		"after both holes were used A holds %s (expected only the one on the switch) and B holds %s (expected none)" % [pa.boulder_tiles() if pa != null else "?", pb.boulder_tiles() if pb != null else "?"])
	await _drop()
	await _load(B2F, {"sf_b2f_switch_1": true})
	await _wait(40)
	r = _scene_root
	up_m = r.find_child("sf_b2f_up", true, false)
	down_m = r.find_child("sf_b2f_down", true, false)
	var open_reach := false
	if up_m != null and down_m != null:
		open_reach = _reach(up_m.global_position, down_m.global_position, r.global_position, B2F_RECT, false)
	var push_spot_ok := false
	if up_m != null:
		push_spot_ok = _reach(up_m.global_position, r.global_position + Vector3(-7.65, 0, 0.45), r.global_position, B2F_RECT, false)
	_ok(push_spot_ok, "b2f_start_area_reachable", "the tile behind boulder A is not reachable on foot from the stair up")
	_ok(up_m != null and not closed_reach and open_reach, "b2f_gate_blocks_until_switch", "markers ok=%s; reach with the gate closed=%s (must be false), with the switch flag set=%s (must be true)" % [up_m != null, closed_reach, open_reach])
	await _drop()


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
const B2F_COLS := 24
const B2F_ROWS := 16


func _is_kit_wall(model: String) -> bool:
	return model.begins_with("hgss/seafoam/wall_env") or model == "hgss/seafoam/rock_fill"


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
	_ok(why.is_empty(), "b2f_wall_ring_complete", str(why.slice(0, 6)))
	# the ring is scenery: the invisible blocks at the old edge keep the player on the original floor
	var up_m: Node3D = _scene_root.find_child("sf_b2f_up", true, false)
	var edge_ok := up_m != null
	if edge_ok:
		for off in [Vector3(-10.8 - 0.45, 0, 0.45), Vector3(10.8 + 0.45, 0, 0.45), Vector3(0.45, 0, -7.2 - 0.45), Vector3(0.45, 0, 7.2 + 0.45)]:
			if _reach(up_m.global_position, _scene_root.global_position + off, _scene_root.global_position, B2F_RECT, false):
				edge_ok = false
	_ok(edge_ok, "b2f_ring_not_walkable", "a ring cell next to the old room edge can be reached on foot")
	await _drop()


const B2F_PILLARS := [Vector2i(5, 3), Vector2i(5, 4), Vector2i(6, 3), Vector2i(16, 7), Vector2i(17, 7), Vector2i(16, 9), Vector2i(17, 9), Vector2i(8, 12), Vector2i(9, 12)]


func _b2f_cell_centre(c: int, r: int) -> Vector3:
	return Vector3(-B2F_COLS * B2F_TILE * 0.5 + (c + 0.5) * B2F_TILE, 0.0, -B2F_ROWS * B2F_TILE * 0.5 + (r + 0.5) * B2F_TILE)


# The divider (column 11, gate excluded) and the nine pillars are kit models on their cells, no visible flat box is left, and
# the cells still collide where they did (the gate cell is the only way through, closed until the switch flag).
func _b2f_kit_walls() -> void:
	await _load(B2F, {})
	var r: Node3D = _scene_root
	var group = r.find_child("IceWall", true, false)
	var want := {}
	for row in B2F_ROWS:
		if row != 8:
			want[Vector2i(11, row)] = true
	for cell in B2F_PILLARS:
		want[cell] = true
	var why := []
	if group == null:
		why.append("no IceWall node")
	else:
		var seen := {}
		for n in group.get_children():
			var model := String(n.get("model")) if "model" in n else ""
			var c := int(floor((n.position.x + B2F_COLS * B2F_TILE * 0.5) / B2F_TILE))
			var rr := int(floor((n.position.z + B2F_ROWS * B2F_TILE * 0.5) / B2F_TILE))
			if not _is_kit_wall(model):
				why.append("%s is not a kit piece (%s)" % [n.name, model])
			seen[Vector2i(c, rr)] = true
		for n in group.get_children():
			var pc := Vector2i(int(floor((n.position.x + B2F_COLS * B2F_TILE * 0.5) / B2F_TILE)), int(floor((n.position.z + B2F_ROWS * B2F_TILE * 0.5) / B2F_TILE)))
			var pm := String(n.get("model"))
			if B2F_PILLARS.has(pc) and not (pm == "hgss/seafoam/rock_fill" or (pm.begins_with("hgss/seafoam/wall_env") and pm.ends_with("_hi"))):
				why.append("pillar %s is not a rock block (%s)" % [pc, pm])
		for cell in want:
			if not seen.has(cell):
				why.append("no kit piece on cell %s" % [cell])
		for cell in seen:
			if not want.has(cell):
				why.append("a kit piece on cell %s that is neither divider nor pillar" % [cell])
	_ok(why.is_empty(), "b2f_divider_and_pillars_from_kit", str(why.slice(0, 6)))
	# no flat box is visible in the room
	var boxes := []
	var all := []
	_walk(r, all)
	for n in all:
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).ends_with("/prop.gd") and int(n.get("shape")) == 0 and n.is_visible_in_tree():
			boxes.append(String(n.name))
	_ok(boxes.is_empty(), "b2f_no_flat_boxes", "visible flat boxes: %s" % [boxes.slice(0, 6)])
	# the same cells still collide
	var space := get_viewport().world_3d.direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = SOLID | WATER
	var open_cells := []
	for cell in want:
		var at: Vector3 = r.global_position + _b2f_cell_centre(cell.x, cell.y)
		q.transform = Transform3D(Basis(), Vector3(at.x, 1.3, at.z))
		if space.intersect_shape(q, 1).is_empty():
			open_cells.append(cell)
	var gate_at: Vector3 = r.global_position + _b2f_cell_centre(11, 8)
	q.transform = Transform3D(Basis(), Vector3(gate_at.x, 1.3, gate_at.z))
	var gate_closed: bool = not space.intersect_shape(q, 1).is_empty()
	_ok(open_cells.is_empty() and gate_closed, "b2f_collisions_unchanged", "cells that no longer collide: %s; gate cell blocked while closed=%s" % [open_cells.slice(0, 6), gate_closed])
	await _drop()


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
	var bad := []
	if n > 0:
		var up_m: Node3D = _scene_root.find_child("sf_b2f_up", true, false)
		var down_m: Node3D = _scene_root.find_child("sf_b2f_down", true, false)
		for t in decor.scatter.transforms.list:
			var p: Vector3 = decor.scatter.global_transform * t.origin - _scene_root.global_position
			var c := int(floor((p.x + B2F_COLS * B2F_TILE * 0.5) / B2F_TILE))
			var r := int(floor((p.z + B2F_ROWS * B2F_TILE * 0.5) / B2F_TILE))
			var on_route: bool = (r >= 7 and r <= 9) or (r >= 2 and r <= 4 and c >= 13 and c <= 21) or (r >= 11 and r <= 13 and c >= 13 and c <= 21)     # push route of boulder A, gate corridor, stairs
			var near_hole: bool = c >= 20 and c <= 22 and ((r >= 3 and r <= 5) or (r >= 10 and r <= 12))
			var near_stair: bool = false
			for m in [up_m, down_m]:
				if m != null and Vector2(p.x, p.z).distance_to(Vector2(m.global_position.x - _scene_root.global_position.x, m.global_position.z - _scene_root.global_position.z)) < 2.0:
					near_stair = true
			if on_route or near_hole or near_stair:
				bad.append(Vector2i(c, r))
	# grounded: the lowest vertex of each instance (both source models have their base at y=0) sits on the floor
	var floating := []
	if n > 0:
		for tr in decor.scatter.transforms.list:
			var low: float = (decor.scatter.global_transform * tr).origin.y - _scene_root.global_position.y
			if absf(low) > 0.05:
				floating.append(snappedf(low, 0.01))
	_ok(n > 0 and floating.is_empty(), "b2f_decor_grounded", "instances off the floor by (m): %s" % [floating.slice(0, 8)])
	_ok(bad.is_empty(), "b2f_scatter_outside_puzzle_cells", "instances on puzzle cells: %s" % [bad.slice(0, 6)])
	var bare = load("res://scripts/interiors/b2f_decor.gd").new()
	bare.addon_path = "res://addons/proton_scatter/missing.gd"
	_scene_root.add_child(bare)
	await _wait(10)
	_ok(bare.scatter == null and bare.transform_count() == 0, "b2f_decor_skips_without_addon", "Decor built a scatter although the add-on path is missing")
	bare.queue_free()
	if decor != null:
		decor.queue_free()
	await _wait(3)
	var still := _scene_root.find_child("StrengthPuzzleA", true, false) != null and _scene_root.find_child("sf_b2f_up", true, false) != null and _scene_root.find_child("sf_b2f_down", true, false) != null
	var up2: Node3D = _scene_root.find_child("sf_b2f_up", true, false)
	var dn2: Node3D = _scene_root.find_child("sf_b2f_down", true, false)
	var reach_ok: bool = still and _reach(up2.global_position, _scene_root.global_position + Vector3(-7.65, 0, 0.45), _scene_root.global_position, B2F_RECT, false)
	_ok(still and reach_ok, "b2f_works_without_decor", "puzzle/stairs missing or the push spot is unreachable without Decor")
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
	var all := []
	_walk(decor, all)
	for n in all:
		if n is Light3D:
			lights += 1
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
	_ok(float(with_decor) <= float(without) * 1.3 + 50000.0 and lights <= 6 and shadows == 0 and nodes <= 400, "b2f_frame_budget", "120 frames: %d us with Decor, %d us without; lights=%d shadows=%d nodes=%d" % [with_decor, without, lights, shadows, nodes])
	await _drop()
