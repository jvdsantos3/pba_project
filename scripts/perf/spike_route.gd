extends Node
class_name SpikeRoute















const ZONE_FIRST: = "pallet_town"


const LEGS: = [

	{"to": [Vector2(-6, -3), Vector2(0, -3), Vector2(0, -26)], 
		"want": "route_1", "spawn": "r1_south"}, 

	{"to": [Vector2(0, -31), Vector2(-8, -31), Vector2(-8, -58), Vector2(6, -60), 
		Vector2(6, -83), Vector2(0, -87), Vector2(0, -112)], 
		"want": "viridian_city", "spawn": "vc_center"}, 

	{"to": [Vector2(0, -160), Vector2(0, -200)], 
		"want": "route_2", "spawn": "r2n_road"}, 
]
const ROUTE2_WALK: = Vector2(0, -232)


const TOTAL_SECS: = 600.0
const RAIN_SECS: = 60.0
const POND_SECS: = 20.0
const BATTLE_SECS: = 90.0
const GRASS_SECS: = 45.0

var _aborted: = false
var _t0: = 0



static func maybe_autostart() -> void :
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a == "--spike-route":
			start((Engine.get_main_loop() as SceneTree).root)
			return



static func start(host: Node) -> Node:
	if host == null:
		return null
	var existing: = host.get_node_or_null("SpikeRoute")
	if existing != null:
		return existing
	var n: = SpikeRoute.new()
	n.name = "SpikeRoute"
	if host.is_node_ready():
		host.add_child(n)
	else:
		host.add_child.call_deferred(n)
	return n


func _ready() -> void :
	_t0 = Time.get_ticks_msec()
	get_tree().create_timer(TOTAL_SECS).timeout.connect(_on_timeout)
	_run.call_deferred()


func _on_timeout() -> void :
	if _aborted:
		return
	_aborted = true
	print("[spikeroute] TIMEOUT after %d s — dumping what we have" % int(TOTAL_SECS))
	SpikeLog.dump()
	queue_free()


func _run() -> void :


	Battle.autopilot = true
	Debug.auto_dialog = true
	Debug.autoplay_sturdy = true
	SpikeLog.set_on(true)
	SpikeLog.reset()
	print("[spikeroute] start  device=%s gpu=%s quality=%d" % [
		OS.get_model_name(), RenderingServer.get_video_adapter_name(), Settings.quality])

	await _frames(5)


	await Game.start_checkpoint("pallet")
	await _wait_idle(60.0)
	if _streamer() == null:
		print("[spikeroute] no zone streamer — abort")
		SpikeLog.dump()
		return
	if not await _wait_zone(ZONE_FIRST, 40.0):
		print("[spikeroute] warning: did not reach %s" % ZONE_FIRST)
	await _frames(30)

	SpikeLog.reset()


	for leg in LEGS:
		if _aborted:
			return
		await _leg(leg.to, String(leg.want), String(leg.spawn), 120.0)
		if String(leg.want) == "route_2":
			await _walk(ROUTE2_WALK, 60.0)


	if not _aborted:
		print("[spikeroute] Viridian pond: %.0f s" % POND_SECS)
		await _goto("vc_pond")
		await _wait(POND_SECS)




	if not _aborted:
		await _goto("vc_center")
		await _frames(30)
		var w: = _weather()
		var p: = Game.get_player()
		print("[spikeroute] storm: %.0f s (weather=%s)" % [RAIN_SECS, w != null])
		if w != null and p != null:
			var life_h: = RAIN_SECS * float(Clock.scale) / 3600.0
			w.spawn_cell("thunderstorm", Vector2(p.global_position.x, p.global_position.z), 140.0, life_h)
		await _wait(RAIN_SECS)


	if not _aborted:
		await _battle_in_grass()


	if not _aborted:
		for i in 2:
			var nxt: String = Clock.next_period()
			print("[spikeroute] time -> %s" % nxt)
			await _wait(8.0)


	var st: = SpikeLog.stats()
	print("[spikeroute] done in %.1f s (%d frames)" % [(Time.get_ticks_msec() - _t0) / 1000.0, 
		int(st.frames)])
	SpikeLog.dump()
	Battle.autopilot = false
	Debug.auto_dialog = false




