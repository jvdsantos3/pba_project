extends Node















const NaturalProps: = preload("res://scripts/world/natural_props.gd")
const Temper: = preload("res://scripts/wild_temperament.gd")
const WildPoi: = preload("res://scripts/wild_poi.gd")

const ALERT_COLOR: = Color(1.0, 0.78, 0.3)
const ALERT_DELAY_PER_M: = 0.07
const ALERT_DELAY_MAX: = 0.35
const MAX_BODIES: = 3
const FORMATION_SPACING: = 1.2
const IDLE_MIN: = 10.0
const IDLE_MAX: = 25.0
const ACT_MIN: = 8.0
const ACT_MAX: = 20.0
const WALK: = 0.6
const CATCH_UP: = 0.9
const ARRIVE: = 0.9
const MEMBER_ARRIVE: = 2.6
const STUCK_TIME: = 3.0
const STUCK_MIN_PROGRESS: = 0.3
const DRINK_BIAS: = 3.0

var members: Array = []
var leader: Node3D = null
var pois: Array = []

var wild_pois: Array = []
var home: = Vector3.ZERO
var size: = Vector2.ZERO
var roam_radius: = 8.0
var facing: = Vector2(0, 1)

var flyer: Node = null

var _phase: = "idle"
var _t: = 0.0
var _goal: Dictionary = {}
var _point: = Vector3.INF
var _patrol: Array = []
var _patrol_i: = 0
var _patrol_back: = false
var _stops: Array = []
var _stop_t: = 0.0
var _stuck_t: = 0.0
var _stuck_from: = Vector3.ZERO
var _stuck_streak: = 0
var _wait: = 0.0






static func roll_size(row: Dictionary, max_alive: int, live: int, roll: float) -> int:
	if not row.has("herd"):
		return 1
	var hr: Array = row["herd"]
	if hr.size() < 2:
		return 1
	var lo: = maxi(int(hr[0]), 1)
	var hi: = mini(int(hr[1]), MAX_BODIES)
	if hi < lo:
		hi = lo
	var n: = lo + int(floor(clampf(roll, 0.0, 0.999999) * float(hi - lo + 1)))
	var room: = max_alive - live
	if n > room:
		n = room
	return n if n >= 2 else 1



static func formation_offset(index: int, count: int, heading: Vector2) -> Vector2:
	if index <= 0 or count <= 1:
		return Vector2.ZERO
	var f: = heading.normalized()
	if f == Vector2.ZERO:
		f = Vector2(0, 1)
	var side: = f.orthogonal()
	var row: = float((index + 1) / 2)
	var sign: = 1.0 if index % 2 == 1 else -1.0
	return - f * FORMATION_SPACING * row + side * sign * FORMATION_SPACING * (0.6 + 0.3 * row)



static func goal_weight(kind: String, period: String, wet: = false) -> float:
	match kind:
		"shelter":
			return 12.0 if wet else 0.8
		"drink":
			return 2.0 * DRINK_BIAS if period in ["morning", "sunset"] else 2.0
		"graze":
			return 1.5
		"rest":
			return 1.0
		"patrol":
			return 1.0
	return 0.0



static func pick_goal(pois: Array, period: String, roll: float, wet: = false) -> Dictionary:
	var cands: Array = []
	var total: = 0.0
	for p in pois:
		var w: = goal_weight(String(p.get("kind", "")), period, wet)
		if w <= 0.0:
			continue
		cands.append(p)
		total += w
	if cands.is_empty():
		return {}
	var r: = clampf(roll, 0.0, 0.999999) * total
	for p in cands:
		r -= goal_weight(String(p.get("kind", "")), period, wet)
		if r < 0.0:
			return p
	return cands[-1]



static func patrol_points(poi: Dictionary, back: bool) -> Array:
	var out: Array = []
	var pts: Array = poi.get("points", [])
	for p in pts:
		out.append(Vector2(float(p[0]), float(p[1])))
	if back:
		out.reverse()
	return out




