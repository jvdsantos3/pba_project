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
	_ok(zones == 3, "seafoam_floors_have_wild_zones", "%d of 3 new floors have a SpawnZone on the Seafoam table" % zones)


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
	var start: Vector2i = cell_of.call(from)
	var goal: Vector2i = cell_of.call(to)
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
			if n == goal or free.call(n):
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
	var east: Node3D = r.find_child("sf_east_stair", true, false)
	var west: Node3D = r.find_child("sf_west_stair", true, false)
	_ok(r.find_child("Static_sf_articuno", true, false) == null, "articuno_not_in_lake", "Articuno is still in the Lake room")
	var ok := down != null and east != null and west != null
	var walk_e := true
	var walk_w := true
	var swim_e := false
	var swim_w := false
	if ok:
		walk_e = _reach(east.global_position, down.global_position, r.global_position, LAKE_RECT, false)
		walk_w = _reach(west.global_position, down.global_position, r.global_position, LAKE_RECT, false)
		swim_e = _reach(east.global_position, down.global_position, r.global_position, LAKE_RECT, true)
		swim_w = _reach(west.global_position, down.global_position, r.global_position, LAKE_RECT, true)
	_ok(ok and not walk_e and not walk_w and swim_e and swim_w, "b1f_south_stair_needs_water",
		"markers ok=%s; on foot from east=%s west=%s (must be false); through water east=%s west=%s (must be true)" % [ok, walk_e, walk_w, swim_e, swim_w])
	await _drop()


# Every stair between the floors lands on its exact marker and the stairs that go down have a stair that comes back; the old
# spawns and the Route 19 and Route 20 doors are unchanged.
func _stairs() -> void:
	var markers := {}
	var doors := []
	for room in ["SeafoamEast", "SeafoamLake", "SeafoamWest", "SeafoamB2F", "SeafoamB3F", "SeafoamB4F"]:
		var root: Node = (load(SEAFOAM_DIR + room + ".tscn") as PackedScene).instantiate()
		var all := []
		_walk(root, all)
		for n in all:
			if n is Marker3D:
				markers[String(n.name)] = room
			if "target_spawn" in n and "target_scene" in n and String(n.target_scene) == SEAFOAM_SET:
				doors.append([room, String(n.name), String(n.target_spawn)])
		root.free()
	var expected := {"SeafoamLake/SfStairDown": "sf_b2f_up", "SeafoamB2F/SfStairUp": "sf_b1f_down", "SeafoamB2F/SfStairDown": "sf_b3f_up", "SeafoamB3F/SfStairUp": "sf_b2f_down",
		"SeafoamB3F/SfStairDown": "sf_b4f_up", "SeafoamB4F/SfStairUp": "sf_b3f_down"}
	var found := {}
	var wrong := []
	for d in doors:
		var key: String = "%s/%s" % [d[0], d[1]]
		found[key] = d[2]
		if expected.has(key) and expected[key] != d[2]:
			wrong.append("%s -> %s" % [key, d[2]])
	var missing := []
	for key in expected:
		if not found.has(key):
			missing.append(key)
		elif markers.get(expected[key], "") == "" or markers[expected[key]] == key.split("/")[0]:
			wrong.append("%s lands on %s which is missing or on the same floor" % [key, expected[key]])
	_ok(wrong.is_empty() and missing.is_empty(), "seafoam_stairs_connect", "missing=%s wrong=%s" % [missing, wrong])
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
		if ball != null and arena.has_point(Vector2(ball.global_position.x, ball.global_position.z)):
			why.append("the Ultra Ball is inside the arena")
	_ok(why.is_empty(), "b4f_arena_large_and_inside", str(why))
	await _drop()


const B2F := "res://scenes/interiors/seafoam/SeafoamB2F.tscn"
const B2F_RECT := Rect2(-10.8, -7.2, 21.6, 14.4)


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
	# the gate: from the stair up the stair down cannot be reached on foot until the switch flag opens the gate
	var up_m: Node3D = r.find_child("sf_b2f_up", true, false)
	var down_m: Node3D = r.find_child("sf_b2f_down", true, false)
	var closed_reach := true
	if up_m != null and down_m != null:
		closed_reach = _reach(up_m.global_position, down_m.global_position, r.global_position, B2F_RECT, false)
	await _drop()
	await _load(B2F, {"sf_b2f_switch_1": true})
	await _wait(40)
	r = _scene_root
	up_m = r.find_child("sf_b2f_up", true, false)
	down_m = r.find_child("sf_b2f_down", true, false)
	var open_reach := false
	if up_m != null and down_m != null:
		open_reach = _reach(up_m.global_position, down_m.global_position, r.global_position, B2F_RECT, false)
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
	var first: bool = c.try_warn()
	var again: bool = c.try_warn()
	c._last_warn_ms -= 10000
	var later: bool = c.try_warn()
	Game.flags["sf_current_1"] = true
	Game.flags["sf_current_2"] = true
	c.refresh()
	c._last_warn_ms -= 10000
	var calm: bool = c.try_warn()
	_ok(first and not again and later and not calm, "current_warns_once_in_a_while", "first=%s repeat at once=%s after the cooldown=%s while calm=%s" % [first, again, later, calm])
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
	for key in ["none", "both"]:
		await _load(B4F, {} if key == "none" else {"sf_current_1": true, "sf_current_2": true})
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
	_ok(flows["none"][0] >= 5 and flows["none"][1] == flows["none"][0] and flows["both"][1] == 0, "b4f_current_water_follows_flags",
		"currents and moving ones with no flag=%s, with both flags=%s" % [flows["none"], flows["both"]])
	await _load(LAKE, {})
	await _wait(20)
	var stone = _item_of(_scene_root, "sf_water_stone")
	_ok(stone != null and stone.item_id == "water_stone", "lake_has_water_stone", "the Water Stone is not in the Lake room")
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