func _leg(points: Array, want: String, fallback_spawn: String, secs: float) -> void :
	print("[spikeroute] walk -> %s %s" % [want, points])
	var r: = "no-player"
	for p in points:
		if _aborted:
			return
		r = await _walk(p, secs)
		if r == "changed":
			break
	if await _wait_zone(want, 25.0):
		print("[spikeroute] %s reached by walking (%s)" % [want, r])
		return
	print("[spikeroute] WALK FAILED (%s) -> teleport to %s" % [r, fallback_spawn])
	await _goto(fallback_spawn)
	if not await _wait_zone(want, 30.0):
		print("[spikeroute] warning: still not in %s" % want)




func _goto(spawn: String) -> void :

	SpikeLog.mark("route_teleport:%s" % spawn)
	var s: = _streamer()
	if s != null:
		await s.teleport(spawn)
	else:
		print("[spikeroute] not in the overworld — returning via %s" % spawn)
		await Transitions.go_to(Game.WORLD_SCENE, spawn, true)
	await _wait_idle(60.0)


func _walk(goal: Vector2, secs: float) -> String:
	var r: = "no-player"
	if Game.get_player() != null:
		r = await Story.s_step(goal, secs)
	await _wait_idle(20.0)
	return r


func _streamer() -> Node:
	return get_tree().get_first_node_in_group("zone_streamer")



func _weather() -> Node:
	var w: = get_tree().get_first_node_in_group("weather")
	if w != null:
		return w
	var sc: = get_tree().current_scene
	return sc.find_child("Weather", true, false) if sc != null else null


func _wait_zone(want: String, secs: float) -> bool:
	return await _wait_cond(secs, func() -> bool:
		var s: = _streamer()
		return s != null and String(s.active) == want)


func _wait_idle(secs: float) -> bool:
	return await _wait_cond(secs, func() -> bool:
		return not Game.is_busy() and not Transitions.busy() and not Battle.in_battle)






func _battle_in_grass() -> void :
	await _goto("r1_road")
	var patch: = _grass_patch()
	if patch == null:
		print("[spikeroute] no tall grass in route_1 — battle skipped")
		return
	var table: = String(patch.get("encounter_table"))
	print("[spikeroute] battle: walking into %s at %s" % [table, patch.global_position])
	await _walk(Vector2(patch.global_position.x, patch.global_position.z), 60.0)
	await _wait(1.5)
	if not Battle.in_battle:
		Encounters.grass_encounter(Game.get_player(), table)
	if await _wait_cond(20.0, func() -> bool: return Battle.in_battle):
		print("[spikeroute] battle started — autopilot fighting")
		await _wait_cond(BATTLE_SECS, func() -> bool: return not Battle.in_battle)
	else:
		print("[spikeroute] battle did not start — skipped")



func _grass_patch() -> Node3D:
	var s: = _streamer()
	if s == null:
		return null
	var p: = Game.get_player()
	if p == null:
		return null
	var best: Node3D = null
	var bd: = INF
	for id in s.loaded:
		for n in (s.loaded[id] as Node).find_children("*", "Area3D", true, false):
			if not n.has_method("rustle_step"):
				continue
			var d: float = (n as Node3D).global_position.distance_to(p.global_position)
			if d < bd:
				bd = d
				best = n
	return best




func _frames(n: int) -> void :
	for i in n:
		await get_tree().process_frame


func _wait(secs: float) -> void :
	var t0: = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0) and not _aborted:
		if not is_inside_tree():
			return
		await get_tree().process_frame


func _wait_cond(secs: float, cond: Callable) -> bool:
	var t0: = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		if bool(cond.call()):
			return true
		if _aborted or not is_inside_tree():
			return false
		await get_tree().process_frame
	return bool(cond.call())
