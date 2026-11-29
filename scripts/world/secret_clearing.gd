extends Node

const DISCOVERY_SOUND: = "sfx/world/discovery"
var config: Dictionary
var _held: = false
var _rig: Node

func _process(_delta: float) -> void :
	var zone: = get_parent().get_parent()
	if not zone.is_decorated:
		return
	var player: = Game.get_player()
	var rig: = Game.get_camera_rig()
	if player == null or rig == null:
		_release()
		return
	var hud: = Game.get_hud()
	if Transitions.busy() or Battle.in_battle or Story.running or (hud != null and hud.is_dialog_open()):
		return
	update_at(player.global_position, rig)

func update_at(at: Vector3, rig: Node) -> void :
	var r: Array = config.rect
	var room: = Rect2(r[0], r[1], r[2], r[3])

	if not (room.grow(1.0) if _held else room).has_point(Vector2(at.x, at.z)):
		_release()
		return
	if not _held:
		var card: = get_tree().get_first_node_in_group("place_name_card")
		if card != null:
			card.show_secret(String(config.name))
	var center: Array = config.center
	var focus: = Vector3(center[0], center[1], center[2])
	rig.hold_clearing(self, focus)
	_rig = rig
	_held = true
	var flag: = "secret_discovered_" + String(config.id)
	if not Game.flags.get(flag, false):
		Game.flags[flag] = true
		Audio.play_exact(DISCOVERY_SOUND, -7.0)

func _release() -> void :
	if is_instance_valid(_rig):
		_rig.release_clearing(self)
	_held = false
	_rig = null

func _exit_tree() -> void :
	_release()