static func stuck_action(progress: float, elapsed: float, streak: int) -> int:
	if elapsed < STUCK_TIME or progress >= STUCK_MIN_PROGRESS:
		return 0
	return 2 if streak >= 1 else 1



static func segment_hits_circle(a: Vector2, b: Vector2, c: Vector2, r: float) -> bool:
	var ab: = b - a
	var l2: = ab.length_squared()
	var t: = 0.0 if l2 <= 1e-06 else clampf((c - a).dot(ab) / l2, 0.0, 1.0)
	return a.lerp(b, t).distance_to(c) <= r



static func segment_hits_rect(a: Vector2, b: Vector2, r: Rect2) -> bool:
	if r.has_point(a) or r.has_point(b):
		return true
	var n: = r.position
	var x: = Vector2(r.end.x, r.position.y)
	var y: = Vector2(r.end.x, r.end.y)
	var z: = Vector2(r.position.x, r.end.y)
	return _seg_cross(a, b, n, x) or _seg_cross(a, b, x, y) or _seg_cross(a, b, y, z) or _seg_cross(a, b, z, n)


static func _seg_cross(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	var o1: = (b - a).cross(c - a)
	var o2: = (b - a).cross(d - a)
	var o3: = (d - c).cross(a - c)
	var o4: = (d - c).cross(b - c)
	return o1 * o2 < 0.0 and o3 * o4 < 0.0



static func point_clear(p: Vector2, obstacles: Dictionary, pad: float) -> bool:
	for c in obstacles.circles:
		if p.distance_to(c.pos) <= c.r + pad:
			return false
	for r in obstacles.rects:
		if r.grow(pad).has_point(p):
			return false
	return true



static func segment_clear(a: Vector2, b: Vector2, circles: Array, rects: Array) -> bool:
	for c in circles:
		if segment_hits_circle(a, b, c.pos, c.r):
			return false
	for r in rects:
		if segment_hits_rect(a, b, r):
			return false
	return true




static func zone_obstacles(map: Dictionary) -> Dictionary:
	var circles: Array = []
	var rects: Array = []
	for t in map.get("trees", []):
		var ts: = float(t.get("scale", 1.0)) if t is Dictionary else 1.0
		if t.get("cover", false): continue
		var radius: = maxf(0.18, float(t.get("height_m", 1.0)) * 0.055) if t.has("tree_card") else 0.5 * ts
		circles.append({"pos": _v2(t.pos), "r": float(t.get("trunk_radius", radius))})
	for tl in map.get("tree_lines", []):
		var fr: = _v2(tl.get("from", [0, 0]))
		var to: = _v2(tl.get("to", [0, 0]))
		var steps: = maxi(1, int(fr.distance_to(to) / 1.2))
		for i in steps + 1:
			circles.append({"pos": fr.lerp(to, float(i) / steps), "r": 0.6})
	for p in map.get("props", []):
		if not (p is Dictionary) or not p.has("collide"):
			continue
		var ps: = float(p.get("scale", 1.0))
		if NaturalProps.models().has(p.get("model", "")):
			var dim: Array = NaturalProps.models()[p.model].size
			var half: = Vector2(dim[0], dim[2]) * ps * 0.5
			var yaw: = deg_to_rad(float(p.get("rot", 0.0)))
			var extent: = Vector2(absf(cos(yaw)) * half.x + absf(sin(yaw)) * half.y, 
				absf(sin(yaw)) * half.x + absf(cos(yaw)) * half.y)
			rects.append(Rect2(_v2(p.pos) - extent, extent * 2.0))
			continue
		var pr: = 0.45 * ps if String(p.collide) == "trunk" else 0.9 * ps
		circles.append({"pos": _v2(p.pos), "r": pr})
	for b in map.get("buildings", []):
		if b.has("footprint"):
			var f: Array = b.footprint
			rects.append(Rect2(float(f[0]), float(f[1]), float(f[2]), float(f[3])))
		else:
			var bs: = float(b.get("scale", 1.0)) * 3.2
			rects.append(Rect2(_v2(b.pos) - Vector2(bs, bs) * 0.5, Vector2(bs, bs)))
	for wall in map.get("garden_walls", []):
		for seg in wall.segments:
			var a: = _v2(seg[0]); var b: = _v2(seg[1])
			rects.append(Rect2(a, b - a).abs().grow(float(wall.get("width", 0.24)) * 0.5))
	for w in map.get("walls", []):
		rects.append(Rect2(float(w[0]), float(w[1]), float(w[2]), float(w[3])))
	for wt in map.get("water", []):
		var wr: Array = wt.rect
		rects.append(Rect2(float(wr[0]), float(wr[1]), float(wr[2]), float(wr[3])))
	return {"circles": circles, "rects": rects}



static func patrol_clear(poi: Dictionary, obstacles: Dictionary, wild_pois: Array = []) -> bool:
	var pts: Array = WildPoi.patrol_route(poi, false, wild_pois) if poi.has("stops") else patrol_points(poi, false)
	for i in range(pts.size() - 1):
		if not segment_clear(pts[i], pts[i + 1], obstacles.circles, obstacles.rects):
			return false
	return pts.size() >= 2


static func _v2(p) -> Vector2:
	return Vector2(float(p[0]), float(p[1]))






static func wild_goal(poi: Dictionary) -> Dictionary:
	var kind: = String(poi.get("kind", ""))
	var goal_kind: = ""
	match kind:
		"pond": goal_kind = "drink"
		"rock", "log": goal_kind = "rest"
		"stump": goal_kind = "graze"
		"tree": goal_kind = "shelter"
	if goal_kind == "":
		return {}
	var pos: Array = [0.0, 0.0]
	var radius: = 1.5
	if poi.has("rect"):
		var r: Array = poi.rect
		pos = [float(r[0]) + float(r[2]) * 0.5, float(r[1]) + float(r[3]) * 0.5]
		radius = 2.0
	else:
		var p: Array = poi.get("pos", [0, 0])
		pos = [float(p[0]), float(p[1])]
		radius = float(poi.get("radius", 1.0)) + 0.8
	return {"kind": goal_kind, "pos": pos, "radius": radius, "poi": poi, "wild_kind": kind}



static func wild_act(kind: String, flying: bool, wet: = false) -> String:
	match kind:
		"tree":
			return "shelter" if wet else ("perch" if flying else "rest")
		"pond": return "drink"
		"rock": return "perch" if flying else "bask"
		"stump": return "perch" if flying else "forage"
		"log": return "forage"
	return "rest"



func goal_candidates() -> Array:
	var out: Array = pois.duplicate()
	for p in WildPoi.in_reach(wild_pois, Vector2(home.x, home.z), WildPoi.POI_REACH):
		var g: = wild_goal(p)
		if not g.is_empty():
			out.append(g)
	return out



func setup(bodies: Array, spawn_home: Vector3, spawn_size: Vector2, radius: float, zone_pois: Array, 
		zone_wild_pois: Array = []) -> void :
	members = bodies.duplicate()
	leader = members[0] if not members.is_empty() else null
	home = spawn_home
	size = spawn_size
	roam_radius = radius
	pois = zone_pois.duplicate(true)
	wild_pois = zone_wild_pois.duplicate(true)
	_phase = "idle"
	_t = _rand(IDLE_MIN, IDLE_MAX)
	_point = leader.global_position if leader != null else home
	facing = Vector2(0, 1)


func _process(delta: float) -> void :
	_brain(delta)



static func of(body: Node) -> Node:
	if body == null or not body.has_meta("herd"):
		return null
	var h = body.get_meta("herd")
	return h if is_instance_valid(h) else null


static func pips(body: Node) -> Array:
	var h = of(body)
	var out: Array = []
	if h == null or h.members.size() < 2:
		return out
	for m in h.members:
		out.append(is_instance_valid(m) and m.alive())
	return out




static func alert(source: Node3D, mates: Array) -> void :
	if not is_instance_valid(source) or mates.is_empty():
		return
	var tree: = source.get_tree()
	Vfx.evade_fx("ring", source.global_position, source.look_height(), ALERT_COLOR, 0.5)
	for m in mates:
		if not is_instance_valid(m):
			continue
		var d: = Vector2(m.global_position.x - source.global_position.x, 
			m.global_position.z - source.global_position.z).length()
		tree.create_timer(minf(d * ALERT_DELAY_PER_M, ALERT_DELAY_MAX)).timeout.connect( func():
			if not is_instance_valid(m):
				return
			Vfx.flash_white(m, 0.12)
			Vfx.evade_fx("ring", m.global_position, m.look_height(), ALERT_COLOR, 0.5)
			Vfx.evade_fx("tell", m.global_position + Vector3(0, m.look_height() * 1.15, 0), 
				m.look_height(), ALERT_COLOR, 0.6))


func _brain(delta: float) -> void :
	if not _prune() or leader == null or not is_instance_valid(leader):
		return
	if Battle.in_battle:
		_t += delta
		return
	if flyer != null and is_instance_valid(flyer):
		if flyer.is_busy():
			return

		if _threatened() and randf() < 0.02:
			flyer.take_off(true)
			return
	if _paused():
		return
	_t -= delta
	match _phase:
		"idle":
			if _arrived(leader.global_position, _point, 0.3):
				facing = _heading(leader.global_position, _point, facing)
				_point = _idle_point()
			if _t <= 0.0:
				_start_goal()
		"travel":
			_travel(delta)
		"act":
			if _t <= 0.0:
				_end_goal()
		"stop":
			_stop_t -= delta
			if _stop_t <= 0.0:
				_advance_patrol()
		"patrol":
			_patrol_step(delta)
	facing = _heading(leader.global_position, _point, facing)




var visit_left: = -1.0


func start_now() -> void :
	_t = 0.5


func visit_paused() -> bool:

	return _paused(false) or (flyer != null and is_instance_valid(flyer) and flyer.is_busy())




func steer(c: Node3D) -> Variant:
	if flyer != null and is_instance_valid(flyer) and flyer.is_busy():
		return Vector3.ZERO
	if _phase == "act" or _phase == "stop":
		return null
	if _paused():
		return Vector3.ZERO
	var target: = _target_for(c)
	if target == Vector3.INF:
		return null
	var v: = target - c.global_position
	v.y = 0.0
	if v.length() < 0.15:
		return Vector3.ZERO
	return v.normalized() * (WALK if c == leader else CATCH_UP)



func reform() -> void :
	_phase = "idle"
	_goal = {}
	_t = _rand(IDLE_MIN, IDLE_MAX) if leader != null else _t
	if leader != null:
		_point = leader.global_position
	_prune()


func _prune() -> bool:
	var live: Array = []
	for m in members:
		if is_instance_valid(m) and m.mode != m.Mode.FAINTED:
			live.append(m)
	members = live
	if leader == null or not is_instance_valid(leader) or not members.has(leader):
		leader = members[0] if not members.is_empty() else null
	if members.size() < 2:
		if not Battle.in_battle:
			for m in members:
				if is_instance_valid(m):
					m.herd = null
			queue_free()
		return false
	return true



func _threatened() -> bool:
	var player: = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return false
	for m in members:
		if not is_instance_valid(m) or m.behaviour == m.Behaviour.PASSIVE:
			continue
		var d: = Vector2(m.global_position.x - player.global_position.x, 
			m.global_position.z - player.global_position.z).length()
		if Temper.temper(m.behaviour, d) != Temper.NONE:
			return true
	return false



func _paused(with_temper: = true) -> bool:
	var player: = get_tree().get_first_node_in_group("player") as Node3D
	for m in members:
		if not is_instance_valid(m) or m.leaving:
			return true
		if m.mode != m.Mode.WANDER or m._asleep:
			return true
		if with_temper and player != null and m.behaviour != m.Behaviour.PASSIVE and m._bored_t <= 0.0:
			var d: = Vector2(m.global_position.x - player.global_position.x, 
				m.global_position.z - player.global_position.z).length()
			if Temper.temper(m.behaviour, d) != Temper.NONE:
				return true
	return false



func _wet() -> bool:
	return bool(Encounters.ctx_at(home).get("wet", false))


func _start_goal() -> void :
	var goal: = pick_goal(goal_candidates(), Clock.period(), randf(), _wet())
	if goal.is_empty():
		_phase = "idle"
		_t = _rand(IDLE_MIN, IDLE_MAX)
		_point = _idle_point()
		return

	if flyer != null and is_instance_valid(flyer) and not flyer.is_busy() and randf() < 0.12:
		flyer.take_off(true)
		return
	_goal = goal
	_stuck_t = 0.0
	_stuck_streak = 0
	_stuck_from = leader.global_position
	_wait = 0.0
	_stops = []
	if String(goal.get("kind", "")) == "patrol":
		var back: = _patrol_back
		var plan: = WildPoi.patrol_plan(goal, back, wild_pois)
		_patrol = plan.points
		_stops = plan.stops
		_patrol_back = not _patrol_back
		_patrol_i = 0
		_phase = "patrol"
		_point = _v3(_patrol[_patrol_i]) if not _patrol.is_empty() else _idle_point()
	else:
		_phase = "travel"
		_point = _v3(_goal.get("pos", [home.x, home.z]))
		if _goal.has("poi"):
			_point = _travel_point(0, _goal_center())


func _end_goal() -> void :
	for m in members:
		if is_instance_valid(m):
			m._amb_end()
	_phase = "idle"
	_goal = {}
	_stops = []
	_t = _rand(IDLE_MIN, IDLE_MAX)
	_point = _idle_point()


func _travel(delta: float) -> void :
	if _stuck_check(delta):
		return
	if not _arrived(leader.global_position, _point, ARRIVE):
		return
	_wait += delta
	var goal_pos: = _goal_center()
	var all_here: = true
	for i in members.size():
		var m = members[i]
		if not is_instance_valid(m):
			continue
		if m.global_position.distance_to(_travel_point(i, goal_pos)) > MEMBER_ARRIVE:
			all_here = false
			break
	if not all_here and _wait < 15.0:
		return
	_begin_act(String(_goal.get("kind", "")))


func _begin_act(kind: String) -> void :
	var hold: = _rand(ACT_MIN, ACT_MAX)
	var poi: Dictionary = _goal.get("poi", {})
	for i in members.size():
		var m = members[i]
		if not is_instance_valid(m):
			continue
		if poi.is_empty():
			match kind:
				"drink", "rest", "graze":
					m._amb_set(kind, hold)
				_:
					m._amb_set("rest", hold)
			continue

		var act: = wild_act(String(poi.get("kind", "")), m.combat != null and m.combat.can_fly(), _wet())
		m._amb_set(act, hold)
		var slot: = _claim_member_slot(poi, i, m)
		if not slot.is_empty():
			m._amb_use_slot(slot, act)
	_phase = "act"
	_t = hold



func _goal_center() -> Vector3:
	if _goal.has("poi"):
		var poi: Dictionary = _goal.poi
		if poi.has("rect"):
			var r: Array = poi.rect
			return Vector3(float(r[0]) + float(r[2]) * 0.5, _point.y, float(r[1]) + float(r[3]) * 0.5)
		var p: Array = poi.get("pos", [_point.x, _point.z])
		return Vector3(float(p[0]), _point.y, float(p[1]))
	return _point



func _claim_member_slot(poi: Dictionary, i: int, m: Node3D) -> Dictionary:
	var slots: Array = WildPoi.slots(poi)
	for k in slots.size():
		var s: Dictionary = slots[(i + k) % slots.size()]
		if WildPoi.book().claim(String(s.key), m.get_instance_id()):
			return s
	return {}


func _patrol_step(delta: float) -> void :
	if _stuck_check(delta):
		return
	if _patrol.is_empty() or _patrol_i >= _patrol.size():
		_end_goal()
		return
	_point = _v3(_patrol[_patrol_i])
	if not _arrived(leader.global_position, _point, ARRIVE):
		return
	if _patrol_i < _stops.size() and not (_stops[_patrol_i] as Dictionary).is_empty():
		_begin_stop(_stops[_patrol_i])
		return
	_advance_patrol()



func _begin_stop(poi: Dictionary) -> void :
	var hold: = _rand(6.0, 12.0)
	for i in members.size():
		var m = members[i]
		if not is_instance_valid(m):
			continue
		var act: = wild_act(String(poi.get("kind", "")), m.combat != null and m.combat.can_fly(), _wet())
		m._amb_set(act, hold)
		var slot: = _claim_member_slot(poi, i, m)
		if not slot.is_empty():
			m._amb_use_slot(slot, act)
	_phase = "stop"
	_stop_t = hold


func _advance_patrol() -> void :
	for m in members:
		if is_instance_valid(m):
			m._amb_end()
	_patrol_i += 1
	_stuck_t = 0.0
	_stuck_from = leader.global_position
	_phase = "patrol"
	if _patrol_i >= _patrol.size():
		_end_goal()
	else:
		_point = _v3(_patrol[_patrol_i])



func _stuck_check(delta: float) -> bool:
	_stuck_t += delta
	if _stuck_t < STUCK_TIME:
		return false
	var progress: = leader.global_position.distance_to(_stuck_from)
	var act: = stuck_action(progress, _stuck_t, _stuck_streak)
	_stuck_t = 0.0
	_stuck_from = leader.global_position
	if act == 0:
		_stuck_streak = 0
		return false
	_stuck_streak += 1
	if act == 2 or _phase != "patrol":
		_end_goal()
		return true
	_patrol_i += 1
	if _patrol_i >= _patrol.size():
		_end_goal()
		return true
	_point = _v3(_patrol[_patrol_i])
	return true



func _target_for(c: Node3D) -> Vector3:
	if _phase == "act" or _point == Vector3.INF:
		return Vector3.INF
	return _travel_point(members.find(c), _point)




func _travel_point(i: int, goal_pos: Vector3) -> Vector3:
	if _goal.has("poi"):
		var slots: Array = WildPoi.slots(_goal.poi)
		if not slots.is_empty():
			var s: Dictionary = slots[i % slots.size()]
			return Vector3(float(s.pos.x), goal_pos.y, float(s.pos.y))
	if i <= 0:
		return goal_pos
	var slot: = formation_offset(i, members.size(), facing)
	return goal_pos + Vector3(slot.x, 0.0, slot.y)


func _idle_point() -> Vector3:
	if size.x > 0.0 and size.y > 0.0:
		return home + Vector3(randf_range( - size.x * 0.5, size.x * 0.5), 0.0, randf_range( - size.y * 0.5, size.y * 0.5))
	var a: = randf() * TAU
	var r: = sqrt(randf()) * roam_radius
	return home + Vector3(cos(a) * r, 0.0, sin(a) * r)


func _arrived(at: Vector3, to: Vector3, eps: float) -> bool:
	var v: = Vector2(at.x - to.x, at.z - to.z)
	return v.length() <= eps


func _heading(from: Vector3, to: Vector3, fallback: Vector2) -> Vector2:
	var v: = Vector2(to.x - from.x, to.z - from.z)
	return v.normalized() if v.length() > 0.05 else fallback


func _v3(p) -> Vector3:
	if p is Vector3:
		return Vector3(p.x, leader.global_position.y, p.z)
	return Vector3(float(p[0]), leader.global_position.y, float(p[1]))


func _rand(a: float, b: float) -> float:
	return randf_range(a, b)
