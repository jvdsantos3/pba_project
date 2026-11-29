class_name RescueEvent
extends Node3D








const WildRescue: = preload("res://scripts/wild_rescue.gd")
const WildFriendScript: = preload("res://scripts/wild_friend.gd")

const Herd: = preload("res://scripts/world/herd.gd")
const MonScript: = preload("res://scripts/stats/mon.gd")
const RING: = 1.4
const VICTIM_YIELD: = 3.0

var victim: Node3D = null
var boss: Node3D = null
var attackers: Array = []
var zone: = ""
var _t: = 0.0
var _cry_t: = 1.0
var _mock_t: = 0.6
var _mock_next: = 0
var _resolved: = false
var _asked: = false
var scripted: = false
var _swarm: Node = null




static func spawn(parent: Node, at: Vector3, zone_id: String, player: Node3D, 
		band: = WildRescue.LEVEL_FALLBACK) -> Node3D:
	var row: = WildRescue.row_for(zone_id)
	if row.is_empty():
		return null
	var ev = load("res://scripts/world/rescue_event.gd").new()
	ev.zone = zone_id
	parent.add_child(ev)
	ev.global_position = at
	ev._build(row, player, band)
	return ev



static func spawn_scripted(parent: Node, at: Vector3, spec: Dictionary) -> Node3D:
	var ev = load("res://scripts/world/rescue_event.gd").new()
	parent.add_child(ev)
	ev.global_position = at
	ev.scripted = true
	ev._build_scripted(spec)
	return ev


func _build_scripted(spec: Dictionary) -> void :
	var lv: = int(spec.get("level", 6))
	victim = _spawn_mon(String(spec.get("victim", "Caterpie")), lv, Vector3.ZERO, 0, true)
	var names: Array = [String(spec.get("boss", "Beedrill"))] + (spec.get("others", []) as Array)
	_place_attackers(names, lv + 1)
	_make_swarm()
	Game.rescue_event = self
	Debug.log("[N17] tutorial rescue: %s cornered by %s" % [str(victim.species), str(names)])





func _make_swarm() -> void :
	if attackers.size() < 2:
		return
	var h = Herd.new()
	_swarm = h
	h.members = attackers.duplicate()
	h.leader = boss
	for a in attackers:
		a.set_meta("herd", h)


func _place_attackers(names: Array, lv: int) -> void :
	if victim != null:
		victim.make_cornered()
	for i in names.size():
		var a: = TAU * float(i) / float(names.size()) + 0.5
		var at: = Vector3(cos(a), 0.0, sin(a)) * RING
		var c = _spawn_mon(String(names[i]), lv, at, 2)
		if c == null:
			continue
		c.make_statue()
		var look: Vector3 = victim.global_position - c.global_position
		look.y = 0.0
		if look.length() > 0.01:
			c.facing = look.normalized()
		if boss == null:
			boss = c
		attackers.append(c)
	if victim != null and boss != null:
		var l: Vector3 = boss.global_position - victim.global_position
		l.y = 0.0
		if l.length() > 0.01:
			victim.facing = l.normalized()


func _build(row: Dictionary, player: Node3D, band: = WildRescue.LEVEL_FALLBACK) -> void :
	var species: = WildRescue.pick_victim(row, randf())
	if species == "":
		return
	var bc: = WildRescue.boss_and_count(row, randf())
	var lv: = randi_range(band.x, band.y)
	victim = _spawn_mon(species, lv, Vector3.ZERO, 0, true)

	var names: Array = [String(bc[0])] + WildRescue.attackers(row, int(bc[1]))
	_place_attackers(names, lv + 1)
	Game.rescue_event = self
	Debug.log("[N17] rescue: %s cornered by %s in %s" % [species, str(names), zone])



func _spawn_mon(species: String, lv: int, offset: Vector3, behaviour: int, is_victim: = false) -> Node3D:
	var parent: = get_parent()
	if parent == null:
		return null
	var at: = global_position + offset
	at.y = Game.ground_y(at)
	var m = MonScript.create(species, lv)
	if is_victim:
		m.make_good_specimen()
	var c = Encounters.spawn_mon(m, parent, at, true, behaviour)
	c.set_home_here()
	return c



func _flinch(victim_node: Node3D, delay: float) -> void :
	await get_tree().create_timer(delay).timeout
	if is_instance_valid(victim_node):
		victim_node.mock_flinch()


func _process(delta: float) -> void :
	if _resolved:
		return
	_t += delta
	if _t >= WildRescue.STANDOFF_S:
		resolve(false, "gave up")
		return

	_mock_t -= delta
	if _mock_t <= 0.0 and not attackers.is_empty() and is_instance_valid(victim):
		_mock_t = randf_range(0.7, 1.6)
		var a = attackers[_mock_next % attackers.size()]
		_mock_next += 1
		if is_instance_valid(a):
			var face: Vector3 = victim.global_position - a.global_position
			face.y = 0.0
			if face.length() > 0.01:
				a.facing = face.normalized()
			a.mock_lunge(victim.global_position)
			_flinch(victim, 0.13)
	_cry_t -= delta
	if _cry_t <= 0.0:
		_cry_t = WildRescue.CRY_EVERY
		if is_instance_valid(victim):
			Audio.whimper(str(victim.species), victim.global_position, 0.74, WildRescue.CRY_DB)






func begin_fight() -> void :
	if scripted and attackers.size() > 1:
		Debug.log("[N17] swarm stays: %d attackers" % attackers.size())
		return
	var gone: = 0
	for a in attackers.duplicate():
		if a != boss and is_instance_valid(a):
			a.disperse()
			gone += 1
	for n in get_tree().get_nodes_in_group("statue"):
		if n != boss and is_instance_valid(n):
			n.disperse()
			gone += 1
	var keep: Array = []
	if boss != null and is_instance_valid(boss):
		keep.append(boss)
	attackers = keep
	Debug.log("[N17] crowd disperses: %d left the standoff" % gone)



func resolve(rescued: bool, why: = "battle") -> void :
	if _resolved:
		return
	_resolved = true
	Game.note_event_ended()
	if Game.rescue_event == self:
		Game.rescue_event = null
	for a in attackers:
		if is_instance_valid(a):
			a.disperse()
	if is_instance_valid(victim):
		if rescued:
			victim.make_friend(WildRescue.VICTIM_FRIEND)
			Debug.log("[N17] rescue won: %s follows" % str(victim.species))
		else:
			victim.disperse()
			Debug.log("[N17] rescue lost (%s): it fled" % why)
	victim = null
	boss = null
	attackers.clear()
	if _swarm != null and is_instance_valid(_swarm):
		_swarm.free()


	if scripted and Game != null:
		Game.note_rescue_resolved()
	queue_free()





func _exit_tree() -> void :
	for n in [victim, boss] + attackers:
		if n != null and is_instance_valid(n):
			n.disperse()
	victim = null
	boss = null
	attackers.clear()
