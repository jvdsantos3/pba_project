class_name OverworldZap
extends RefCounted






static func is_electric(c) -> bool:
	if c == null or not is_instance_valid(c):
		return false
	var t = c.get("types")
	if t == null:
		return false
	for x in t:
		if String(x).to_lower() == "electric":
			return true
	return false



static func shooter(player: Node) -> Node3D:
	if player == null:
		return null
	var drv = player.get("pilot")
	if drv != null and is_instance_valid(drv):
		return drv if is_electric(drv) else null
	var best: Node3D = null
	var best_d: = INF
	for c in player.get_tree().get_nodes_in_group("companion"):
		if not is_electric(c) or int(c.get("friend")) >= 0 or c.get("evolving") == true:
			continue
		var d: float = c.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = c
	return best





const WINDUP: = 0.3
const SPEED: = 22.0


class Shot extends Node3D:
	var user: Node3D


static func thunder_shock(shooter: Node3D, to: Vector3) -> void :
	var vfx: = shooter.get_node_or_null("/root/Vfx")
	var tree: = shooter.get_tree()
	if vfx == null or tree == null:
		return
	var host: Node = tree.current_scene if tree.current_scene != null else tree.root
	var flat: = Vector3(to.x - shooter.global_position.x, 0.0, to.z - shooter.global_position.z)
	if flat.length() > 0.01 and shooter.get("facing") is Vector3:
		shooter.set("facing", flat.normalized())
	vfx.style_a_live_wire(shooter, WINDUP, {})
	Audio.play("sfx/moves/pack/thundershock", -4.0)
	await tree.create_timer(WINDUP).timeout
	if not is_instance_valid(shooter):
		return
	var shot: = Shot.new()
	shot.user = shooter
	shot.add_to_group("live_wire_shot")
	host.add_child(shot)
	var h: float = shooter.look_height() if shooter.has_method("look_height") else 0.8
	shot.global_position = shooter.global_position + Vector3.UP * h * 0.5
	var secs: = maxf(0.08, shot.global_position.distance_to(to) / SPEED)
	var tw: = shot.create_tween()
	tw.tween_property(shot, "global_position", to, secs)
	await tw.finished
	vfx.style_a_live_wire_event(shooter, "end", null)
	vfx.cast_light(to, {"energy": 3.0, "range": 4.0, "attack": 0.02, "hold": 0.08, "decay": 0.35, "flicker": true})
	shot.queue_free()
