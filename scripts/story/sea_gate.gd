extends Node






const SEA: = ["route_19", "route_20", "route_21"]
const SPRITE: = "res://assets/sprites/npc_swimmer_m_land.png"

const SHORES: = {
	"route_19": [Vector3(366.0, 0.0, 140.0)], 
	"route_20": [Vector3(66.0, 0.0, 234.0)], 
	"route_21": [Vector3(4.0, 0.0, 10.0), Vector3(66.0, 0.0, 232.0)], 
}

var _cleared: = false
var _quiet_until: = 0
var _t: = 0.0


func _process(delta: float) -> void :
	_t += delta
	if _t < 0.3:
		return
	_t = 0.0
	var s: = get_tree().get_first_node_in_group("zone_streamer")
	var p: = Game.get_player()
	if s == null or p == null or not p.has_method("rides_water"):
		return
	var zone: = String(s.active)

	var at_sea: bool = zone in SEA and p.rides_water()\
	and Game.surface_at(p.global_position.x, p.global_position.z) == Water.Surface.DEEP
	if not at_sea:
		_cleared = false
		return
	if Game.is_busy() or Battle.in_battle or Game.cutscene or Story.running\
	or Time.get_ticks_msec() < _quiet_until:
		return
	var ride: int = p.riding_slot()
	if Battle.sea_fighters(ride) >= 1:
		_cleared = true
	elif _cleared:
		_black_out(p)
	else:
		_stop(p, zone)


func _black_out(p: Node3D) -> void :
	await Story.begin(false)
	p.dismount(true)
	_cleared = false
	await Game.whiteout()
	Story.end()


func _stop(p: Node3D, zone: String) -> void :
	await Story.begin(false)
	var here: Vector3 = p.global_position
	var shore: Vector3 = SHORES[zone][0]
	for c in SHORES[zone]:
		if here.distance_to(c) < here.distance_to(shore):
			shore = c
	var inward: = Vector3(shore.x - here.x, 0.0, shore.z - here.z).normalized()
	var from: = here + inward * 4.0
	var npc: Node3D = Story.spawn_npc("Swimmer", SPRITE, Vector3(from.x, Game.ground_y(from, here.y), from.z))
	npc.face( - inward)
	p.face_toward(npc.global_position)
	p.show_alert(true)
	await Story.wait(0.6)
	p.show_alert(false)
	await Story.say("SWIMMER", ["Whoa, hold it right there!", 
		"The open sea is no place for just anyone, and the POKéMON you ride has its hands full keeping you afloat.", 
		"You need at least one more POKéMON that can fight out there. Come back with a proper team!"])


	var back: = Vector2(inward.x, inward.z)
	var t: = 0.0
	while t < 3.0 and is_instance_valid(p) and Game.surface_at(p.global_position.x, p.global_position.z) == Water.Surface.DEEP:
		p.script_move = back
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	p.script_move = Vector2.ZERO
	if is_instance_valid(npc):
		npc.queue_free()
	_quiet_until = Time.get_ticks_msec() + 4000
	Story.end()
